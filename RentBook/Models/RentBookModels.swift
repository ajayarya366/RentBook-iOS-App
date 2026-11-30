import Foundation
import SwiftData
import SwiftUI
import UIKit

// MARK: - Lovable Emerald & Warm Cream Design Tokens

enum RentBookTheme {
    static let primaryEmerald = Color(red: 0.0, green: 91.0 / 255.0, blue: 87.0 / 255.0)       // #005B57
    static let heroStart = Color(red: 0.0, green: 72.0 / 255.0, blue: 72.0 / 255.0)             // #004848
    static let heroEnd = Color(red: 0.0, green: 104.0 / 255.0, blue: 90.0 / 255.0)              // #00685A
    static let secondaryMint = Color(red: 222.0 / 255.0, green: 240.0 / 255.0, blue: 236.0 / 255.0) // #DEF0EC
    static let secondaryInk = Color(red: 0.0, green: 55.0 / 255.0, blue: 52.0 / 255.0)          // #003734
    static let canvasBg = Color(red: 249.0 / 255.0, green: 246.0 / 255.0, blue: 241.0 / 255.0)  // #F9F6F1
    static let cardBg = Color.white
    static let mutedBg = Color(red: 241.0 / 255.0, green: 238.0 / 255.0, blue: 231.0 / 255.0)   // #F1EEE7
    static let mutedInk = Color(red: 86.0 / 255.0, green: 103.0 / 255.0, blue: 104.0 / 255.0)   // #566768
    static let borderWarm = Color(red: 227.0 / 255.0, green: 221.0 / 255.0, blue: 211.0 / 255.0)// #E3DDD3
    static let accentAmber = Color(red: 247.0 / 255.0, green: 172.0 / 255.0, blue: 77.0 / 255.0)// #F7AC4D
    static let successGreen = Color(red: 44.0 / 255.0, green: 150.0 / 255.0, blue: 93.0 / 255.0) // #2C965D
    static let destructiveRed = Color(red: 215.0 / 255.0, green: 52.0 / 255.0, blue: 49.0 / 255.0)// #D73431
    static let ink = Color(red: 7.0 / 255.0, green: 31.0 / 255.0, blue: 32.0 / 255.0)           // #071F20

    static let paidGreenBg = Color(red: 44.0 / 255.0, green: 150.0 / 255.0, blue: 93.0 / 255.0).opacity(0.15)
    static let paidGreenText = Color(red: 44.0 / 255.0, green: 150.0 / 255.0, blue: 93.0 / 255.0)
    static let unpaidRedBg = Color(red: 215.0 / 255.0, green: 52.0 / 255.0, blue: 49.0 / 255.0).opacity(0.10)
    static let unpaidRedText = Color(red: 215.0 / 255.0, green: 52.0 / 255.0, blue: 49.0 / 255.0)
    static let partialAmberBg = Color(red: 238.0 / 255.0, green: 151.0 / 255.0, blue: 51.0 / 255.0).opacity(0.20)
    static let partialAmberText = Color(red: 48.0 / 255.0, green: 29.0 / 255.0, blue: 13.0 / 255.0)
}

enum RentBookConstants {
    static let roomTypes = ["Single", "Double", "Triple", "1 BHK", "2 BHK", "Shop"]
    static let paymentModes = ["Cash", "UPI", "Bank transfer", "Cheque"]
    static let monthNames = Calendar.current.monthSymbols

    /// Max people per room: Single = 3, any other type = 4 (matches Lovable room_capacity).
    static func roomCapacity(for roomType: String) -> Int {
        roomType == "Single" ? 3 : 4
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
        nf.minimumFractionDigits = 2
        return nf
    }()

    private static let compactInrFormatter: NumberFormatter = {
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
        return inrFormatter.string(from: NSNumber(value: clean)) ?? "₹0.00"
    }

    static func inrCompact(_ amount: Double) -> String {
        let clean = amount.isFinite ? amount : 0
        return compactInrFormatter.string(from: NSNumber(value: clean)) ?? "₹\(Int(clean))"
    }

    static func dateDisplay(_ iso: String) -> String {
        guard !iso.isEmpty else { return "—" }
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        if let d = df.date(from: String(iso.prefix(10))) {
            let out = DateFormatter()
            out.dateFormat = "dd MMM yyyy"
            out.locale = Locale(identifier: "en_IN")
            return out.string(from: d)
        }
        return iso
    }

    static func sheetDate(_ iso: String) -> String {
        let parts = iso.prefix(10).split(separator: "-")
        guard parts.count == 3 else { return iso }
        return "\(parts[2])/\(parts[1])/\(parts[0])"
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

    static func monthTitle(monthKey: String) -> String {
        let parts = monthKey.prefix(7).split(separator: "-")
        guard parts.count == 2, let y = Int(parts[0]), let m = Int(parts[1]) else { return monthKey }
        return monthTitle(monthZeroBased: m - 1, year: y)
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
        if parts.count == 1 { return String(parts[0].prefix(2)).uppercased() }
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

// MARK: - Domain Calculations (Exact Parity with Lovable src/lib/*)

enum RBBilling {
    static func round2(_ n: Double) -> Double {
        (n * 100.0).rounded() / 100.0
    }

    static func calcBill(
        rent: Double,
        prevReading: Double,
        currReading: Double,
        unitRate: Double,
        maintenance: Double,
        fixedElectricity: Double? = nil,
        discount: Double = 0,
        meterCharge: Double = 0
    ) -> (units: Double, electricity: Double, total: Double) {
        let isFixed = fixedElectricity != nil
        let units = isFixed ? 0 : max(0, currReading - prevReading)
        let electricity = round2(isFixed ? max(0, fixedElectricity ?? 0) : units * unitRate)
        let meter = isFixed ? 0 : max(0, meterCharge)
        let total = round2(rent + electricity + max(0, maintenance) + meter - max(0, discount))
        return (units, electricity, total)
    }

    static func isPrimaryBilling(_ booking: RBBooking) -> Bool {
        booking.tenantRole == "primary" && booking.status == "Active"
    }

    static func outstanding(total: Double, paid: Double) -> Double {
        max(0, round2(total - paid))
    }

    static func paymentStatus(total: Double, paid: Double) -> String {
        if paid <= 0 { return "Unpaid" }
        return paid >= total ? "Paid" : "Partial"
    }

    static func firstMonthRent(monthlyRent: Double, joiningDate: String) -> (days: Int, dailyRent: Double, rent: Double)? {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        guard joiningDate.count == 10, let date = df.date(from: joiningDate) else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let range = cal.range(of: .day, in: .month, for: date) else { return nil }
        let joinDay = cal.component(.day, from: date)
        let lastDay = range.upperBound - 1
        let days = max(1, lastDay - joinDay + 1)
        let daily = monthlyRent / 30.0
        return (days, daily, round2(daily * Double(days)))
    }

    static func bookingRent(monthlyRent: Double, booking: RBBooking, billMonthKey: String) -> Double {
        guard booking.prorateFirstMonth,
              String(booking.startDate.prefix(7)) == String(billMonthKey.prefix(7)) else {
            return monthlyRent
        }
        return firstMonthRent(monthlyRent: monthlyRent, joiningDate: booking.startDate)?.rent ?? monthlyRent
    }

    static func bookingElectricity(monthlyAmount: Double, booking: RBBooking, billMonthKey: String) -> Double {
        bookingRent(monthlyRent: monthlyAmount, booking: booking, billMonthKey: billMonthKey)
    }

    static func billMonthKey(_ bill: RBMonthlyBill) -> String {
        String(format: "%04d-%02d", bill.year, bill.month + 1)
    }

    static func billBalance(bill: RBMonthlyBill, allBills: [RBMonthlyBill]) -> (
        priorBills: [RBMonthlyBill],
        previousDue: Double,
        currentDue: Double,
        totalPayable: Double,
        balanceDue: Double
    ) {
        let targetKey = billMonthKey(bill)
        let priorBills = allBills.filter { other in
            other.deletedAt == nil &&
            other.id != bill.id &&
            other.bookingId == bill.bookingId &&
            billMonthKey(other) < targetKey &&
            outstanding(total: other.totalPayable, paid: other.amountPaid) > 0
        }.sorted { billMonthKey($0) > billMonthKey($1) }
        let previousDue = round2(priorBills.reduce(0) { $0 + outstanding(total: $1.totalPayable, paid: $1.amountPaid) })
        let currentDue = outstanding(total: bill.totalPayable, paid: bill.amountPaid)
        return (
            priorBills,
            previousDue,
            currentDue,
            round2(bill.totalPayable + previousDue),
            round2(currentDue + previousDue)
        )
    }

    static func isRoomEmpty(roomId: String, bookings: [RBBooking]) -> Bool {
        bookings.filter { $0.deletedAt == nil && $0.roomId == roomId && $0.status == "Active" }.isEmpty
    }

    static func canBookRoom(_ room: RBRoom, bookings: [RBBooking]) -> Bool {
        let count = bookings.filter { $0.deletedAt == nil && $0.roomId == room.id && $0.status == "Active" }.count
        return count < RentBookConstants.roomCapacity(for: room.type)
    }

    static func roomBookings(_ bookings: [RBBooking]) -> [RBBooking] {
        bookings.filter { $0.tenantRole != "roommate" }
    }

    static func roomTenants(_ bookings: [RBBooking], roomId: String) -> [RBBooking] {
        bookings
            .filter { $0.deletedAt == nil && $0.roomId == roomId && $0.status == "Active" }
            .sorted { a, b in
                if a.tenantRole == "primary" && b.tenantRole != "primary" { return true }
                if b.tenantRole == "primary" && a.tenantRole != "primary" { return false }
                return a.createdAt < b.createdAt
            }
    }

    static func tenantNumberStart(_ residents: [RBBooking]) -> Int {
        !residents.isEmpty && residents.allSatisfy { $0.tenantRole == "roommate" } ? 2 : 1
    }

    static func roomHistory(_ bookings: [RBBooking], roomId: String) -> [(booking: RBBooking, residents: [RBBooking])] {
        let stays = bookings
            .filter { $0.deletedAt == nil && $0.roomId == roomId }
            .sorted { $0.createdAt < $1.createdAt }
        let responsible = roomBookings(stays)
        return responsible.enumerated().map { index, booking in
            let next = index + 1 < responsible.count ? responsible[index + 1] : nil
            let end = !booking.moveOutDate.isEmpty ? booking.moveOutDate : (next?.startDate ?? "9999-12-31")
            let residents = stays.filter { stay in
                stay.tenantRole == "roommate" &&
                stay.startDate <= end &&
                (!stay.moveOutDate.isEmpty ? stay.moveOutDate : "9999-12-31") >= booking.startDate &&
                (next == nil || stay.createdAt < next!.createdAt)
            }
            return (booking, residents)
        }
    }

    struct LedgerMonthEntry: Identifiable {
        var id: String { month }
        let month: String
        var rent: Double
        var light: Double
        var maintenance: Double
        var meterCharge: Double
        var total: Double
        var paid: Double
        var due: Double
        var runningDue: Double
        var bills: [RBMonthlyBill]
        var payments: [RBPayment]
    }

    static func roomLedger(roomId: String, bills: [RBMonthlyBill], payments: [RBPayment], bookingId: String = "") -> [LedgerMonthEntry] {
        var map: [String: LedgerMonthEntry] = [:]
        for bill in bills where bill.deletedAt == nil && bill.roomId == roomId {
            if !bookingId.isEmpty && bill.bookingId != bookingId { continue }
            let mk = billMonthKey(bill)
            var entry = map[mk] ?? LedgerMonthEntry(
                month: mk, rent: 0, light: 0, maintenance: 0, meterCharge: 0,
                total: 0, paid: 0, due: 0, runningDue: 0, bills: [], payments: []
            )
            entry.rent = round2(entry.rent + bill.rentAmount)
            entry.light = round2(entry.light + bill.elecCharge)
            entry.maintenance = round2(entry.maintenance + bill.maintenanceCharge)
            entry.meterCharge = round2(entry.meterCharge + bill.meterCharge)
            entry.total = round2(entry.total + bill.totalPayable)
            entry.paid = round2(entry.paid + bill.amountPaid)
            entry.due = round2(entry.due + outstanding(total: bill.totalPayable, paid: bill.amountPaid))
            entry.bills.append(bill)
            map[mk] = entry
        }
        var running = 0.0
        return map.values.sorted { $0.month < $1.month }.map { entry in
            var copy = entry
            let ids = Set(entry.bills.map { $0.id })
            copy.payments = payments
                .filter { $0.deletedAt == nil && ids.contains($0.billId) }
                .sorted { ($0.paymentDate, $0.createdAt) < ($1.paymentDate, $1.createdAt) }
            running = round2(running + copy.due)
            copy.runningDue = running
            return copy
        }
    }

    struct MeterSheet: Identifiable {
        var id: String { date }
        let date: String
        let month: String
        let values: [String: Double]
    }

    static func meterReadingSheets(rooms: [RBRoom], readings: [RBMeterReading], buildingId: String) -> [MeterSheet] {
        let roomIds = Set(rooms.filter { $0.deletedAt == nil && $0.buildingId == buildingId }.map { $0.id })
        var byDate: [String: [String: Double]] = [:]
        for r in readings where r.deletedAt == nil && roomIds.contains(r.roomId) {
            let dateStr: String
            if !r.readingDate.isEmpty {
                dateStr = r.readingDate
            } else {
                dateStr = RBFormat.isoDate(Date(timeIntervalSince1970: Double(r.createdAt) / 1000.0))
            }
            var dict = byDate[dateStr] ?? [:]
            dict[r.roomId] = r.currReading
            byDate[dateStr] = dict
        }
        return byDate.keys.sorted(by: >).map { date in
            MeterSheet(date: date, month: String(date.prefix(7)), values: byDate[date] ?? [:])
        }
    }

    static func billMessage(
        tenant: String,
        building: String,
        room: String,
        monthKey: String,
        rent: Double,
        electricityWithMeterFee: Double,
        maintenance: Double,
        previousDue: Double,
        savedTotal: Double
    ) -> String {
        var lines = [
            "Hello \(tenant),",
            "Your bill for \(RBFormat.monthTitle(monthKey: monthKey)) — \(building), Room \(room):",
            "Rent: \(RBFormat.inrCompact(rent))",
            "Electricity: \(RBFormat.inrCompact(electricityWithMeterFee))",
            "Maintenance: \(RBFormat.inrCompact(maintenance))"
        ]
        if previousDue > 0 {
            lines.append("Previous unpaid dues: \(RBFormat.inrCompact(previousDue))")
        }
        lines.append("Total payable: \(RBFormat.inrCompact(round2(savedTotal + previousDue)))")
        return lines.joined(separator: "\n")
    }

    static func whatsappURL(phone: String, text: String) -> URL? {
        let digits = phone.filter(\.isNumber)
        let wa = digits.count == 10 ? "91" + digits : digits
        guard !wa.isEmpty,
              let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        return URL(string: "https://wa.me/\(wa)?text=\(encoded)")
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
    var advanceDeposit: Double = 0
    var electricityRate: Double = 8
    var meterCharge: Double = 0
    var type: String
    var capacity: Int
    var status: String
    var lastMeterReading: Double
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?

    init(
        id: String = RBFormat.genId("rm"),
        buildingId: String,
        roomNumber: String,
        rent: Double,
        advanceDeposit: Double = 0,
        electricityRate: Double = 8,
        meterCharge: Double = 0,
        type: String = "Single",
        capacity: Int = 3,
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
        self.advanceDeposit = advanceDeposit
        self.electricityRate = electricityRate
        self.meterCharge = meterCharge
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
    var job: String = ""
    var aadhaarNumber: String
    @Attribute(.externalStorage) var photoData: Data?
    @Attribute(.externalStorage) var aadhaarImgData: Data?
    @Attribute(.externalStorage) var aadhaarBackData: Data?
    var createdBy: String
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?

    init(
        id: String = RBFormat.genId("ten"),
        buildingId: String = "",
        fullName: String,
        contactNumber: String = "",
        job: String = "",
        aadhaarNumber: String = "",
        photoData: Data? = nil,
        aadhaarImgData: Data? = nil,
        aadhaarBackData: Data? = nil,
        createdBy: String = "Owner (User 1)",
        createdAt: Int64 = RBFormat.nowMs(),
        updatedAt: Int64 = RBFormat.nowMs(),
        deletedAt: Int64? = nil
    ) {
        self.id = id
        self.buildingId = buildingId
        self.fullName = fullName
        self.contactNumber = contactNumber
        self.job = job
        self.aadhaarNumber = aadhaarNumber
        self.photoData = photoData
        self.aadhaarImgData = aadhaarImgData
        self.aadhaarBackData = aadhaarBackData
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
    var tenantRole: String = "primary"
    var electricityMode: String = "meter"
    var fixedElectricityAmount: Double = 0
    var prorateFirstMonth: Bool = true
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

    init(
        id: String = RBFormat.genId("bk"),
        buildingId: String,
        roomId: String,
        tenantId: String,
        startDate: String = RBFormat.isoDate(),
        advanceDeposit: Double = 0,
        tenantRole: String = "primary",
        electricityMode: String = "meter",
        fixedElectricityAmount: Double = 0,
        prorateFirstMonth: Bool = true,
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
        self.tenantRole = tenantRole
        self.electricityMode = electricityMode
        self.fixedElectricityAmount = fixedElectricityAmount
        self.prorateFirstMonth = prorateFirstMonth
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
    var readingDate: String = ""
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
        readingDate: String = RBFormat.isoDate(),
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
        self.readingDate = readingDate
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
    var month: Int
    var year: Int
    var rentAmount: Double
    var prevMeter: Double
    var currMeter: Double
    var unitsConsumed: Double
    var ratePerUnit: Double
    var elecCharge: Double
    var fixedElectricityAmount: Double?
    var maintenanceCharge: Double
    var meterCharge: Double = 0
    var discount: Double = 0
    var totalPayable: Double
    var amountPaid: Double
    var balanceDue: Double
    var status: String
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
        fixedElectricityAmount: Double? = nil,
        maintenanceCharge: Double,
        meterCharge: Double = 0,
        discount: Double = 0,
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
        self.fixedElectricityAmount = fixedElectricityAmount
        self.maintenanceCharge = maintenanceCharge
        self.meterCharge = meterCharge
        self.discount = discount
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
        paymentMethod: String = "Cash",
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
        receiptPrefix: String = "",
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

// MARK: - Codable Sync Snapshot DTOs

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
    var advanceDeposit: Double?
    var electricityRate: Double?
    var meterCharge: Double?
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
    var job: String?
    var aadhaarNumber: String
    var photoBase64: String
    var aadhaarImgBase64: String
    var aadhaarBackBase64: String?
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
    var tenantRole: String?
    var electricityMode: String?
    var fixedElectricityAmount: Double?
    var prorateFirstMonth: Bool?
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
    var readingDate: String?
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
    var fixedElectricityAmount: Double?
    var maintenanceCharge: Double
    var meterCharge: Double?
    var discount: Double?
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
        RBUserSlot(id: "u1", name: "Owner (User 1)", role: "Admin", colorHex: "#005B57"),
        RBUserSlot(id: "u2", name: "Partner (User 2)", role: "Co-Owner", colorHex: "#2C965D"),
        RBUserSlot(id: "u3", name: "Manager (User 3)", role: "Caretaker", colorHex: "#B4690E")
    ]

    static func `default`() -> RBSettingsDTO {
        RBSettingsDTO(
            users: defaultUsers,
            activeUserSlotId: "u1",
            landlordName: "RentBook Property",
            landlordPhone: "",
            upiId: "",
            receiptPrefix: "",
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
        buildings: [], rooms: [], tenants: [], bookings: [],
        meterReadings: [], bills: [], payments: [], settings: .default()
    )

    var isEmpty: Bool {
        buildings.isEmpty && rooms.isEmpty && tenants.isEmpty && bookings.isEmpty && bills.isEmpty && payments.isEmpty
    }
}

// MARK: - SwiftData Store Mutations, Bill Generation & Sync Helper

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

    static func nextNumericReceiptNo(context: ModelContext) -> String {
        let st = ensureSettings(context: context)
        let pays = (try? context.fetch(FetchDescriptor<RBPayment>())) ?? []
        var maxSeq = st.nextReceiptSeq - 1
        for p in pays where p.deletedAt == nil {
            let digits = Int(p.receiptNo.filter(\.isNumber)) ?? 0
            if digits > maxSeq { maxSeq = digits }
        }
        let next = maxSeq + 1
        st.nextReceiptSeq = next + 1
        st.updatedAt = RBFormat.nowMs()
        return "\(next)"
    }

    /// Generate current-month fixed-electricity bills automatically for active primary stays.
    static func generateDueBills(context: ModelContext, actor: String) {
        let cal = Calendar.current
        let nowDate = Date()
        let year = cal.component(.year, from: nowDate)
        let monthZero = cal.component(.month, from: nowDate) - 1
        let monthKey = RBFormat.monthKey(nowDate)
        let now = RBFormat.nowMs()

        let bookings = ((try? context.fetch(FetchDescriptor<RBBooking>())) ?? [])
            .filter { $0.deletedAt == nil && $0.status == "Active" && $0.tenantRole == "primary" && $0.electricityMode == "fixed" }
        let rooms = (try? context.fetch(FetchDescriptor<RBRoom>())) ?? []
        let buildings = (try? context.fetch(FetchDescriptor<RBBuilding>())) ?? []
        let bills = (try? context.fetch(FetchDescriptor<RBMonthlyBill>())) ?? []

        var changed = false
        for bk in bookings {
            if !bk.startDate.isEmpty && String(bk.startDate.prefix(7)) > monthKey { continue }
            let exists = bills.contains {
                $0.deletedAt == nil && $0.bookingId == bk.id && $0.year == year && $0.month == monthZero
            }
            if exists { continue }
            guard let room = rooms.first(where: { $0.id == bk.roomId && $0.deletedAt == nil }) else { continue }
            let bld = buildings.first(where: { $0.id == bk.buildingId && $0.deletedAt == nil })
            let rent = RBBilling.bookingRent(monthlyRent: room.rent, booking: bk, billMonthKey: monthKey)
            let fixedAmt = RBBilling.bookingElectricity(monthlyAmount: bk.fixedElectricityAmount, booking: bk, billMonthKey: monthKey)
            let maint = bld?.defaultMaintenance ?? 0
            let calc = RBBilling.calcBill(
                rent: rent, prevReading: 0, currReading: 1, unitRate: fixedAmt,
                maintenance: maint, fixedElectricity: fixedAmt, discount: 0, meterCharge: 0
            )
            context.insert(RBMonthlyBill(
                buildingId: bk.buildingId,
                roomId: bk.roomId,
                bookingId: bk.id,
                tenantId: bk.tenantId,
                month: monthZero,
                year: year,
                rentAmount: rent,
                prevMeter: 0,
                currMeter: 1,
                unitsConsumed: 0,
                ratePerUnit: fixedAmt,
                elecCharge: calc.electricity,
                fixedElectricityAmount: fixedAmt,
                maintenanceCharge: maint,
                meterCharge: 0,
                discount: 0,
                totalPayable: calc.total,
                amountPaid: 0,
                balanceDue: calc.total,
                status: "Unpaid",
                createdBy: actor,
                updatedBy: actor,
                createdAt: now,
                updatedAt: now
            ))
            changed = true
        }
        if changed { try? context.save() }
    }

    /// Sync edited room rent/unitRate/meterCharge onto unpaid and partial active bills; preserve paid bills.
    static func syncRoomChargesToOpenBills(context: ModelContext, room: RBRoom, actor: String) {
        let now = RBFormat.nowMs()
        let activeBookings = ((try? context.fetch(FetchDescriptor<RBBooking>())) ?? [])
            .filter { $0.deletedAt == nil && $0.roomId == room.id && $0.status == "Active" }
        let bkById = Dictionary(uniqueKeysWithValues: activeBookings.map { ($0.id, $0) })
        let bills = (try? context.fetch(FetchDescriptor<RBMonthlyBill>())) ?? []

        for bill in bills where bill.deletedAt == nil && bill.roomId == room.id {
            guard let bk = bkById[bill.bookingId] else { continue }
            if bill.amountPaid >= bill.totalPayable && bill.totalPayable > 0 { continue }

            let mk = RBBilling.billMonthKey(bill)
            let newRent = RBBilling.bookingRent(monthlyRent: room.rent, booking: bk, billMonthKey: mk)
            let fixed = bill.fixedElectricityAmount
            let newRate = fixed ?? room.electricityRate
            let newMeterFee = fixed == nil ? room.meterCharge : 0
            let calc = RBBilling.calcBill(
                rent: newRent,
                prevReading: bill.prevMeter,
                currReading: bill.currMeter,
                unitRate: newRate,
                maintenance: bill.maintenanceCharge,
                fixedElectricity: fixed,
                discount: bill.discount,
                meterCharge: newMeterFee
            )
            bill.rentAmount = newRent
            bill.ratePerUnit = newRate
            bill.meterCharge = newMeterFee
            bill.unitsConsumed = calc.units
            bill.elecCharge = calc.electricity
            bill.totalPayable = calc.total
            bill.balanceDue = RBBilling.outstanding(total: calc.total, paid: bill.amountPaid)
            bill.status = RBBilling.paymentStatus(total: calc.total, paid: bill.amountPaid)
            bill.updatedBy = actor
            bill.updatedAt = now
        }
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
                advanceDeposit: $0.advanceDeposit, electricityRate: $0.electricityRate, meterCharge: $0.meterCharge,
                type: $0.type, capacity: $0.capacity, status: $0.status, lastMeterReading: $0.lastMeterReading,
                createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let tenants = ((try? context.fetch(FetchDescriptor<RBTenant>())) ?? []).map {
            RBTenantDTO(
                id: $0.id, buildingId: $0.buildingId, fullName: $0.fullName,
                contactNumber: $0.contactNumber, job: $0.job, aadhaarNumber: $0.aadhaarNumber,
                photoBase64: $0.photoData.map { "data:image/jpeg;base64,\($0.base64EncodedString())" } ?? "",
                aadhaarImgBase64: $0.aadhaarImgData.map { "data:image/jpeg;base64,\($0.base64EncodedString())" } ?? "",
                aadhaarBackBase64: $0.aadhaarBackData.map { "data:image/jpeg;base64,\($0.base64EncodedString())" } ?? "",
                createdBy: $0.createdBy, createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let bookings = ((try? context.fetch(FetchDescriptor<RBBooking>())) ?? []).map {
            RBBookingDTO(
                id: $0.id, buildingId: $0.buildingId, roomId: $0.roomId, tenantId: $0.tenantId,
                startDate: $0.startDate, advanceDeposit: $0.advanceDeposit,
                tenantRole: $0.tenantRole, electricityMode: $0.electricityMode,
                fixedElectricityAmount: $0.fixedElectricityAmount, prorateFirstMonth: $0.prorateFirstMonth,
                refName: $0.refName, refContact: $0.refContact, notes: $0.notes, status: $0.status,
                moveOutDate: $0.moveOutDate, vacateNotes: $0.vacateNotes,
                createdBy: $0.createdBy, vacatedBy: $0.vacatedBy,
                createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let readings = ((try? context.fetch(FetchDescriptor<RBMeterReading>())) ?? []).map {
            RBMeterReadingDTO(
                id: $0.id, buildingId: $0.buildingId, roomId: $0.roomId, monthKey: $0.monthKey,
                readingDate: $0.readingDate, prevReading: $0.prevReading, currReading: $0.currReading,
                unitsUsed: $0.unitsUsed, savedBy: $0.savedBy,
                createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
            )
        }
        let bills = ((try? context.fetch(FetchDescriptor<RBMonthlyBill>())) ?? []).map {
            RBMonthlyBillDTO(
                id: $0.id, buildingId: $0.buildingId, roomId: $0.roomId, bookingId: $0.bookingId,
                tenantId: $0.tenantId, month: $0.month, year: $0.year, rentAmount: $0.rentAmount,
                prevMeter: $0.prevMeter, currMeter: $0.currMeter, unitsConsumed: $0.unitsConsumed,
                ratePerUnit: $0.ratePerUnit, elecCharge: $0.elecCharge,
                fixedElectricityAmount: $0.fixedElectricityAmount,
                maintenanceCharge: $0.maintenanceCharge, meterCharge: $0.meterCharge, discount: $0.discount,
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
                advanceDeposit: r.advanceDeposit ?? 0,
                electricityRate: r.electricityRate ?? 8,
                meterCharge: r.meterCharge ?? 0,
                type: r.type, capacity: max(1, r.capacity), status: r.status,
                lastMeterReading: r.lastMeterReading, createdAt: r.createdAt, updatedAt: r.updatedAt, deletedAt: r.deletedAt
            ))
        }
        for t in snapshot.tenants {
            context.insert(RBTenant(
                id: t.id, buildingId: t.buildingId, fullName: t.fullName,
                contactNumber: t.contactNumber, job: t.job ?? "", aadhaarNumber: t.aadhaarNumber,
                photoData: decodeBase64Image(t.photoBase64),
                aadhaarImgData: decodeBase64Image(t.aadhaarImgBase64),
                aadhaarBackData: decodeBase64Image(t.aadhaarBackBase64 ?? ""),
                createdBy: t.createdBy, createdAt: t.createdAt, updatedAt: t.updatedAt, deletedAt: t.deletedAt
            ))
        }
        for bk in snapshot.bookings {
            context.insert(RBBooking(
                id: bk.id, buildingId: bk.buildingId, roomId: bk.roomId, tenantId: bk.tenantId,
                startDate: bk.startDate, advanceDeposit: bk.advanceDeposit,
                tenantRole: bk.tenantRole ?? "primary",
                electricityMode: bk.electricityMode ?? "meter",
                fixedElectricityAmount: bk.fixedElectricityAmount ?? 0,
                prorateFirstMonth: bk.prorateFirstMonth ?? true,
                refName: bk.refName, refContact: bk.refContact, notes: bk.notes,
                status: bk.status == "Active" ? "Active" : "Ended",
                moveOutDate: bk.moveOutDate, vacateNotes: bk.vacateNotes,
                createdBy: bk.createdBy, vacatedBy: bk.vacatedBy,
                createdAt: bk.createdAt, updatedAt: bk.updatedAt, deletedAt: bk.deletedAt
            ))
        }
        for mr in snapshot.meterReadings {
            let fallbackDate = RBFormat.isoDate(Date(timeIntervalSince1970: Double(mr.createdAt) / 1000.0))
            context.insert(RBMeterReading(
                id: mr.id, buildingId: mr.buildingId, roomId: mr.roomId, monthKey: String(mr.monthKey.prefix(7)),
                readingDate: (mr.readingDate ?? "").isEmpty ? fallbackDate : mr.readingDate!,
                prevReading: mr.prevReading, currReading: mr.currReading, unitsUsed: mr.unitsUsed,
                savedBy: mr.savedBy, createdAt: mr.createdAt, updatedAt: mr.updatedAt, deletedAt: mr.deletedAt
            ))
        }
        for bl in snapshot.bills {
            context.insert(RBMonthlyBill(
                id: bl.id, buildingId: bl.buildingId, roomId: bl.roomId, bookingId: bl.bookingId,
                tenantId: bl.tenantId, month: bl.month, year: bl.year, rentAmount: bl.rentAmount,
                prevMeter: bl.prevMeter, currMeter: bl.currMeter, unitsConsumed: bl.unitsConsumed,
                ratePerUnit: bl.ratePerUnit, elecCharge: bl.elecCharge,
                fixedElectricityAmount: bl.fixedElectricityAmount,
                maintenanceCharge: bl.maintenanceCharge,
                meterCharge: bl.meterCharge ?? 0,
                discount: bl.discount ?? 0,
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
                RBBuildingDTO(id: b1, name: "Sunrise Residency", address: "MG Road, Sector 4", defaultElecRate: 8, defaultMaintenance: 0, createdBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil),
                RBBuildingDTO(id: b2, name: "Green View Annex", address: "Station Road", defaultElecRate: 8, defaultMaintenance: 0, createdBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            rooms: [
                RBRoomDTO(id: r1, buildingId: b1, roomNumber: "02", rent: 1800, advanceDeposit: 5000, electricityRate: 8, meterCharge: 300, type: "Single", capacity: 3, status: "Occupied", lastMeterReading: 100, createdAt: now, updatedAt: now, deletedAt: nil),
                RBRoomDTO(id: r2, buildingId: b1, roomNumber: "03", rent: 2200, advanceDeposit: 5000, electricityRate: 8, meterCharge: 200, type: "Double", capacity: 4, status: "Available", lastMeterReading: 0, createdAt: now, updatedAt: now, deletedAt: nil),
                RBRoomDTO(id: r3, buildingId: b1, roomNumber: "04", rent: 2500, advanceDeposit: 5000, electricityRate: 8, meterCharge: 200, type: "Single", capacity: 3, status: "Available", lastMeterReading: 0, createdAt: now, updatedAt: now, deletedAt: nil),
                RBRoomDTO(id: r4, buildingId: b2, roomNumber: "G1", rent: 6000, advanceDeposit: 10000, electricityRate: 10, meterCharge: 0, type: "Shop", capacity: 4, status: "Available", lastMeterReading: 0, createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            tenants: [
                RBTenantDTO(id: t1, buildingId: b1, fullName: "Rahul Sharma", contactNumber: "9876543210", job: "Shopkeeper", aadhaarNumber: "", photoBase64: "", aadhaarImgBase64: "", aadhaarBackBase64: "", createdBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil),
                RBTenantDTO(id: t2, buildingId: "", fullName: "Vikram Patel", contactNumber: "9825011223", job: "Technician", aadhaarNumber: "", photoBase64: "", aadhaarImgBase64: "", aadhaarBackBase64: "", createdBy: "Owner (User 1)", createdAt: now - 1000, updatedAt: now - 1000, deletedAt: nil)
            ],
            bookings: [
                RBBookingDTO(id: bk1, buildingId: b1, roomId: r1, tenantId: t1, startDate: "\(mKey)-01", advanceDeposit: 5000, tenantRole: "primary", electricityMode: "meter", fixedElectricityAmount: 0, prorateFirstMonth: true, refName: "", refContact: "", notes: "", status: "Active", moveOutDate: "", vacateNotes: "", createdBy: "Owner (User 1)", vacatedBy: "", createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            meterReadings: [
                RBMeterReadingDTO(id: RBFormat.genId("mr"), buildingId: b1, roomId: r1, monthKey: mKey, readingDate: today, prevReading: 0, currReading: 100, unitsUsed: 100, savedBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            bills: [
                RBMonthlyBillDTO(id: bil1, buildingId: b1, roomId: r1, bookingId: bk1, tenantId: t1, month: monthZero, year: year, rentAmount: 1800, prevMeter: 0, currMeter: 100, unitsConsumed: 100, ratePerUnit: 8, elecCharge: 800, fixedElectricityAmount: nil, maintenanceCharge: 0, meterCharge: 300, discount: 0, totalPayable: 2900, amountPaid: 2500, balanceDue: 400, status: "Partial", createdBy: "Owner (User 1)", updatedBy: "Owner (User 1)", createdAt: now, updatedAt: now, deletedAt: nil)
            ],
            payments: [
                RBPaymentDTO(id: pay1, receiptNo: "1001", billId: bil1, buildingId: b1, roomId: r1, tenantId: t1, amountReceived: 2500, paymentDate: today, paymentMethod: "Cash", notes: "", recordedBy: "Owner (User 1)", balanceAfterPayment: 400, totalPaidAfterPayment: 2500, createdAt: now, updatedAt: now, deletedAt: nil)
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
