import Foundation

/// Native Google Drive v3 + Google Sheets v4 storage engine.
/// Stores all app data inside the signed-in user's personal Google Drive:
///   Folder:      RentBook Data
///   Google Sheet: RentBook Database (9 tabs)
///   Backup File: rentbook-backup.json
/// Never reads or writes Gmail email messages.
actor GoogleDriveSheetsService {
    static let folderName = "RentBook Data"
    static let spreadsheetName = "RentBook Database"
    static let backupFileName = "rentbook-backup.json"
    private static let maxCellChars = 44_000

    private let udSpreadsheetKey = "rb_ios_spreadsheet_id"
    private let udFolderKey = "rb_ios_folder_id"

    enum SyncServiceError: LocalizedError {
        case notSignedIn
        case unauthorized
        case forbidden(String)
        case httpError(Int, String)
        case invalidResponse

        var errorDescription: String? {
            switch self {
            case .notSignedIn: return "Sign in with your personal Gmail first."
            case .unauthorized: return "Google session expired. Tap Link Personal Gmail to sign in again."
            case .forbidden(let m): return m
            case .httpError(_, let m): return m
            case .invalidResponse: return "Unexpected response from Google Drive/Sheets."
            }
        }
    }

    static let sheetSchemas: [(title: String, cols: [String])] = [
        ("Buildings", ["id", "name", "address", "defaultElecRate", "defaultMaintenance", "createdBy", "createdAt", "updatedAt", "deletedAt"]),
        ("Rooms", ["id", "buildingId", "roomNumber", "rent", "advanceDeposit", "electricityRate", "meterCharge", "type", "capacity", "status", "lastMeterReading", "createdAt", "updatedAt", "deletedAt"]),
        ("Tenants", ["id", "buildingId", "fullName", "contactNumber", "job", "aadhaarNumber", "photo1", "photo2", "aadhaarImg1", "aadhaarImg2", "aadhaarBack1", "aadhaarBack2", "createdBy", "createdAt", "updatedAt", "deletedAt", "alternatePhone"]),
        ("Bookings", ["id", "buildingId", "roomId", "tenantId", "startDate", "advanceDeposit", "tenantRole", "electricityMode", "fixedElectricityAmount", "prorateFirstMonth", "refName", "refContact", "notes", "status", "moveOutDate", "vacateNotes", "createdBy", "vacatedBy", "createdAt", "updatedAt", "deletedAt"]),
        ("BookingDeposits", ["id", "bookingId", "amount", "paidOn", "method", "createdAt", "updatedAt", "deletedAt"]),
        ("MeterReadings", ["id", "buildingId", "roomId", "monthKey", "readingDate", "prevReading", "currReading", "unitsUsed", "savedBy", "createdAt", "updatedAt", "deletedAt"]),
        ("Bills", ["id", "buildingId", "roomId", "bookingId", "tenantId", "month", "year", "rentAmount", "prevMeter", "currMeter", "unitsConsumed", "ratePerUnit", "elecCharge", "fixedElectricityAmount", "maintenanceCharge", "meterCharge", "discount", "totalPayable", "amountPaid", "balanceDue", "status", "createdBy", "updatedBy", "createdAt", "updatedAt", "deletedAt", "finalBillThrough"]),
        ("Payments", ["id", "receiptNo", "billId", "buildingId", "roomId", "tenantId", "amountReceived", "paymentDate", "paymentMethod", "notes", "recordedBy", "balanceAfterPayment", "totalPaidAfterPayment", "createdAt", "updatedAt", "deletedAt"]),
        ("Settings", ["key", "value", "updatedAt"])
    ]

    var savedSpreadsheetId: String {
        get { UserDefaults.standard.string(forKey: udSpreadsheetKey) ?? "" }
        set {
            if newValue.isEmpty { UserDefaults.standard.removeObject(forKey: udSpreadsheetKey) }
            else { UserDefaults.standard.set(newValue, forKey: udSpreadsheetKey) }
        }
    }

    func clearCachedFileIDs() {
        UserDefaults.standard.removeObject(forKey: udSpreadsheetKey)
        UserDefaults.standard.removeObject(forKey: udFolderKey)
    }

    // MARK: - Sync & Restore

    func sync(local: RentBookSnapshot, accessToken: String, restoreOnly: Bool) async throws -> (snapshot: RentBookSnapshot, spreadsheetId: String, recoveredExisting: Bool, createdNew: Bool) {
        let (spreadsheetId, createdNew, recoveredExisting) = try await ensureConnectedSpreadsheet(token: accessToken)

        if restoreOnly {
            let remote = try await pullRemoteDataset(spreadsheetId: spreadsheetId, token: accessToken)
            if remote.isEmpty, let backup = try await pullDriveJsonBackup(token: accessToken), !backup.isEmpty {
                return (backup, spreadsheetId, true, createdNew)
            }
            return (remote, spreadsheetId, recoveredExisting || !remote.isEmpty, createdNew)
        }

        var remote: RentBookSnapshot
        if createdNew {
            remote = .empty
        } else {
            remote = try await pullRemoteDataset(spreadsheetId: spreadsheetId, token: accessToken)
        }

        var recoveredBackup = false
        if remote.isEmpty, let backup = try await pullDriveJsonBackup(token: accessToken), !backup.isEmpty {
            remote = backup
            recoveredBackup = true
        }

        let merged = RentBookStoreHelper.mergeSnapshots(local: local, remote: remote)
        try await pushDataset(spreadsheetId: spreadsheetId, snapshot: merged, token: accessToken)
        return (merged, spreadsheetId, recoveredExisting || recoveredBackup, createdNew)
    }

    // MARK: - Drive Folder & Spreadsheet Discovery / Creation

    private func ensureDriveFolder(token: String) async throws -> String {
        if let saved = UserDefaults.standard.string(forKey: udFolderKey), !saved.isEmpty {
            if let meta: DriveFileMeta = try? await requestJSON(
                url: "https://www.googleapis.com/drive/v3/files/\(saved)?fields=id,trashed",
                token: token
            ), meta.trashed != true {
                return meta.id
            }
        }

        let q = "name = '\(Self.folderName)' and mimeType = 'application/vnd.google-apps.folder' and trashed = false"
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let list: DriveFileList = try await requestJSON(
            url: "https://www.googleapis.com/drive/v3/files?q=\(q)&fields=files(id,name)&orderBy=modifiedTime%20desc",
            token: token
        )
        if let first = list.files.first {
            UserDefaults.standard.set(first.id, forKey: udFolderKey)
            return first.id
        }

        let body: [String: Any] = [
            "name": Self.folderName,
            "mimeType": "application/vnd.google-apps.folder"
        ]
        let created: DriveFileMeta = try await requestJSON(
            url: "https://www.googleapis.com/drive/v3/files?fields=id",
            method: "POST",
            bodyObject: body,
            token: token
        )
        UserDefaults.standard.set(created.id, forKey: udFolderKey)
        return created.id
    }

    private func ensureConnectedSpreadsheet(token: String) async throws -> (id: String, createdNew: Bool, recoveredExisting: Bool) {
        let existing = savedSpreadsheetId
        if !existing.isEmpty {
            do {
                let meta: SpreadsheetMeta = try await requestJSON(
                    url: "https://sheets.googleapis.com/v4/spreadsheets/\(existing)?fields=spreadsheetId,properties.title,sheets.properties(sheetId,title)",
                    token: token
                )
                try await ensureAllTabsExist(meta: meta, token: token)
                return (meta.spreadsheetId, false, false)
            } catch SyncServiceError.unauthorized {
                throw SyncServiceError.unauthorized
            } catch SyncServiceError.httpError(let code, _) where code == 403 {
                throw SyncServiceError.forbidden("This Gmail account does not have Editor access to that RentBook Database Sheet.")
            } catch {
                // Fall back to Drive search below if Sheet was moved or inaccessible
            }
        }

        let q = "name = '\(Self.spreadsheetName)' and mimeType = 'application/vnd.google-apps.spreadsheet' and trashed = false"
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let list: DriveFileList = try await requestJSON(
            url: "https://www.googleapis.com/drive/v3/files?q=\(q)&fields=files(id,name)&orderBy=modifiedTime%20desc",
            token: token
        )
        if let found = list.files.first {
            savedSpreadsheetId = found.id
            let meta: SpreadsheetMeta = try await requestJSON(
                url: "https://sheets.googleapis.com/v4/spreadsheets/\(found.id)?fields=spreadsheetId,properties.title,sheets.properties(sheetId,title)",
                token: token
            )
            try await ensureAllTabsExist(meta: meta, token: token)
            return (found.id, false, true)
        }

        let folderId = try await ensureDriveFolder(token: token)
        let sheetsPayload: [[String: Any]] = Self.sheetSchemas.map { schema in
            ["properties": ["title": schema.title, "gridProperties": ["frozenRowCount": 1]]]
        }
        let created: SpreadsheetMeta = try await requestJSON(
            url: "https://sheets.googleapis.com/v4/spreadsheets",
            method: "POST",
            bodyObject: [
                "properties": ["title": Self.spreadsheetName],
                "sheets": sheetsPayload
            ],
            token: token
        )
        savedSpreadsheetId = created.spreadsheetId

        if !folderId.isEmpty {
            if let fileMeta: DriveParentsMeta = try? await requestJSON(
                url: "https://www.googleapis.com/drive/v3/files/\(created.spreadsheetId)?fields=parents",
                token: token
            ) {
                let prev = (fileMeta.parents ?? []).joined(separator: ",")
                let _: DriveFileMeta? = try? await requestJSON(
                    url: "https://www.googleapis.com/drive/v3/files/\(created.spreadsheetId)?addParents=\(folderId)&removeParents=\(prev)",
                    method: "PATCH",
                    token: token
                )
            }
        }

        try await writeHeadersAndStyle(meta: created, token: token)
        return (created.spreadsheetId, true, false)
    }

    private func ensureAllTabsExist(meta: SpreadsheetMeta, token: String) async throws {
        let existing = Set((meta.sheets ?? []).map { $0.properties.title })
        let missing = Self.sheetSchemas.filter { !existing.contains($0.title) }
        guard !missing.isEmpty else { return }

        let reqs: [[String: Any]] = missing.map { schema in
            ["addSheet": ["properties": ["title": schema.title, "gridProperties": ["frozenRowCount": 1]]]]
        }
        let _: RawJSON? = try await requestJSON(
            url: "https://sheets.googleapis.com/v4/spreadsheets/\(meta.spreadsheetId):batchUpdate",
            method: "POST",
            bodyObject: ["requests": reqs],
            token: token
        )

        let data: [[String: Any]] = missing.map { ["range": "\($0.title)!A1", "values": [$0.cols]] }
        let _: RawJSON? = try await requestJSON(
            url: "https://sheets.googleapis.com/v4/spreadsheets/\(meta.spreadsheetId)/values:batchUpdate",
            method: "POST",
            bodyObject: ["valueInputOption": "RAW", "data": data],
            token: token
        )
    }

    private func writeHeadersAndStyle(meta: SpreadsheetMeta, token: String) async throws {
        let data: [[String: Any]] = Self.sheetSchemas.map { ["range": "\($0.title)!A1", "values": [$0.cols]] }
        let _: RawJSON? = try await requestJSON(
            url: "https://sheets.googleapis.com/v4/spreadsheets/\(meta.spreadsheetId)/values:batchUpdate",
            method: "POST",
            bodyObject: ["valueInputOption": "RAW", "data": data],
            token: token
        )

        let styleReqs: [[String: Any]] = (meta.sheets ?? []).map { sheet in
            [
                "repeatCell": [
                    "range": ["sheetId": sheet.properties.sheetId, "startRowIndex": 0, "endRowIndex": 1],
                    "cell": [
                        "userEnteredFormat": [
                            "backgroundColor": ["red": 0.0, "green": 0.36, "blue": 0.34],
                            "textFormat": ["bold": true, "foregroundColor": ["red": 1.0, "green": 1.0, "blue": 1.0]]
                        ]
                    ],
                    "fields": "userEnteredFormat(backgroundColor,textFormat)"
                ]
            ]
        }
        if !styleReqs.isEmpty {
            let _: RawJSON? = try? await requestJSON(
                url: "https://sheets.googleapis.com/v4/spreadsheets/\(meta.spreadsheetId):batchUpdate",
                method: "POST",
                bodyObject: ["requests": styleReqs],
                token: token
            )
        }
    }

    // MARK: - Sheets Serialization / Deserialization

    private func pullRemoteDataset(spreadsheetId: String, token: String) async throws -> RentBookSnapshot {
        let rangesQuery = Self.sheetSchemas
            .map { "ranges=" + ("\($0.title)!A1:AF5000".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "") }
            .joined(separator: "&")
        let resp: ValueRangesResponse = try await requestJSON(
            url: "https://sheets.googleapis.com/v4/spreadsheets/\(spreadsheetId)/values:batchGet?\(rangesQuery)",
            token: token
        )

        var byTitle: [String: [[String]]] = [:]
        for vr in resp.valueRanges ?? [] {
            let title = String(vr.range.split(separator: "!").first ?? "").replacingOccurrences(of: "'", with: "")
            byTitle[title] = vr.values ?? []
        }

        func parseObjects(_ title: String) -> [[String: String]] {
            guard let rows = byTitle[title], rows.count >= 2 else { return [] }
            let headers = rows[0]
            var out: [[String: String]] = []
            for row in rows.dropFirst() {
                guard let first = row.first, !first.isEmpty else { continue }
                var dict: [String: String] = [:]
                for (idx, h) in headers.enumerated() {
                    dict[h] = idx < row.count ? row[idx] : ""
                }
                out.append(dict)
            }
            return out
        }

        func num(_ s: String?) -> Double { Double(s ?? "") ?? 0 }
        func int64(_ s: String?) -> Int64 { Int64(Double(s ?? "") ?? 0) }
        func optInt64(_ s: String?) -> Int64? {
            guard let str = s, !str.isEmpty else { return nil }
            let val = Int64(Double(str) ?? 0)
            return val > 0 ? val : nil
        }

        let buildings = parseObjects("Buildings").map { d in
            RBBuildingDTO(
                id: d["id"] ?? "",
                name: d["name"] ?? "",
                address: d["address"] ?? "",
                defaultElecRate: num(d["defaultElecRate"]) == 0 ? 8 : num(d["defaultElecRate"]),
                defaultMaintenance: num(d["defaultMaintenance"]),
                createdBy: d["createdBy"] ?? "",
                createdAt: int64(d["createdAt"]),
                updatedAt: int64(d["updatedAt"]),
                deletedAt: optInt64(d["deletedAt"])
            )
        }

        let rooms = parseObjects("Rooms").map { d in
            RBRoomDTO(
                id: d["id"] ?? "",
                buildingId: d["buildingId"] ?? "",
                roomNumber: d["roomNumber"] ?? "",
                rent: num(d["rent"]),
                advanceDeposit: num(d["advanceDeposit"]),
                electricityRate: (d["electricityRate"] ?? "").isEmpty ? 8 : num(d["electricityRate"]),
                meterCharge: num(d["meterCharge"]),
                type: (d["type"] ?? "").isEmpty ? "Single" : d["type"]!,
                capacity: max(1, Int(num(d["capacity"]))),
                status: (d["status"] ?? "").isEmpty ? "Available" : d["status"]!,
                lastMeterReading: num(d["lastMeterReading"]),
                createdAt: int64(d["createdAt"]),
                updatedAt: int64(d["updatedAt"]),
                deletedAt: optInt64(d["deletedAt"])
            )
        }

        let tenants = parseObjects("Tenants").map { d in
            RBTenantDTO(
                id: d["id"] ?? "",
                buildingId: d["buildingId"] ?? "",
                fullName: d["fullName"] ?? "",
                contactNumber: d["contactNumber"] ?? "",
                alternatePhone: d["alternatePhone"] ?? "",
                job: d["job"] ?? "",
                aadhaarNumber: d["aadhaarNumber"] ?? "",
                photoBase64: (d["photo1"] ?? "") + (d["photo2"] ?? ""),
                aadhaarImgBase64: (d["aadhaarImg1"] ?? "") + (d["aadhaarImg2"] ?? ""),
                aadhaarBackBase64: (d["aadhaarBack1"] ?? "") + (d["aadhaarBack2"] ?? ""),
                createdBy: d["createdBy"] ?? "",
                createdAt: int64(d["createdAt"]),
                updatedAt: int64(d["updatedAt"]),
                deletedAt: optInt64(d["deletedAt"])
            )
        }

        let bookings = parseObjects("Bookings").map { d in
            RBBookingDTO(
                id: d["id"] ?? "",
                buildingId: d["buildingId"] ?? "",
                roomId: d["roomId"] ?? "",
                tenantId: d["tenantId"] ?? "",
                startDate: d["startDate"] ?? "",
                advanceDeposit: num(d["advanceDeposit"]),
                tenantRole: (d["tenantRole"] ?? "").isEmpty ? "primary" : d["tenantRole"]!,
                electricityMode: (d["electricityMode"] ?? "").isEmpty ? "meter" : d["electricityMode"]!,
                fixedElectricityAmount: num(d["fixedElectricityAmount"]),
                prorateFirstMonth: d["prorateFirstMonth"] != "0" && d["prorateFirstMonth"] != "false",
                refName: d["refName"] ?? "",
                refContact: d["refContact"] ?? "",
                notes: d["notes"] ?? "",
                status: (d["status"] ?? "") == "Active" ? "Active" : "Ended",
                moveOutDate: d["moveOutDate"] ?? "",
                vacateNotes: d["vacateNotes"] ?? "",
                createdBy: d["createdBy"] ?? "",
                vacatedBy: d["vacatedBy"] ?? "",
                createdAt: int64(d["createdAt"]),
                updatedAt: int64(d["updatedAt"]),
                deletedAt: optInt64(d["deletedAt"])
            )
        }

        let bookingDeposits = parseObjects("BookingDeposits").map { d in
            RBBookingDepositDTO(
                id: d["id"] ?? "",
                bookingId: d["bookingId"] ?? "",
                amount: num(d["amount"]),
                paidOn: d["paidOn"] ?? "",
                method: (d["method"] ?? "").isEmpty ? "Cash" : d["method"]!,
                createdAt: int64(d["createdAt"]),
                updatedAt: int64(d["updatedAt"]),
                deletedAt: optInt64(d["deletedAt"])
            )
        }

        let readings = parseObjects("MeterReadings").map { d in
            RBMeterReadingDTO(
                id: d["id"] ?? "",
                buildingId: d["buildingId"] ?? "",
                roomId: d["roomId"] ?? "",
                monthKey: d["monthKey"] ?? "",
                readingDate: d["readingDate"] ?? "",
                prevReading: num(d["prevReading"]),
                currReading: num(d["currReading"]),
                unitsUsed: num(d["unitsUsed"]),
                savedBy: d["savedBy"] ?? "",
                createdAt: int64(d["createdAt"]),
                updatedAt: int64(d["updatedAt"]),
                deletedAt: optInt64(d["deletedAt"])
            )
        }

        let bills = parseObjects("Bills").map { d in
            let fixedStr = d["fixedElectricityAmount"] ?? ""
            return RBMonthlyBillDTO(
                id: d["id"] ?? "",
                buildingId: d["buildingId"] ?? "",
                roomId: d["roomId"] ?? "",
                bookingId: d["bookingId"] ?? "",
                tenantId: d["tenantId"] ?? "",
                month: Int(num(d["month"])),
                year: Int(num(d["year"])),
                rentAmount: num(d["rentAmount"]),
                prevMeter: num(d["prevMeter"]),
                currMeter: num(d["currMeter"]),
                unitsConsumed: num(d["unitsConsumed"]),
                ratePerUnit: num(d["ratePerUnit"]),
                elecCharge: num(d["elecCharge"]),
                fixedElectricityAmount: fixedStr.isEmpty ? nil : num(fixedStr),
                maintenanceCharge: num(d["maintenanceCharge"]),
                meterCharge: num(d["meterCharge"]),
                discount: num(d["discount"]),
                totalPayable: num(d["totalPayable"]),
                amountPaid: num(d["amountPaid"]),
                balanceDue: num(d["balanceDue"]),
                status: (d["status"] ?? "").isEmpty ? "Unpaid" : d["status"]!,
                finalBillThrough: d["finalBillThrough"] ?? "",
                createdBy: d["createdBy"] ?? "",
                updatedBy: d["updatedBy"] ?? "",
                createdAt: int64(d["createdAt"]),
                updatedAt: int64(d["updatedAt"]),
                deletedAt: optInt64(d["deletedAt"])
            )
        }

        let payments = parseObjects("Payments").map { d in
            RBPaymentDTO(
                id: d["id"] ?? "",
                receiptNo: d["receiptNo"] ?? "",
                billId: d["billId"] ?? "",
                buildingId: d["buildingId"] ?? "",
                roomId: d["roomId"] ?? "",
                tenantId: d["tenantId"] ?? "",
                amountReceived: num(d["amountReceived"]),
                paymentDate: d["paymentDate"] ?? "",
                paymentMethod: (d["paymentMethod"] ?? "").isEmpty ? "UPI" : d["paymentMethod"]!,
                notes: d["notes"] ?? "",
                recordedBy: d["recordedBy"] ?? "",
                balanceAfterPayment: num(d["balanceAfterPayment"]),
                totalPaidAfterPayment: num(d["totalPaidAfterPayment"]),
                createdAt: int64(d["createdAt"]),
                updatedAt: int64(d["updatedAt"]),
                deletedAt: optInt64(d["deletedAt"])
            )
        }

        var settings = RBSettingsDTO.default()
        let settingRows = parseObjects("Settings")
        if let row = settingRows.first(where: { $0["key"] == "rentbook_settings" || $0["key"] == "workspace_settings" }),
           let jsonData = row["value"]?.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(RBSettingsDTO.self, from: jsonData) {
            settings = decoded
        }

        return RentBookSnapshot(
            buildings: buildings, rooms: rooms, tenants: tenants, bookings: bookings, bookingDeposits: bookingDeposits,
            meterReadings: readings, bills: bills, payments: payments, settings: settings
        )
    }

    private func splitCell(_ value: String) -> (String, String) {
        if value.count <= Self.maxCellChars {
            return (value, "")
        }
        let idx1 = value.index(value.startIndex, offsetBy: Self.maxCellChars)
        let first = String(value[..<idx1])
        let rem = String(value[idx1...])
        let second = String(rem.prefix(Self.maxCellChars))
        return (first, second)
    }

    private func pushDataset(spreadsheetId: String, snapshot: RentBookSnapshot, token: String) async throws {
        let ranges = Self.sheetSchemas.map { "\($0.title)!A1:AF5000" }
        let _: RawJSON? = try await requestJSON(
            url: "https://sheets.googleapis.com/v4/spreadsheets/\(spreadsheetId)/values:batchClear",
            method: "POST",
            bodyObject: ["ranges": ranges],
            token: token
        )

        func rowStr(_ v: Any?) -> String {
            if let d = v as? Double {
                return d.truncatingRemainder(dividingBy: 1) == 0 ? String(Int64(d)) : String(d)
            }
            if let i = v as? Int { return String(i) }
            if let i64 = v as? Int64 { return String(i64) }
            return String(describing: v ?? "")
        }

        var valueData: [[String: Any]] = []

        valueData.append([
            "range": "Buildings!A1",
            "values": [Self.sheetSchemas[0].cols] + snapshot.buildings.map { b in
                [b.id, b.name, b.address, rowStr(b.defaultElecRate), rowStr(b.defaultMaintenance), b.createdBy, rowStr(b.createdAt), rowStr(b.updatedAt), b.deletedAt.map { String($0) } ?? ""]
            }
        ])

        valueData.append([
            "range": "Rooms!A1",
            "values": [Self.sheetSchemas[1].cols] + snapshot.rooms.map { r in
                [r.id, r.buildingId, r.roomNumber, rowStr(r.rent), rowStr(r.advanceDeposit ?? 0), rowStr(r.electricityRate ?? 8), rowStr(r.meterCharge ?? 0), r.type, rowStr(r.capacity), r.status, rowStr(r.lastMeterReading), rowStr(r.createdAt), rowStr(r.updatedAt), r.deletedAt.map { String($0) } ?? ""]
            }
        ])

        valueData.append([
            "range": "Tenants!A1",
            "values": [Self.sheetSchemas[2].cols] + snapshot.tenants.map { t in
                let (p1, p2) = splitCell(t.photoBase64)
                let (a1, a2) = splitCell(t.aadhaarImgBase64)
                let (ab1, ab2) = splitCell(t.aadhaarBackBase64 ?? "")
                return [t.id, t.buildingId, t.fullName, t.contactNumber, t.job ?? "", t.aadhaarNumber, p1, p2, a1, a2, ab1, ab2, t.createdBy, rowStr(t.createdAt), rowStr(t.updatedAt), t.deletedAt.map { String($0) } ?? "", t.alternatePhone ?? ""]
            }
        ])

        valueData.append([
            "range": "Bookings!A1",
            "values": [Self.sheetSchemas[3].cols] + snapshot.bookings.map { bk in
                [bk.id, bk.buildingId, bk.roomId, bk.tenantId, bk.startDate, rowStr(bk.advanceDeposit), bk.tenantRole ?? "primary", bk.electricityMode ?? "meter", rowStr(bk.fixedElectricityAmount ?? 0), (bk.prorateFirstMonth ?? true) ? "1" : "0", bk.refName, bk.refContact, bk.notes, bk.status, bk.moveOutDate, bk.vacateNotes, bk.createdBy, bk.vacatedBy, rowStr(bk.createdAt), rowStr(bk.updatedAt), bk.deletedAt.map { String($0) } ?? ""]
            }
        ])

        valueData.append([
            "range": "BookingDeposits!A1",
            "values": [Self.sheetSchemas[4].cols] + (snapshot.bookingDeposits ?? []).map { dp in
                [dp.id, dp.bookingId, rowStr(dp.amount), dp.paidOn, (dp.method ?? "").isEmpty ? "Cash" : dp.method!, rowStr(dp.createdAt), rowStr(dp.updatedAt), dp.deletedAt.map { String($0) } ?? ""]
            }
        ])

        valueData.append([
            "range": "MeterReadings!A1",
            "values": [Self.sheetSchemas[5].cols] + snapshot.meterReadings.map { m in
                [m.id, m.buildingId, m.roomId, m.monthKey, m.readingDate ?? "", rowStr(m.prevReading), rowStr(m.currReading), rowStr(m.unitsUsed), m.savedBy, rowStr(m.createdAt), rowStr(m.updatedAt), m.deletedAt.map { String($0) } ?? ""]
            }
        ])

        valueData.append([
            "range": "Bills!A1",
            "values": [Self.sheetSchemas[6].cols] + snapshot.bills.map { bl in
                [bl.id, bl.buildingId, bl.roomId, bl.bookingId, bl.tenantId, rowStr(bl.month), rowStr(bl.year), rowStr(bl.rentAmount), rowStr(bl.prevMeter), rowStr(bl.currMeter), rowStr(bl.unitsConsumed), rowStr(bl.ratePerUnit), rowStr(bl.elecCharge), bl.fixedElectricityAmount.map { rowStr($0) } ?? "", rowStr(bl.maintenanceCharge), rowStr(bl.meterCharge ?? 0), rowStr(bl.discount ?? 0), rowStr(bl.totalPayable), rowStr(bl.amountPaid), rowStr(bl.balanceDue), bl.status, bl.createdBy, bl.updatedBy, rowStr(bl.createdAt), rowStr(bl.updatedAt), bl.deletedAt.map { String($0) } ?? "", bl.finalBillThrough ?? ""]
            }
        ])

        valueData.append([
            "range": "Payments!A1",
            "values": [Self.sheetSchemas[7].cols] + snapshot.payments.map { p in
                [p.id, p.receiptNo, p.billId, p.buildingId, p.roomId, p.tenantId, rowStr(p.amountReceived), p.paymentDate, p.paymentMethod, p.notes, p.recordedBy, rowStr(p.balanceAfterPayment), rowStr(p.totalPaidAfterPayment), rowStr(p.createdAt), rowStr(p.updatedAt), p.deletedAt.map { String($0) } ?? ""]
            }
        ])

        let settingsJson = (try? JSONEncoder().encode(snapshot.settings)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        valueData.append([
            "range": "Settings!A1",
            "values": [Self.sheetSchemas[8].cols, ["rentbook_settings", settingsJson, rowStr(snapshot.settings.updatedAt)]]
        ])

        let _: RawJSON? = try await requestJSON(
            url: "https://sheets.googleapis.com/v4/spreadsheets/\(spreadsheetId)/values:batchUpdate",
            method: "POST",
            bodyObject: ["valueInputOption": "RAW", "data": valueData],
            token: token
        )

        try? await upsertDriveJsonBackup(snapshot: snapshot, token: token)
    }

    // MARK: - Google Drive JSON Backup Snapshot

    private func pullDriveJsonBackup(token: String) async throws -> RentBookSnapshot? {
        let q = "name = '\(Self.backupFileName)' and trashed = false"
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let list: DriveFileList = try await requestJSON(
            url: "https://www.googleapis.com/drive/v3/files?q=\(q)&fields=files(id)&orderBy=modifiedTime%20desc",
            token: token
        )
        guard let fileId = list.files.first?.id else { return nil }
        guard let url = URL(string: "https://www.googleapis.com/drive/v3/files/\(fileId)?alt=media") else { return nil }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, res) = try await URLSession.shared.data(for: req)
        guard let http = res as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
        return try? JSONDecoder().decode(RentBookSnapshot.self, from: data)
    }

    private func upsertDriveJsonBackup(snapshot: RentBookSnapshot, token: String) async throws {
        let folderId = try await ensureDriveFolder(token: token)
        let q = "name = '\(Self.backupFileName)' and trashed = false"
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let list: DriveFileList = try await requestJSON(
            url: "https://www.googleapis.com/drive/v3/files?q=\(q)&fields=files(id)",
            token: token
        )
        let existingId = list.files.first?.id

        var metaDict: [String: Any] = ["name": Self.backupFileName, "mimeType": "application/json"]
        if existingId == nil { metaDict["parents"] = [folderId] }
        let metaData = try JSONSerialization.data(withJSONObject: metaDict)
        let jsonData = try JSONEncoder().encode(snapshot)

        let boundary = "RentBookBoundary\(UUID().uuidString.replacingOccurrences(of: "-", with: ""))"
        var body = Data()
        body.append("--\(boundary)\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n".data(using: .utf8)!)
        body.append(metaData)
        body.append("\r\n--\(boundary)\r\nContent-Type: application/json\r\n\r\n".data(using: .utf8)!)
        body.append(jsonData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        let endpoint = existingId != nil
            ? "https://www.googleapis.com/upload/drive/v3/files/\(existingId!)?uploadType=multipart"
            : "https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart"
        guard let url = URL(string: endpoint) else { return }

        var req = URLRequest(url: url)
        req.httpMethod = existingId != nil ? "PATCH" : "POST"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("multipart/related; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        req.httpBody = body

        let (_, res) = try await URLSession.shared.data(for: req)
        if let http = res as? HTTPURLResponse, http.statusCode == 401 {
            throw SyncServiceError.unauthorized
        }
    }

    // MARK: - HTTP Helper

    private func requestJSON<T: Decodable>(
        url urlString: String,
        method: String = "GET",
        bodyObject: Any? = nil,
        token: String
    ) async throws -> T {
        guard let url = URL(string: urlString) else { throw SyncServiceError.invalidResponse }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let obj = bodyObject {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: obj)
        }

        let (data, res) = try await URLSession.shared.data(for: req)
        guard let http = res as? HTTPURLResponse else { throw SyncServiceError.invalidResponse }
        if http.statusCode == 401 { throw SyncServiceError.unauthorized }
        guard (200...299).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw SyncServiceError.httpError(http.statusCode, msg)
        }
        if T.self == RawJSON.self, data.isEmpty {
            return RawJSON() as! T
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    // MARK: - Response Decodables

    private struct RawJSON: Decodable {}
    private struct DriveFileMeta: Decodable { let id: String; let trashed: Bool? }
    private struct DriveParentsMeta: Decodable { let parents: [String]? }
    private struct DriveFileList: Decodable { let files: [DriveFileMeta] }
    private struct SpreadsheetMeta: Decodable {
        let spreadsheetId: String
        let sheets: [SheetItem]?
        struct SheetItem: Decodable {
            let properties: SheetProps
            struct SheetProps: Decodable { let sheetId: Int; let title: String }
        }
    }
    private struct ValueRangesResponse: Decodable {
        let valueRanges: [ValueRange]?
        struct ValueRange: Decodable { let range: String; let values: [[String]]? }
    }
}
