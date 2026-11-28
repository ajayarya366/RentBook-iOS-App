import Foundation
import SwiftData
import SwiftUI

// MARK: - Constants & Theme

enum RentBookTheme {
    static let primaryBlue = Color(red: 0.0, green: 122.0 / 255.0, blue: 1.0)
    static let darkBlue = Color(red: 0.0, green: 81.0 / 255.0, blue: 213.0 / 255.0)
    static let indigoAccent = Color(red: 88.0 / 255.0, green: 86.0 / 255.0, blue: 214.0 / 255.0)
    static let softBlueTint = Color(red: 232.0 / 255.0, green: 241.0 / 255.0, blue: 1.0)
    static let canvasBg = Color(UIColor.systemGroupedBackground)
    static let cardBg = Color(UIColor.secondarySystemGroupedBackground)
    static let paidGreenBg = Color(red: 230.0 / 255.0, green: 246.0 / 255.0, blue: 236.0 / 255.0)
    static let paidGreenText = Color(red: 19.0 / 255.0, green: 121.0 / 255.0, blue: 71.0 / 255.0)
    static let unpaidRedBg = Color(red: 254.0 / 255.0, green: 236.0 / 255.0, blue: 235.0 / 255.0)
    static let unpaidRedText = Color(red: 217.0 / 255.0, green: 45.0 / 255.0, blue: 32.0 / 255.0)
    static let partialAmberBg = Color(red: 254.0 / 255.0, green: 244.0 / 255.0, blue: 226.0 / 255.0)
    static let partialAmberText = Color(red: 180.0 / 255.0, green: 83.0 / 255.0, blue: 9.0 / 255.0)
}

enum RentBookConstants {
    static let roomTypes = ["Single", "Double", "Triple", "1 BHK", "2 BHK", "Shop", "PG Bed", "Office"]
    static let paymentModes = ["UPI", "Cash", "Bank Transfer", "Cheque"]
    static let monthNames = Calendar.current.monthSymbols

    static func defaultCapacity(for roomType: String) -> Int {
        switch roomType {
        case "Double": return 2
        case "Triple": return 3
        case "PG Bed": return 4
        default: return 1
        }
    }
}

// MARK: - Formatting & Date Utilities

enum RBFormat {
    private static let inrFormatter: NumberFormatter = {
        let nf = NumberFormatter()
        nf.numberStyle = .currency
        nf.currencySymbol = "₹"
        nf.locale = Locale(identifier: "en_IN")
        nf.maximumFractionDigits = 2
        nf.minimumFractionDigits = 0
        return nf
    }()

    static func inr(_ amount: Double) -> String {
        let clean = amount.isFinite ? amount : 0
        if clean.truncatingRemainder(dividingBy: 1) == 0 {
            inrFormatter.minimumFractionDigits = 0
        } else {
            inrFormatter.minimumFractionDigits = 2
        }
        return inrFormatter.string(from: NSNumber(value: clean)) ?? "₹\(Int(clean))"
    }

    static func dateDisplay(_ iso: String) -> String {
        guard !iso.isEmpty else { return "—" }
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        if let d = df.date(from: iso) {
            let out = DateFormatter()
            out.dateFormat = "dd MMM yyyy"
            return out.string(from: d)
        }
        return iso
    }

    static func isoDate(_ date: Date = Date()) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        return df.string(from: date)
    }

    static func monthKey(_ date: Date = Date()) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM"
        df.locale = Locale(identifier: "en_US_POSIX")
        return df.string(from: date)
    }

    static func monthTitle(monthZeroBased: Int, year: Int) -> String {
        let names = RentBookConstants.monthNames
        let safeIdx = max(0, min(names.count - 1, monthZeroBased))
        return "\(names[safeIdx]) \(year)"
    }

    static func initials(_ fullName: String) -> String {
        let parts = fullName
            .split(separator: " ")
            .map { $0.filter { $0.isLetter || $0.isNumber } }
            .filter { !$0.isEmpty }
        if parts.isEmpty { return "?" }
        if parts.count == 1 {
            return String(parts[0].prefix(2)).uppercased()
        }
        let a = parts.first?.first.map(String.init) ?? ""
        let b = parts.last?.first.map(String.init) ?? ""
        return (a + b).uppercased()
    }

    static func nowMs() -> Int64 {
        Int64(Date().timeIntervalSince1970 * 1000.0)
    }

    static func genId(_ prefix: String) -> String {
        "\(prefix)_\(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(12).lowercased())"
    }
}

// MARK: - SwiftData Persistent Models (Offline-First iOS Storage)

@Model
final class RBBuilding {
    @Attribute(.unique) var id: String
    var name: String
    var address: String
    var defaultElecRate: Double
    var defaultMaintenance: Double
    var createdBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?

    init(
        id: String = RBFormat.genId("bld"),
        name: String,
        address: String = "",
        defaultElecRate: Double = 8,
        defaultMaintenance: Double = 0,
        createdBy: String = "Owner (User 1)",
        createdAt: Int64 = RBFormat.nowMs(),
        updatedAt: Int64 = RBFormat.nowMs(),
        deletedAt: Int64? = nil
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.defaultElecRate = defaultElecRate
        self.defaultMaintenance = defaultMaintenance
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}

@Model
final class RBRoom {
    @Attribute(.unique) var id: String
    var buildingId: String
    var roomNumber: String
    var rent: Double
    var type: String
    var capacity: Int
    var status: String // "Available" | "Occupied"
    var lastMeterReading: Double
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?

    init(
        id: String = RBFormat.genId("rm"),
        buildingId: String,
        roomNumber: String,
        rent: Double,
        type: String = "Single",
        capacity: Int = 1,
        status: String = "Available",
        lastMeterReading: Double = 0,
        createdAt: Int64 = RBFormat.nowMs(),
        updatedAt: Int64 = RBFormat.nowMs(),
        deletedAt: Int64? = nil
    ) {
        self.id = id
        self.buildingId = buildingId
        self.roomNumber = roomNumber
        self.rent = rent
        self.type = type
        self.capacity = capacity
        self.status = status
        self.lastMeterReading = lastMeterReading
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}

@Model
final class RBTenant {
    @Attribute(.unique) var id: String
    var buildingId: String
    var fullName: String
    var contactNumber: String
    var aadhaarNumber: String
    @Attribute(.externalStorage) var photoData: Data?
    @Attribute(.externalStorage) var aadhaarImgData: Data?
    var createdBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?

    init(
        id: String = RBFormat.genId("ten"),
        buildingId: String = "",
        fullName: String,
        contactNumber: String = "",
        aadhaarNumber: String = "",
        photoData: Data? = nil,
        aadhaarImgData: Data? = nil,
        createdBy: String = "Owner (User 1)",
        createdAt: Int64 = RBFormat.nowMs(),
        updatedAt: Int64 = RBFormat.nowMs(),
        deletedAt: Int64? = nil
    ) {
        self.id = id
        self.buildingId = buildingId
        self.fullName = fullName
        self.contactNumber = contactNumber
        self.aadhaarNumber = aadhaarNumber
        self.photoData = photoData
        self.aadhaarImgData = aadhaarImgData
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}

@Model
final class RBBooking {
    @Attribute(.unique) var id: String
    var buildingId: String
    var roomId: String
    var tenantId: String
    var startDate: String
    var advanceDeposit: Double
    var refName: String
    var refContact: String
    var notes: String
    var status: String // "Active" | "Vacated"
    var moveOutDate: String
    var vacateNotes: String
    var createdBy: String
    var vacatedBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?

    init(
        id: String = RBFormat.genId("bk"),
        buildingId: String,
        roomId: String,
        tenantId: String,
        startDate: String = RBFormat.isoDate(),
        advanceDeposit: Double = 0,
        refName: String = "",
        refContact: String = "",
        notes: String = "",
        status: String = "Active",
        moveOutDate: String = "",
        vacateNotes: String = "",
        createdBy: String = "Owner (User 1)",
        vacatedBy: String = "",
        createdAt: Int64 = RBFormat.nowMs(),
        updatedAt: Int64 = RBFormat.nowMs(),
        deletedAt: Int64? = nil
    ) {
        self.id = id
        self.buildingId = buildingId
        self.roomId = roomId
        self.tenantId = tenantId
        self.startDate = startDate
        self.advanceDeposit = advanceDeposit
        self.refName = refName
        self.refContact = refContact
        self.notes = notes
        self.status = status
        self.moveOutDate = moveOutDate
        self.vacateNotes = vacateNotes
        self.createdBy = createdBy
        self.vacatedBy = vacatedBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}

@Model
final class RBMeterReading {
    @Attribute(.unique) var id: String
    var buildingId: String
    var roomId: String
    var monthKey: String
    var prevReading: Double
    var currReading: Double
    var unitsUsed: Double
    var savedBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?

    init(
        id: String = RBFormat.genId("mr"),
        buildingId: String,
        roomId: String,
        monthKey: String,
        prevReading: Double,
        currReading: Double,
        unitsUsed: Double,
        savedBy: String = "Owner (User 1)",
        createdAt: Int64 = RBFormat.nowMs(),
        updatedAt: Int64 = RBFormat.nowMs(),
        deletedAt: Int64? = nil
    ) {
        self.id = id
        self.buildingId = buildingId
        self.roomId = roomId
        self.monthKey = monthKey
        self.prevReading = prevReading
        self.currReading = currReading
        self.unitsUsed = unitsUsed
        self.savedBy = savedBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}

@Model
final class RBMonthlyBill {
    @Attribute(.unique) var id: String
    var buildingId: String
    var roomId: String
    var bookingId: String
    var tenantId: String
    var month: Int // 0-based (0...11) for Sheet parity
    var year: Int
    var rentAmount: Double
    var prevMeter: Double
    var currMeter: Double
    var unitsConsumed: Double
    var ratePerUnit: Double
    var elecCharge: Double
    var maintenanceCharge: Double
    var totalPayable: Double
    var amountPaid: Double
    var balanceDue: Double
    var status: String // "Unpaid" | "Partial" | "Paid"
    var createdBy: String
    var updatedBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?

    init(
        id: String = RBFormat.genId("bil"),
        buildingId: String,
        roomId: String,
        bookingId: String = "",
        tenantId: String,
        month: Int,
        year: Int,
        rentAmount: Double,
        prevMeter: Double,
        currMeter: Double,
        unitsConsumed: Double,
        ratePerUnit: Double,
        elecCharge: Double,
        maintenanceCharge: Double,
        totalPayable: Double,
        amountPaid: Double = 0,
        balanceDue: Double,
        status: String = "Unpaid",
        createdBy: String = "Owner (User 1)",
        updatedBy: String = "Owner (User 1)",
        createdAt: Int64 = RBFormat.nowMs(),
        updatedAt: Int64 = RBFormat.nowMs(),
        deletedAt: Int64? = nil
    ) {
        self.id = id
        self.buildingId = buildingId
        self.roomId = roomId
        self.bookingId = bookingId
        self.tenantId = tenantId
        self.month = month
        self.year = year
        self.rentAmount = rentAmount
        self.prevMeter = prevMeter
        self.currMeter = currMeter
        self.unitsConsumed = unitsConsumed
        self.ratePerUnit = ratePerUnit
        self.elecCharge = elecCharge
        self.maintenanceCharge = maintenanceCharge
        self.totalPayable = totalPayable
        self.amountPaid = amountPaid
        self.balanceDue = balanceDue
        self.status = status
        self.createdBy = createdBy
        self.updatedBy = updatedBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}

@Model
final class RBPayment {
    @Attribute(.unique) var id: String
    var receiptNo: String
    var billId: String
    var buildingId: String
    var roomId: String
    var tenantId: String
    var amountReceived: Double
    var paymentDate: String
    var paymentMethod: String
    var notes: String
    var recordedBy: String
    var balanceAfterPayment: Double
    var totalPaidAfterPayment: Double
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?

    init(
        id: String = RBFormat.genId("pay"),
        receiptNo: String,
        billId: String,
        buildingId: String,
        roomId: String,
        tenantId: String,
        amountReceived: Double,
        paymentDate: String = RBFormat.isoDate(),
        paymentMethod: String = "UPI",
        notes: String = "",
        recordedBy: String = "Owner (User 1)",
        balanceAfterPayment: Double,
        totalPaidAfterPayment: Double,
        createdAt: Int64 = RBFormat.nowMs(),
        updatedAt: Int64 = RBFormat.nowMs(),
        deletedAt: Int64? = nil
    ) {
        self.id = id
        self.receiptNo = receiptNo
        self.billId = billId
        self.buildingId = buildingId
        self.roomId = roomId
        self.tenantId = tenantId
        self.amountReceived = amountReceived
        self.paymentDate = paymentDate
        self.paymentMethod = paymentMethod
        self.notes = notes
        self.recordedBy = recordedBy
        self.balanceAfterPayment = balanceAfterPayment
        self.totalPaidAfterPayment = totalPaidAfterPayment
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}

@Model
final class RBAppSettings {
    @Attribute(.unique) var id: String
    var usersJson: String
    var activeUserSlotId: String
    var landlordName: String
    var landlordPhone: String
    var upiId: String
    var receiptPrefix: String
    var nextReceiptSeq: Int
    var defaultElecRate: Double
    var updatedAt: Int64

    init(
        id: String = "rentbook_settings",
        usersJson: String = RBSettingsDTO.encodeUsers(RBSettingsDTO.defaultUsers),
        activeUserSlotId: String = "u1",
        landlordName: String = "RentBook Property",
        landlordPhone: String = "",
        upiId: String = "",
        receiptPrefix: String = "RB",
        nextReceiptSeq: Int = 1001,
        defaultElecRate: Double = 8,
        updatedAt: Int64 = 0
    ) {
        self.id = id
        self.usersJson = usersJson
        self.activeUserSlotId = activeUserSlotId
        self.landlordName = landlordName
        self.landlordPhone = landlordPhone
        self.upiId = upiId
        self.receiptPrefix = receiptPrefix
        self.nextReceiptSeq = nextReceiptSeq
        self.defaultElecRate = defaultElecRate
        self.updatedAt = updatedAt
    }
}

// MARK: - Codable Sync Snapshot DTOs (Matches Google Sheets + JSON Backup)

struct RBUserSlot: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var role: String
    var colorHex: String
}

struct RBBuildingDTO: Codable, Identifiable {
    var id: String
    var name: String
    var address: String
    var defaultElecRate: Double
    var defaultMaintenance: Double
    var createdBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?
}

struct RBRoomDTO: Codable, Identifiable {
    var id: String
    var buildingId: String
    var roomNumber: String
    var rent: Double
    var type: String
    var capacity: Int
    var status: String
    var lastMeterReading: Double
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?
}

struct RBTenantDTO: Codable, Identifiable {
    var id: String
    var buildingId: String
    var fullName: String
    var contactNumber: String
    var aadhaarNumber: String
    var photoBase64: String
    var aadhaarImgBase64: String
    var createdBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?
}

struct RBBookingDTO: Codable, Identifiable {
    var id: String
    var buildingId: String
    var roomId: String
    var tenantId: String
    var startDate: String
    var advanceDeposit: Double
    var refName: String
    var refContact: String
    var notes: String
    var status: String
    var moveOutDate: String
    var vacateNotes: String
    var createdBy: String
    var vacatedBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?
}

struct RBMeterReadingDTO: Codable, Identifiable {
    var id: String
    var buildingId: String
    var roomId: String
    var monthKey: String
    var prevReading: Double
    var currReading: Double
    var unitsUsed: Double
    var savedBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?
}

struct RBMonthlyBillDTO: Codable, Identifiable {
    var id: String
    var buildingId: String
    var roomId: String
    var bookingId: String
    var tenantId: String
    var month: Int
    var year: Int
    var rentAmount: Double
    var prevMeter: Double
    var currMeter: Double
    var unitsConsumed: Double
    var ratePerUnit: Double
    var elecCharge: Double
    var maintenanceCharge: Double
    var totalPayable: Double
    var amountPaid: Double
    var balanceDue: Double
    var status: String
    var createdBy: String
    var updatedBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?
}

struct RBPaymentDTO: Codable, Identifiable {
    var id: String
    var receiptNo: String
    var billId: String
    var buildingId: String
    var roomId: String
    var tenantId: String
    var amountReceived: Double
    var paymentDate: String
    var paymentMethod: String
    var notes: String
    var recordedBy: String
    var balanceAfterPayment: Double
    var totalPaidAfterPayment: Double
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?
}

struct RBSettingsDTO: Codable {
    var users: [RBUserSlot]
    var activeUserSlotId: String
    var landlordName: String
    var landlordPhone: String
    var upiId: String
    var receiptPrefix: String
    var nextReceiptSeq: Int
    var defaultElecRate: Double
    var updatedAt: Int64

    static let defaultUsers: [RBUserSlot] = [
        RBUserSlot(id: "u1", name: "Owner (User 1)", role: "Admin", colorHex: "#007AFF"),
        RBUserSlot(id: "u2", name: "Partner (User 2)", role: "Co-Owner", colorHex: "#1D6FA5"),
        RBUserSlot(id: "u3", name: "Manager (User 3)", role: "Caretaker", colorHex: "#B4690E")
    ]

    static func `default`() -> RBSettingsDTO {
        RBSettingsDTO(
            users: defaultUsers,
            activeUserSlotId: "u1",
            landlordName: "RentBook Property",
            landlordPhone: "",
            upiId: "",
            receiptPrefix: "RB",
            nextReceiptSeq: 1001,
            defaultElecRate: 8,
            updatedAt: 0
        )
    }

    static func encodeUsers(_ users: [RBUserSlot]) -> String {
        guard let data = try? JSONEncoder().encode(users),
              let str = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return str
    }

    static func decodeUsers(_ json: String) -> [RBUserSlot] {
        guard let data = json.data(using: .utf8),
              let arr = try? JSONDecoder().decode([RBUserSlot].self, from: data),
              arr.count == 3 else {
            return defaultUsers
        }
        return arr
    }
}

struct RentBookSnapshot: Codable {
    var buildings: [RBBuildingDTO]
    var rooms: [RBRoomDTO]
    var tenants: [RBTenantDTO]
    var bookings: [RBBookingDTO]
    var meterReadings: [RBMeterReadingDTO]
    var bills: [RBMonthlyBillDTO]
    var payments: [RBPaymentDTO]
    var settings: RBSettingsDTO

    static let empty = RentBookSnapshot(
        buildings: [],
        rooms: [],
        tenants: [],
        bookings: [],
        meterReadings: [],
        bills: [],
        payments: [],
        settings: .default()
    )

    var isEmpty: Bool {
        buildings.isEmpty && rooms.isEmpty && tenants.isEmpty && bookings.isEmpty && bills.isEmpty && payments.isEmpty
    }
}

// MARK: - SwiftData Helpers & Merge Engine

@MainActor
enum RentBookStoreHelper {
    static func recalculateRoomStatus(context: ModelContext, roomId: String) {
        let allRooms = (try? context.fetch(FetchDescriptor<RBRoom>())) ?? []
        guard let room = allRooms.first(where: { $0.id == roomId && $0.deletedAt == nil }) else { return }
        let allBookings = (try? context.fetch(FetchDescriptor<RBBooking>())) ?? []
        let activeCount = allBookings.filter {
            $0.deletedAt == nil && $0.roomId == roomId && $0.status == "Active"
        }.count
        let next = activeCount > 0 ? "Occupied" : "Available"
        if room.status != next {
            room.status = next
            room.updatedAt = RBFormat.nowMs()
        }
    }

    static func ensureSettings(context: ModelContext) -> RBAppSettings {
        let list = (try? context.fetch(FetchDescriptor<RBAppSettings>())) ?? []
        if let first = list.first { return first }
        let created = RBAppSettings()
        context.insert(created)
        try? context.save()
        return created
    }

    static func exportSnapshot(context: ModelContext) -> RentBookSnapshot {
        let buildings = ((try? context.fetch(FetchDescriptor<RBBuilding>())) ?? []).map {
            RBBuildingDTO(
                id: $0.id, name: $0.name, address: $0.address,
                defaultElecRate: $0.defaultElecRate, defaultMaintenance: $0.defaultMaintenance,
                createdBy: $0.createdBy, createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let rooms = ((try? context.fetch(FetchDescriptor<RBRoom>())) ?? []).map {
            RBRoomDTO(
                id: $0.id, buildingId: $0.buildingId, roomNumber: $0.roomNumber, rent: $0.rent,
                type: $0.type, capacity: $0.capacity, status: $0.status, lastMeterReading: $0.lastMeterReading,
                createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let tenants = ((try? context.fetch(FetchDescriptor<RBTenant>())) ?? []).map {
            RBTenantDTO(
                id: $0.id, buildingId: $0.buildingId, fullName: $0.fullName,
                contactNumber: $0.contactNumber, aadhaarNumber: $0.aadhaarNumber,
                photoBase64: $0.photoData.map { "data:image/jpeg;base64,\($0.base64EncodedString())" } ?? "",
                aadhaarImgBase64: $0.aadhaarImgData.map { "data:image/jpeg;base64,\($0.base64EncodedString())" } ?? "",
                createdBy: $0.createdBy, createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let bookings = ((try? context.fetch(FetchDescriptor<RBBooking>())) ?? []).map {
            RBBookingDTO(
                id: $0.id, buildingId: $0.buildingId, roomId: $0.roomId, tenantId: $0.tenantId,
                startDate: $0.startDate, advanceDeposit: $0.advanceDeposit, refName: $0.refName,
                refContact: $0.refContact, notes: $0.notes, status: $0.status,
                moveOutDate: $0.moveOutDate, vacateNotes: $0.vacateNotes,
                createdBy: $0.createdBy, vacatedBy: $0.vacatedBy,
                createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let readings = ((try? context.fetch(FetchDescriptor<RBMeterReading>())) ?? []).map {
            RBMeterReadingDTO(
                id: $0.id, buildingId: $0.buildingId, roomId: $0.roomId, monthKey: $0.monthKey,
                prevReading: $0.prevReading, currReading: $0.currReading, unitsUsed: $0.unitsUsed,
                savedBy: $0.savedBy, createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let bills = ((try? context.fetch(FetchDescriptor<RBMonthlyBill>())) ?? []).map {
            RBMonthlyBillDTO(
                id: $0.id, buildingId: $0.buildingId, roomId: $0.roomId, bookingId: $0.bookingId,
                tenantId: $0.tenantId, month: $0.month, year: $0.year, rentAmount: $0.rentAmount,
                prevMeter: $0.prevMeter, currMeter: $0.currMeter, unitsConsumed: $0.unitsConsumed,
                ratePerUnit: $0.ratePerUnit, elecCharge: $0.elecCharge, maintenanceCharge: $0.maintenanceCharge,
                totalPayable: $0.totalPayable, amountPaid: $0.amountPaid, balanceDue: $0.balanceDue,
                status: $0.status, createdBy: $0.createdBy, updatedBy: $0.updatedBy,
                createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let payments = ((try? context.fetch(FetchDescriptor<RBPayment>())) ?? []).map {
            RBPaymentDTO(
                id: $0.id, receiptNo: $0.receiptNo, billId: $0.billId, buildingId: $0.buildingId,
                roomId: $0.roomId, tenantId: $0.tenantId, amountReceived: $0.amountReceived,
                paymentDate: $0.paymentDate, paymentMethod: $0.paymentMethod, notes: $0.notes,
                recordedBy: $0.recordedBy, balanceAfterPayment: $0.balanceAfterPayment,
                totalPaidAfterPayment: $0.totalPaidAfterPayment,
                createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let st = ensureSettings(context: context)
        let settings = RBSettingsDTO(
            users: RBSettingsDTO.decodeUsers(st.usersJson),
            activeUserSlotId: st.activeUserSlotId,
            landlordName: st.landlordName,
            landlordPhone: st.landlordPhone,
            upiId: st.upiId,
            receiptPrefix: st.receiptPrefix,
            nextReceiptSeq: st.nextReceiptSeq,
            defaultElecRate: st.defaultElecRate,
            updatedAt: st.updatedAt
        )
        return RentBookSnapshot(
            buildings: buildings, rooms: rooms, tenants: tenants, bookings: bookings,
            meterReadings: readings, bills: bills, payments: payments, settings: settings
        )
    }

    nonisolated static func mergeSnapshots(local: RentBookSnapshot, remote: RentBookSnapshot) -> RentBookSnapshot {
        func mergeList<T>(_ a: [T], _ b: [T], id: (T) -> String, ts: (T) -> Int64) -> [T] {
            var dict: [String: T] = [:]
            for item in a { dict[id(item)] = item }
            for item in b {
                let k = id(item)
                if let ex = dict[k] {
                    if ts(item) >= ts(ex) { dict[k] = item }
                } else {
                    dict[k] = item
                }
            }
            return Array(dict.values)
        }

        let chosenSettings: RBSettingsDTO = {
            var s = remote.settings.updatedAt >= local.settings.updatedAt ? remote.settings : local.settings
            s.activeUserSlotId = local.settings.activeUserSlotId
            return s
        }()

        return RentBookSnapshot(
            buildings: mergeList(local.buildings, remote.buildings, id: { $0.id }, ts: { $0.deletedAt ?? $0.updatedAt }),
            rooms: mergeList(local.rooms, remote.rooms, id: { $0.id }, ts: { $0.deletedAt ?? $0.updatedAt }),
            tenants: mergeList(local.tenants, remote.tenants, id: { $0.id }, ts: { $0.deletedAt ?? $0.updatedAt }),
            bookings: mergeList(local.bookings, remote.bookings, id: { $0.id }, ts: { $0.deletedAt ?? $0.updatedAt }),
            meterReadings: mergeList(local.meterReadings, remote.meterReadings, id: { $0.id }, ts: { $0.deletedAt ?? $0.updatedAt }),
            bills: mergeList(local.bills, remote.bills, id: { $0.id }, ts: { $0.deletedAt ?? $0.updatedAt }),
            payments: mergeList(local.payments, remote.payments, id: { $0.id }, ts: { $0.deletedAt ?? $0.updatedAt }),
            settings: chosenSettings
        )
    }

    static func applySnapshot(_ snapshot: RentBookSnapshot, to context: ModelContext, clearFirst: Bool = true) {
        if clearFirst {
            try? context.delete(model: RBBuilding.self)
            try? context.delete(model: RBRoom.self)
            try? context.delete(model: RBTenant.self)
            try? context.delete(model: RBBooking.self)
            try? context.delete(model: RBMeterReading.self)
            try? context.delete(model: RBMonthlyBill.self)
            try? context.delete(model: RBPayment.self)
        }

        for b in snapshot.buildings {
            context.insert(RBBuilding(
                id: b.id, name: b.name, address: b.address,
                defaultElecRate: b.defaultElecRate, defaultMaintenance: b.defaultMaintenance,
                createdBy: b.createdBy, createdAt: b.createdAt, updatedAt: b.updatedAt, deletedAt: b.deletedAt
            ))
        }
        for r in snapshot.rooms {
            context.insert(RBRoom(
                id: r.id, buildingId: r.buildingId, roomNumber: r.roomNumber, rent: r.rent,
                type: r.type, capacity: max(1, r.capacity), status: r.status,
                lastMeterReading: r.lastMeterReading, createdAt: r.createdAt, updatedAt: r.updatedAt, deletedAt: r.deletedAt
            ))
        }
        for t in snapshot.tenants {
            context.insert(RBTenant(
                id: t.id, buildingId: t.buildingId, fullName: t.fullName,
                contactNumber: t.contactNumber, aadhaarNumber: t.aadhaarNumber,
                photoData: decodeBase64Image(t.photoBase64),
                aadhaarImgData: decodeBase64Image(t.aadhaarImgBase64),
                createdBy: t.createdBy, createdAt: t.createdAt, updatedAt: t.updatedAt, deletedAt: t.deletedAt
            ))
        }
        for bk in snapshot.bookings {
            context.insert(RBBooking(
                id: bk.id, buildingId: bk.buildingId, roomId: bk.roomId, tenantId: bk.tenantId,
                startDate: bk.startDate, advanceDeposit: bk.advanceDeposit, refName: bk.refName,
                refContact: bk.refContact, notes: bk.notes, status: bk.status,
                moveOutDate: bk.moveOutDate, vacateNotes: bk.vacateNotes,
                createdBy: bk.createdBy, vacatedBy: bk.vacatedBy,
                createdAt: bk.createdAt, updatedAt: bk.updatedAt, deletedAt: bk.deletedAt
            ))
        }
        for mr in snapshot.meterReadings {
            context.insert(RBMeterReading(
                id: mr.id, buildingId: mr.buildingId, roomId: mr.roomId, monthKey: mr.monthKey,
                prevReading: mr.prevReading, currReading: mr.currReading, unitsUsed: mr.unitsUsed,
                savedBy: mr.savedBy, createdAt: mr.createdAt, updatedAt: mr.updatedAt, deletedAt: mr.deletedAt
            ))
        }
        for bl in snapshot.bills {
            context.insert(RBMonthlyBill(
                id: bl.id, buildingId: bl.buildingId, roomId: bl.roomId, bookingId: bl.bookingId,
                tenantId: bl.tenantId, month: bl.month, year: bl.year, rentAmount: bl.rentAmount,
                prevMeter: bl.prevMeter, currMeter: bl.currMeter, unitsConsumed: bl.unitsConsumed,
                ratePerUnit: bl.ratePerUnit, elecCharge: bl.elecCharge, maintenanceCharge: bl.maintenanceCharge,
                totalPayable: bl.totalPayable, amountPaid: bl.amountPaid, balanceDue: bl.balanceDue,
                status: bl.status, createdBy: bl.createdBy, updatedBy: bl.updatedBy,
                createdAt: bl.createdAt, updatedAt: bl.updatedAt, deletedAt: bl.deletedAt
            ))
        }
        for p in snapshot.payments {
            context.insert(RBPayment(
                id: p.id, receiptNo: p.receiptNo, billId: p.billId, buildingId: p.buildingId,
                roomId: p.roomId, tenantId: p.tenantId, amountReceived: p.amountReceived,
                paymentDate: p.paymentDate, paymentMethod: p.paymentMethod, notes: p.notes,
                recordedBy: p.recordedBy, balanceAfterPayment: p.balanceAfterPayment,
                totalPaidAfterPayment: p.totalPaidAfterPayment,
                createdAt: p.createdAt, updatedAt: p.updatedAt, deletedAt: p.deletedAt
            ))
        }
        let st = ensureSettings(context: context)
        st.usersJson = RBSettingsDTO.encodeUsers(snapshot.settings.users)
        st.activeUserSlotId = snapshot.settings.activeUserSlotId
        st.landlordName = snapshot.settings.landlordName
        st.landlordPhone = snapshot.settings.landlordPhone
        st.upiId = snapshot.settings.upiId
        st.receiptPrefix = snapshot.settings.receiptPrefix
        st.nextReceiptSeq = snapshot.settings.nextReceiptSeq
        st.defaultElecRate = snapshot.settings.defaultElecRate
        st.updatedAt = snapshot.settings.updatedAt

        try? context.save()
    }

    static func loadSampleData(into context: ModelContext) {
        let now = RBFormat.nowMs()
        let cal = Calendar.current
        let monthZero = cal.component(.month, from: Date()) - 1
        let year = cal.component(.year, from: Date())
        let mKey = RBFormat.monthKey()
        let today = RBFormat.isoDate()

        let b1 = RBFormat.genId("bld")
        let b2 = RBFormat.genId("bld")
        let r1 = RBFormat.genId("rm")
        let r2 = RBFormat.genId("rm")
        let r3 = RBFormat.genId("rm")
        let r4 = RBFormat.genId("rm")
        let t1 = RBFormat.genId("ten")
        let t2 = RBFormat.genId("ten")
        let bk1 = RBFormat.genId("bk")
        let bil1 = RBFormat.genId("bil")
        let pay1 = RBFormat.genId("pay")

        let snapshot = RentBookSnapshot(
            buildings: [
                RBBuildingDTO(id: b1, name: "Sunrise Residency", address: "MG Road, Sector 4", defaultElecRate: 9, defaultMaintenance: 200, createdBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil),
                RBBuildingDTO(id: b2, name: "Green View Annex", address: "Station Road", defaultElecRate: 8, defaultMaintenance: 0, createdBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            rooms: [
                RBRoomDTO(id: r1, buildingId: b1, roomNumber: "101", rent: 5500, type: "Single", capacity: 1, status: "Occupied", lastMeterReading: 420, createdAt: now, updatedAt: now, deletedAt: nil),
                RBRoomDTO(id: r2, buildingId: b1, roomNumber: "102", rent: 7500, type: "Double", capacity: 2, status: "Available", lastMeterReading: 150, createdAt: now, updatedAt: now, deletedAt: nil),
                RBRoomDTO(id: r3, buildingId: b1, roomNumber: "103", rent: 6000, type: "Single", capacity: 1, status: "Available", lastMeterReading: 0, createdAt: now, updatedAt: now, deletedAt: nil),
                RBRoomDTO(id: r4, buildingId: b2, roomNumber: "G1", rent: 9000, type: "Shop", capacity: 1, status: "Available", lastMeterReading: 0, createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            tenants: [
                RBTenantDTO(id: t1, buildingId: b1, fullName: "Rahul Sharma", contactNumber: "9876543210", aadhaarNumber: "4521 8890 1234", photoBase64: "", aadhaarImgBase64: "", createdBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil),
                RBTenantDTO(id: t2, buildingId: "", fullName: "Vikram Patel", contactNumber: "9825011223", aadhaarNumber: "7890 1122 3344", photoBase64: "", aadhaarImgBase64: "", createdBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            bookings: [
                RBBookingDTO(id: bk1, buildingId: b1, roomId: r1, tenantId: t1, startDate: today, advanceDeposit: 5500, refName: "Suresh Sharma", refContact: "9876500001", notes: "1st floor front room", status: "Active", moveOutDate: "", vacateNotes: "", createdBy: "Owner (User 1)", vacatedBy: "", createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            meterReadings: [
                RBMeterReadingDTO(id: RBFormat.genId("mr"), buildingId: b1, roomId: r1, monthKey: mKey, prevReading: 380, currReading: 420, unitsUsed: 40, savedBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            bills: [
                RBMonthlyBillDTO(id: bil1, buildingId: b1, roomId: r1, bookingId: bk1, tenantId: t1, month: monthZero, year: year, rentAmount: 5500, prevMeter: 380, currMeter: 420, unitsConsumed: 40, ratePerUnit: 9, elecCharge: 360, maintenanceCharge: 200, totalPayable: 6060, amountPaid: 3000, balanceDue: 3060, status: "Partial", createdBy: "Owner (User 1)", updatedBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            payments: [
                RBPaymentDTO(id: pay1, receiptNo: "RB-1001", billId: bil1, buildingId: b1, roomId: r1, tenantId: t1, amountReceived: 3000, paymentDate: today, paymentMethod: "UPI", notes: "Part payment via GPay", recordedBy: "Owner (User 1)", balanceAfterPayment: 3060, totalPaidAfterPayment: 3000, createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            settings: {
                var s = RBSettingsDTO.default()
                s.nextReceiptSeq = 1002
                s.updatedAt = now
                return s
            }()
        )
        applySnapshot(snapshot, to: context, clearFirst: true)
    }

    static func clearAllData(context: ModelContext) {
        applySnapshot(.empty, to: context, clearFirst: true)
    }

    static func decodeBase64Image(_ str: String) -> Data? {
        guard !str.isEmpty else { return nil }
        let clean: String
        if let idx = str.range(of: "base64,")?.upperBound {
            clean = String(str[idx...])
        } else {
            clean = str
        }
        return Data(base64Encoded: clean, options: .ignoreUnknownCharacters)
    }

    static func compressJPEG(_ image: UIImage, maxDimension: CGFloat = 560, quality: CGFloat = 0.55) -> Data? {
        let size = image.size
        let maxSide = max(size.width, size.height)
        let scale = maxSide > maxDimension ? maxDimension / maxSide : 1.0
        let targetSize = CGSize(width: size.width * scale, height: size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        var data = resized.jpegData(compressionQuality: quality)
        if let d = data, d.count > 55_000 {
            data = resized.jpegData(compressionQuality: 0.35)
        }
        return data
    }
}
