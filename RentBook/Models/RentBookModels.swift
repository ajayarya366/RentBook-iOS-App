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
        let mapped: [(booking: RBBooking, residents: [RBBooking])] = responsible.enumerated().map { index, booking in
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
        return mapped.sorted { a, b in
            let aCur = a.booking.status == "Active" ? 0 : 1
            let bCur = b.booking.status == "Active" ? 0 : 1
            if aCur != bCur { return aCur < bCur }
            return a.booking.createdAt > b.booking.createdAt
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
        var lastDue: Double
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
                total: 0, paid: 0, due: 0, lastDue: 0, runningDue: 0, bills: [], payments: []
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
            copy.lastDue = running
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

    private static let lovableSeedJSON: String = ##"{"buildings":[{"id":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","name":"Yadav palace 1","address":"Tantithaiya","defaultElecRate":10.0,"defaultMaintenance":0.0,"createdBy":"Owner (User 1)","createdAt":1795544938657,"updatedAt":1795544938657,"deletedAt":null},{"id":"f4043d56-1fd0-413a-9730-efa22e79518e","name":"Yadav palace 2","address":"Tantithaiya","defaultElecRate":8.0,"defaultMaintenance":0.0,"createdBy":"Owner (User 1)","createdAt":1795547139278,"updatedAt":1795547139278,"deletedAt":null}],"rooms":[{"id":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"02","rent":1800.0,"advanceDeposit":5000.0,"electricityRate":8.0,"meterCharge":300.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":100.0,"createdAt":1795600644169,"updatedAt":1795600644169,"deletedAt":null},{"id":"d77506f0-b5ed-4327-9eec-f992741f0df4","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"03","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":50.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":46.0,"createdAt":1795600649164,"updatedAt":1795600649164,"deletedAt":null},{"id":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"04","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":35.0,"createdAt":1795600657244,"updatedAt":1795600657244,"deletedAt":null},{"id":"082843b5-10c2-4c58-9dbe-0be2e070779c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"05","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":36.0,"createdAt":1795600669753,"updatedAt":1795600669753,"deletedAt":null},{"id":"56794cb7-5082-4bef-9f1f-7b0174d2809f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"06","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":45.0,"createdAt":1795600677271,"updatedAt":1795600677271,"deletedAt":null},{"id":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"07","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":23.0,"createdAt":1795600694718,"updatedAt":1795600694718,"deletedAt":null},{"id":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"08","rent":1800.0,"advanceDeposit":0.0,"electricityRate":12.0,"meterCharge":30.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":56.0,"createdAt":1795600698881,"updatedAt":1795600698881,"deletedAt":null},{"id":"93affdb1-9f9a-4dee-a06f-0daa8824233b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"09","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":13.0,"createdAt":1795600703663,"updatedAt":1795600703663,"deletedAt":null},{"id":"d9a27818-841e-4ca1-b1ca-cb58f641ed7e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"10","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":37.0,"createdAt":1795600719942,"updatedAt":1795600719942,"deletedAt":null},{"id":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"11","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":22.0,"createdAt":1795600723474,"updatedAt":1795600723474,"deletedAt":null},{"id":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"117","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":16.0,"createdAt":1795600767941,"updatedAt":1795600767941,"deletedAt":null},{"id":"b1759037-94cb-4287-b0a7-3de5d99dacd3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"118","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":250.0,"createdAt":1795600775152,"updatedAt":1795600775152,"deletedAt":null},{"id":"3ec3c24a-148a-4f7b-897c-fe37e1e17b1c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"119","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":50.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":40.0,"createdAt":1795600778720,"updatedAt":1795600778720,"deletedAt":null},{"id":"c2ca0c9c-b210-429e-af58-9aa2f5fe2499","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"12","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":42.0,"createdAt":1795600727092,"updatedAt":1795600727092,"deletedAt":null},{"id":"f82eb37e-7557-413c-bc07-dc8332ac309f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"120","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":31.0,"createdAt":1795600782100,"updatedAt":1795600782100,"deletedAt":null},{"id":"d27d954c-28eb-449a-bd0f-26b568455b13","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"121","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":42.0,"createdAt":1795600785511,"updatedAt":1795600785511,"deletedAt":null},{"id":"902b0f2e-e572-4094-ab1d-e78c2b9a16f1","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"122","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":27.0,"createdAt":1795600789002,"updatedAt":1795600789002,"deletedAt":null},{"id":"a7582159-6d8b-4382-9807-23040e959fb9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"123","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":33.0,"createdAt":1795600793895,"updatedAt":1795600793895,"deletedAt":null},{"id":"89b06315-406c-431d-b7b3-9382585b5443","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"124","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":34.0,"createdAt":1795600804754,"updatedAt":1795600804754,"deletedAt":null},{"id":"f2c73979-40b3-48df-9cef-139172a34818","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"13","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":29.0,"createdAt":1795600730840,"updatedAt":1795600730840,"deletedAt":null},{"id":"1a16a00d-7a38-4d6e-b998-609e96abd02a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"14","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":41.0,"createdAt":1795600738354,"updatedAt":1795600738354,"deletedAt":null},{"id":"294aa91e-a2df-4130-8871-d68b3fc37e54","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"15","rent":1800.0,"advanceDeposit":2500.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":19.0,"createdAt":1795600742562,"updatedAt":1795600742562,"deletedAt":null},{"id":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"16","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":25.0,"createdAt":1795600746722,"updatedAt":1795600746722,"deletedAt":null},{"id":"d6381780-69e6-47b6-91d3-142bed6d8916","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"D1","rent":4000.0,"advanceDeposit":0.0,"electricityRate":12.0,"meterCharge":200.0,"type":"Shop","capacity":4,"status":"Occupied","lastMeterReading":60.0,"createdAt":1795605633435,"updatedAt":1795605633435,"deletedAt":null},{"id":"73273e02-1890-4543-845a-caf7e8d3d9d0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"D2","rent":4000.0,"advanceDeposit":5000.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Shop","capacity":4,"status":"Available","lastMeterReading":30.0,"createdAt":1795857337660,"updatedAt":1795857337660,"deletedAt":null},{"id":"418c6da9-cb4e-45a5-98d3-de7bbc321424","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomNumber":"A-1","rent":3500.0,"advanceDeposit":0.0,"electricityRate":8.0,"meterCharge":0.0,"type":"Double","capacity":4,"status":"Available","lastMeterReading":250.0,"createdAt":1795581260400,"updatedAt":1795581260400,"deletedAt":null},{"id":"b467fc42-f140-40be-9b48-0e0d4e129b24","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomNumber":"A-2","rent":3500.0,"advanceDeposit":0.0,"electricityRate":8.0,"meterCharge":0.0,"type":"Double","capacity":4,"status":"Available","lastMeterReading":420.0,"createdAt":1795581267017,"updatedAt":1795581267017,"deletedAt":null},{"id":"e9e6cbbf-4da6-4cce-afe1-41cc0df85474","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomNumber":"A-3","rent":3500.0,"advanceDeposit":0.0,"electricityRate":8.0,"meterCharge":0.0,"type":"Double","capacity":4,"status":"Available","lastMeterReading":3280.0,"createdAt":1795581272443,"updatedAt":1795581272443,"deletedAt":null}],"tenants":[{"id":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Ajeet","contactNumber":"9557025053","job":"Pani puri seller","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795600917926,"updatedAt":1795600917926,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"fcc0f6b1-f97b-49e3-8361-fbb1582f155f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Chahan","contactNumber":"9825369853","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795605689146,"updatedAt":1795605689146,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"b3665480-00b8-41f0-a7e4-7b90ed17302c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Pappu","contactNumber":"1234567890","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795610521160,"updatedAt":1795610521160,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"b9b840b5-e080-45f6-8aa0-f85bce809f4a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Avinash","contactNumber":"3691245780","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795795322219,"updatedAt":1795795322219,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"401c42d9-6cff-4237-abd3-40e70337d4d0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Aadhaar Flow Test","contactNumber":"9876543210","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795850866570,"updatedAt":1795850866570,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Aadhaar Flow Test","contactNumber":"9876543210","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795850889228,"updatedAt":1795850889228,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"25828895-3be6-4a05-af66-d7d747f161ea","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Nikhil","contactNumber":"2583691470","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795871152243,"updatedAt":1795871152243,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"175ef4f9-ac21-48e7-9c1f-92e6af6b3c09","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Yatrik","contactNumber":"3692581369","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795871184046,"updatedAt":1795871184046,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"79a928f0-12f7-442c-9279-83502f4df1f2","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Neeraj","contactNumber":"8979080535","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932458970,"updatedAt":1795932458970,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Jitendra kumar","contactNumber":"7028836643","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932500480,"updatedAt":1795932500480,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"c5a679bb-9474-49a4-b8ad-5573dc06f118","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Shyam babu","contactNumber":"9632589632","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932564996,"updatedAt":1795932564996,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Hemant kumar","contactNumber":"7880484011","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932610550,"updatedAt":1795932610550,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"7a555d3d-9241-4ed1-afeb-d85661dbbfa4","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Kuldeep","contactNumber":"9555964693","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932648252,"updatedAt":1795932648252,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"30ca675e-bfd2-4769-b41a-6ace8e12d438","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Pankaj paswan","contactNumber":"9316439384","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932684388,"updatedAt":1795932684388,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"5ff3556e-a756-40af-9754-1706cb658d43","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"kumar sangakara","contactNumber":"9098867472","job":"cricketer","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795942349810,"updatedAt":1795942349810,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"9fd63851-cb59-4e8f-b138-49caa44828d8","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"ZZ Temp Tenant","contactNumber":"9000000000","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795962057624,"updatedAt":1795962057624,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"1c7cc97b-4a04-4be5-ac19-5537c06f854f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"ZZ Temp Tenant","contactNumber":"9000000000","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795962072159,"updatedAt":1795962072159,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"0ddd397d-f387-4eea-b96a-3ebfe3e1b74d","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"ZZ NoBtn Tenant","contactNumber":"9000000001","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795962309278,"updatedAt":1795962309278,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"8fd03c59-5717-4228-a183-97012abdb0ea","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Anil kumar","contactNumber":"9328273285","job":"Murlidhar mills","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023224320,"updatedAt":1796023224320,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"370c7cb3-8f72-4754-9587-054120185f96","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Suneel","contactNumber":"9691414230","job":"KIPL","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023329499,"updatedAt":1796023329499,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"68753149-23fd-46c7-ad91-49e2e279f2d8","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Vijay","contactNumber":"6358220781","job":"KIPL","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023370255,"updatedAt":1796023370255,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"7a6cadce-ca07-4c87-8428-25c205766db3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Savi vidhwakarma","contactNumber":"7024790285","job":"KIPL","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023432301,"updatedAt":1796023432301,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"00f58fb4-6ece-4f4f-8fc9-5e14062e8b3a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Dharmendra kumar","contactNumber":"9664503582","job":"Kipl","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023477967,"updatedAt":1796023477967,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Sushil kumar","contactNumber":"6397235537","job":"KIPL","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023519455,"updatedAt":1796023519455,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"5eff7d1a-5887-4b11-a5bd-d5d48354e058","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Avneesh Kumar","contactNumber":"9558082329","job":"Kipl","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023571472,"updatedAt":1796023571472,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"cbd03b27-4981-422d-a553-723535091131","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Suresh kumar","contactNumber":"9483692571","job":"Shopkeeper","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023645829,"updatedAt":1796023645829,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"5da028a2-7d07-42b0-8bdc-07e4ebf443f5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Ratnesh shukla","contactNumber":"9638259625","job":"Kipl","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023716862,"updatedAt":1796023716862,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"8834f7a5-aa26-4f23-8b66-8fdf429f8802","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Rajlal Saket","contactNumber":"9644046836","job":"Cement Driver","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023796761,"updatedAt":1796023796761,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"7a4fd971-8f6c-446a-9d23-22be97a14cf1","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Hari","contactNumber":"9328168811","job":"Kipl loading","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023871439,"updatedAt":1796023871439,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"9d49272c-483f-450e-894e-de2584a3ec9b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Amar","contactNumber":"6127536980","job":"Kipl loading","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023912779,"updatedAt":1796023912779,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"337315c0-50cd-4e33-8753-6c110be5227c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Ravi thakur","contactNumber":"8871450693","job":"Kipl","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023967135,"updatedAt":1796023967135,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""},{"id":"df1b21cd-ef5e-44b4-ac3b-2137fd72c8c5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Ramvisarjan saket","contactNumber":"9662113335","job":"Kipl","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796024009328,"updatedAt":1796024009328,"deletedAt":null,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":""}],"bookings":[{"id":"fa18d4e5-73cd-4429-9c25-ee042507aa26","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","startDate":"2026-11-25","advanceDeposit":500.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-28","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795600980467,"updatedAt":1795600980467,"deletedAt":null},{"id":"3a425304-33c9-4475-84c3-d0a14e5c0c8f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d6381780-69e6-47b6-91d3-142bed6d8916","tenantId":"fcc0f6b1-f97b-49e3-8361-fbb1582f155f","startDate":"2026-11-25","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-28","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795605713384,"updatedAt":1795605713384,"deletedAt":null},{"id":"f85f30ee-da05-4f82-9257-0f85efb81fe9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","startDate":"2026-11-25","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-28","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795610614740,"updatedAt":1795610614740,"deletedAt":null},{"id":"24a2fca8-b8b5-477b-a5c3-73a6c49473de","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","tenantId":"b9b840b5-e080-45f6-8aa0-f85bce809f4a","startDate":"2026-11-26","advanceDeposit":500.0,"tenantRole":"roommate","electricityMode":"fixed","fixedElectricityAmount":500.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-28","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795851816497,"updatedAt":1795851816497,"deletedAt":null},{"id":"208e1f4b-4498-4a7b-8776-0b847161ec86","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d9a27818-841e-4ca1-b1ca-cb58f641ed7e","tenantId":"b9b840b5-e080-45f6-8aa0-f85bce809f4a","startDate":"2026-10-28","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":800.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795856681774,"updatedAt":1795856681774,"deletedAt":null},{"id":"9bf1e042-68ee-4b2f-b179-bf3ede752f3e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","startDate":"2026-11-28","advanceDeposit":6000.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":500.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795856808500,"updatedAt":1795856808500,"deletedAt":null},{"id":"87949d78-30c6-446f-9294-1991db293049","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"3ec3c24a-148a-4f7b-897c-fe37e1e17b1c","tenantId":"401c42d9-6cff-4237-abd3-40e70337d4d0","startDate":"2026-11-19","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-28","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795870190527,"updatedAt":1795870190527,"deletedAt":null},{"id":"6060fb4a-55b8-4f85-8788-8c81238e401f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","startDate":"2026-11-28","advanceDeposit":500.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795881972468,"updatedAt":1795881972468,"deletedAt":null},{"id":"84c7516a-59f5-4c8a-8f05-ce621583dcef","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomId":"e9e6cbbf-4da6-4cce-afe1-41cc0df85474","tenantId":"25828895-3be6-4a05-af66-d7d747f161ea","startDate":"2026-11-29","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795930628286,"updatedAt":1795930628286,"deletedAt":null},{"id":"38044f80-9041-4584-97df-b1120605c3ba","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c2ca0c9c-b210-429e-af58-9aa2f5fe2499","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795931787433,"updatedAt":1795931787433,"deletedAt":null},{"id":"63728463-c030-4a4c-a3be-3c94adaa0516","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","tenantId":"401c42d9-6cff-4237-abd3-40e70337d4d0","startDate":"2026-11-29","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795932132627,"updatedAt":1795932132627,"deletedAt":null},{"id":"f0b39ce4-bd7a-4398-8913-136955eb61a8","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","tenantId":"fcc0f6b1-f97b-49e3-8361-fbb1582f155f","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795932132846,"updatedAt":1795932132846,"deletedAt":null},{"id":"f35820d4-0373-493b-a585-80ba51fe4bde","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795932133166,"updatedAt":1795932133166,"deletedAt":null},{"id":"6c791e01-7db1-49ae-863a-87b173f54166","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"30ca675e-bfd2-4769-b41a-6ace8e12d438","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795934954004,"updatedAt":1795934954004,"deletedAt":null},{"id":"1bb4fb29-6750-40f8-89e0-be82fe18acee","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"7a555d3d-9241-4ed1-afeb-d85661dbbfa4","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795934954194,"updatedAt":1795934954194,"deletedAt":null},{"id":"82cf4abc-f5b3-4eb3-b1e2-8b8bbd8fc89c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"79a928f0-12f7-442c-9279-83502f4df1f2","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795934954353,"updatedAt":1795934954353,"deletedAt":null},{"id":"392f0beb-4958-42dd-9d2f-63098aa04525","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c2ca0c9c-b210-429e-af58-9aa2f5fe2499","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795935300495,"updatedAt":1795935300495,"deletedAt":null},{"id":"cb1553a5-e95a-4797-9082-6cb652cdc6ab","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c2ca0c9c-b210-429e-af58-9aa2f5fe2499","tenantId":"c5a679bb-9474-49a4-b8ad-5573dc06f118","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795935300717,"updatedAt":1795935300717,"deletedAt":null},{"id":"7ba0ff8a-3315-45c0-865b-8d56fe7315d6","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795942269754,"updatedAt":1795942269754,"deletedAt":null},{"id":"f3c677d4-ed7d-4662-aeb9-40a24452fbe2","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"175ef4f9-ac21-48e7-9c1f-92e6af6b3c09","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795942269870,"updatedAt":1795942269870,"deletedAt":null},{"id":"b18a1960-01f6-4b62-a0e6-236a19c8d10b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","startDate":"2026-11-29","advanceDeposit":1000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795944323145,"updatedAt":1795944323145,"deletedAt":null},{"id":"969e2619-d351-4533-9440-3227356123fc","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"30ca675e-bfd2-4769-b41a-6ace8e12d438","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795944323325,"updatedAt":1795944323325,"deletedAt":null},{"id":"9122f985-a7ab-4cac-b78c-e04f817fb461","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"7a555d3d-9241-4ed1-afeb-d85661dbbfa4","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955189750,"updatedAt":1795955189750,"deletedAt":null},{"id":"646f53a8-c851-42eb-ab60-75fbd185bfa3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1795955584836,"updatedAt":1795955584836,"deletedAt":null},{"id":"696dade3-4e8c-4b29-ae06-59269de68224","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","tenantId":"c5a679bb-9474-49a4-b8ad-5573dc06f118","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1795955585046,"updatedAt":1795955585046,"deletedAt":null},{"id":"c0fbd4ab-caa0-40f0-9ba7-c904a9beaf48","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","tenantId":"b9b840b5-e080-45f6-8aa0-f85bce809f4a","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1795955585227,"updatedAt":1795955585227,"deletedAt":null},{"id":"3d487e8e-ff86-4bf6-b7e5-fa0b18426bb4","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","tenantId":"79a928f0-12f7-442c-9279-83502f4df1f2","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955790961,"updatedAt":1795955790961,"deletedAt":null},{"id":"197c8b24-5717-4f37-8be5-52402bfaab73","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955791133,"updatedAt":1795955791133,"deletedAt":null},{"id":"7a3eac8c-f2dc-47da-bddb-98efe06f7b5c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955791309,"updatedAt":1795955791309,"deletedAt":null},{"id":"802853a2-ecda-40bf-8af1-12235e6e3768","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"294aa91e-a2df-4130-8871-d68b3fc37e54","tenantId":"175ef4f9-ac21-48e7-9c1f-92e6af6b3c09","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955882041,"updatedAt":1795955882041,"deletedAt":null},{"id":"f5a0d65e-53e8-4568-a452-643fe91fd930","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"294aa91e-a2df-4130-8871-d68b3fc37e54","tenantId":"25828895-3be6-4a05-af66-d7d747f161ea","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1795955882220,"updatedAt":1795955882220,"deletedAt":null},{"id":"fedbb3c7-a107-414a-8eb3-3953000d67e5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795959014464,"updatedAt":1795959014464,"deletedAt":null},{"id":"e8a92775-b849-4c55-860b-1778b08111da","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","tenantId":"9fd63851-cb59-4e8f-b138-49caa44828d8","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":700.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1795965665933,"updatedAt":1795965665933,"deletedAt":null},{"id":"e040f4c9-1142-4caf-8e53-215e1b5e3256","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","tenantId":"1c7cc97b-4a04-4be5-ac19-5537c06f854f","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1795965666108,"updatedAt":1795965666108,"deletedAt":null},{"id":"a7a5f782-716a-41e2-811b-6fa79bc7d165","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","tenantId":"175ef4f9-ac21-48e7-9c1f-92e6af6b3c09","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1795965666393,"updatedAt":1795965666393,"deletedAt":null},{"id":"6f243087-f922-4c62-8ad6-077326206267","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"0ddd397d-f387-4eea-b96a-3ebfe3e1b74d","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795965959681,"updatedAt":1795965959681,"deletedAt":null},{"id":"3301e5fb-a4e8-4038-8f88-6eefe4e6212f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"30ca675e-bfd2-4769-b41a-6ace8e12d438","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795965959930,"updatedAt":1795965959930,"deletedAt":null},{"id":"2aafb34a-29bc-4e4e-aac1-9f3f0cec0fcf","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795965960098,"updatedAt":1795965960098,"deletedAt":null},{"id":"6e2698a0-0d13-439e-8555-6788d06a9ea2","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","startDate":"2026-11-30","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":500.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796017843194,"updatedAt":1796017843194,"deletedAt":null},{"id":"81f43cda-097a-49ad-9544-132b65df1521","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"df1b21cd-ef5e-44b4-ac3b-2137fd72c8c5","startDate":"2026-11-01","advanceDeposit":2000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024057643,"updatedAt":1796024057643,"deletedAt":null},{"id":"ff8e4d61-7adf-4547-9816-92e9253451a0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"9d49272c-483f-450e-894e-de2584a3ec9b","startDate":"2026-11-01","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024057851,"updatedAt":1796024057851,"deletedAt":null},{"id":"af60fdfa-4698-4482-adbd-2e50f4f51812","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","tenantId":"337315c0-50cd-4e33-8753-6c110be5227c","startDate":"2026-11-30","advanceDeposit":1000.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":400.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024078366,"updatedAt":1796024078366,"deletedAt":null},{"id":"e26451b6-bde7-423f-ae0e-020b2f82a975","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","tenantId":"7a4fd971-8f6c-446a-9d23-22be97a14cf1","startDate":"2026-11-30","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024078561,"updatedAt":1796024078561,"deletedAt":null},{"id":"5f70afe1-1764-4761-b200-158c7d965dec","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"8834f7a5-aa26-4f23-8b66-8fdf429f8802","startDate":"2026-11-12","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024099825,"updatedAt":1796024099825,"deletedAt":null},{"id":"608c9ee1-2c77-4ed9-aa89-17c4363a6042","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"cbd03b27-4981-422d-a553-723535091131","startDate":"2026-11-12","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024100064,"updatedAt":1796024100064,"deletedAt":null},{"id":"16e4e7ab-810d-44bb-8d32-32a73519a995","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"68753149-23fd-46c7-ad91-49e2e279f2d8","startDate":"2026-11-12","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024100298,"updatedAt":1796024100298,"deletedAt":null},{"id":"ae5e1d14-9a06-4bec-8a8b-f872a57fefef","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","tenantId":"5da028a2-7d07-42b0-8bdc-07e4ebf443f5","startDate":"2026-10-08","advanceDeposit":2000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024145854,"updatedAt":1796024145854,"deletedAt":null},{"id":"2dde579b-61c3-45db-b319-e4f1c92faea0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","tenantId":"5eff7d1a-5887-4b11-a5bd-d5d48354e058","startDate":"2026-10-08","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024146146,"updatedAt":1796024146146,"deletedAt":null},{"id":"54f5e986-c459-4d19-9975-023003a2c452","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","tenantId":"8fd03c59-5717-4228-a183-97012abdb0ea","startDate":"2026-10-08","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024146446,"updatedAt":1796024146446,"deletedAt":null},{"id":"dbdaf91d-d3cb-4dfc-811d-ecca57014efe","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","startDate":"2026-10-22","advanceDeposit":1500.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-30","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796024199075,"updatedAt":1796024199075,"deletedAt":null},{"id":"19e5f53a-2ee2-4951-b1bd-c7e42c3f5238","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"00f58fb4-6ece-4f4f-8fc9-5e14062e8b3a","startDate":"2026-10-22","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-30","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796024199383,"updatedAt":1796024199383,"deletedAt":null},{"id":"a0da9d4c-54dc-49a8-86f0-462e70a27c51","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"a7582159-6d8b-4382-9807-23040e959fb9","tenantId":"7a6cadce-ca07-4c87-8428-25c205766db3","startDate":"2026-11-17","advanceDeposit":2000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024216631,"updatedAt":1796024216631,"deletedAt":null},{"id":"54acf79c-d7be-46d2-ade7-5d69bbe8b8fa","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","tenantId":"370c7cb3-8f72-4754-9587-054120185f96","startDate":"2026-11-01","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":300.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024247810,"updatedAt":1796024247810,"deletedAt":null},{"id":"d4965d13-ee6c-43d6-aba7-5d14b8e0329c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","tenantId":"0ddd397d-f387-4eea-b96a-3ebfe3e1b74d","startDate":"2026-11-01","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024247997,"updatedAt":1796024247997,"deletedAt":null},{"id":"7b4901be-d36e-46e9-b889-20271f10b71e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","startDate":"2026-11-17","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024263578,"updatedAt":1796024263578,"deletedAt":null},{"id":"41a25b0d-3d5e-4bbe-b07d-f36199c54e19","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"30ca675e-bfd2-4769-b41a-6ace8e12d438","startDate":"2026-11-17","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024263771,"updatedAt":1796024263771,"deletedAt":null},{"id":"0cb12abb-1d49-4454-96f6-d5bb0e34ad10","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b1759037-94cb-4287-b0a7-3de5d99dacd3","tenantId":"7a555d3d-9241-4ed1-afeb-d85661dbbfa4","startDate":"2026-11-20","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":600.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024296135,"updatedAt":1796024296135,"deletedAt":null},{"id":"4e4710e1-d6d4-408f-aa72-0ed18266217a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b1759037-94cb-4287-b0a7-3de5d99dacd3","tenantId":"79a928f0-12f7-442c-9279-83502f4df1f2","startDate":"2026-11-20","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024296343,"updatedAt":1796024296343,"deletedAt":null},{"id":"32690a94-fbed-4945-8075-d494aa457040","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","startDate":"2026-10-15","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024328352,"updatedAt":1796024328352,"deletedAt":null},{"id":"c54043f4-e219-4ec2-ad02-ad1ff92a7971","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d6381780-69e6-47b6-91d3-142bed6d8916","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","startDate":"2026-11-08","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024347595,"updatedAt":1796024347595,"deletedAt":null},{"id":"f2198865-7d3e-4e1a-aec4-b8de3c919b0d","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","startDate":"2026-11-30","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796029954160,"updatedAt":1796029954160,"deletedAt":null}],"meterReadings":[{"id":"51d76893-9daf-4f79-85a6-dd4d7a5a6bb6","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomId":"b467fc42-f140-40be-9b48-0e0d4e129b24","monthKey":"2026-11","readingDate":"2026-11-28","prevReading":0.0,"currReading":420.0,"unitsUsed":420.0,"savedBy":"Owner (User 1)","createdAt":1795847607748,"updatedAt":1795847607748,"deletedAt":null},{"id":"41b19767-95b8-4d25-a5db-0af7246a3dcf","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomId":"418c6da9-cb4e-45a5-98d3-de7bbc321424","monthKey":"2026-11","readingDate":"2026-11-29","prevReading":0.0,"currReading":250.0,"unitsUsed":250.0,"savedBy":"Owner (User 1)","createdAt":1795847602426,"updatedAt":1795930598354,"deletedAt":null},{"id":"6ab23346-e333-4ce9-b852-1148246892d7","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomId":"e9e6cbbf-4da6-4cce-afe1-41cc0df85474","monthKey":"2026-11","readingDate":"2026-11-29","prevReading":0.0,"currReading":3280.0,"unitsUsed":3280.0,"savedBy":"Owner (User 1)","createdAt":1795847615035,"updatedAt":1795930601969,"deletedAt":null},{"id":"0dc1bc55-42dd-40dc-a8e8-1a1b4fb527de","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":46.0,"unitsUsed":46.0,"savedBy":"Owner (User 1)","createdAt":1795849239931,"updatedAt":1796024412366,"deletedAt":null},{"id":"f62fb42d-650b-492b-a445-a93f811a9624","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":35.0,"unitsUsed":35.0,"savedBy":"Owner (User 1)","createdAt":1795881982093,"updatedAt":1796024414946,"deletedAt":null},{"id":"011000b4-2fe7-477a-aa2b-449d8f943476","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":36.0,"unitsUsed":36.0,"savedBy":"Owner (User 1)","createdAt":1796017342710,"updatedAt":1796024418464,"deletedAt":null},{"id":"b587fe97-8058-4a5a-a398-d085408b957a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":45.0,"unitsUsed":45.0,"savedBy":"Owner (User 1)","createdAt":1796017351762,"updatedAt":1796024423496,"deletedAt":null},{"id":"0bd15ec8-1eac-4f66-b6bd-acf9c16443f1","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":23.0,"unitsUsed":23.0,"savedBy":"Owner (User 1)","createdAt":1796024426634,"updatedAt":1796024426634,"deletedAt":null},{"id":"bfea616e-461b-4255-98b6-693de612c28b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":56.0,"unitsUsed":56.0,"savedBy":"Owner (User 1)","createdAt":1795888625746,"updatedAt":1796024431997,"deletedAt":null},{"id":"91fc6eb8-2a41-4532-9e5a-a989f6bff40e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":13.0,"unitsUsed":13.0,"savedBy":"Owner (User 1)","createdAt":1796017865265,"updatedAt":1796024438129,"deletedAt":null},{"id":"27881d15-387c-4957-b6f1-cd8bfe5f787a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d9a27818-841e-4ca1-b1ca-cb58f641ed7e","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":37.0,"unitsUsed":37.0,"savedBy":"Owner (User 1)","createdAt":1796024443928,"updatedAt":1796024443928,"deletedAt":null},{"id":"6d899644-b742-48bc-bf02-b9957e323595","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":22.0,"unitsUsed":22.0,"savedBy":"Owner (User 1)","createdAt":1796024446934,"updatedAt":1796024446934,"deletedAt":null},{"id":"7173372f-14a7-4690-99b9-b7afc21c96c3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c2ca0c9c-b210-429e-af58-9aa2f5fe2499","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":42.0,"unitsUsed":42.0,"savedBy":"Owner (User 1)","createdAt":1796024453385,"updatedAt":1796024453385,"deletedAt":null},{"id":"34787d9f-167e-4a9b-b73f-38d89490c4e4","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":29.0,"unitsUsed":29.0,"savedBy":"Owner (User 1)","createdAt":1796024457284,"updatedAt":1796024457284,"deletedAt":null},{"id":"0f23b022-c77f-49c4-aa3b-33ff4427ae59","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"1a16a00d-7a38-4d6e-b998-609e96abd02a","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":41.0,"unitsUsed":41.0,"savedBy":"Owner (User 1)","createdAt":1796024462593,"updatedAt":1796024462593,"deletedAt":null},{"id":"e2b03c3b-051c-4854-a811-169b1f24e7e5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"294aa91e-a2df-4130-8871-d68b3fc37e54","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":19.0,"unitsUsed":19.0,"savedBy":"Owner (User 1)","createdAt":1796017359751,"updatedAt":1796024470931,"deletedAt":null},{"id":"9193ab04-3a12-4ed2-b32e-8f114344cfee","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":25.0,"unitsUsed":25.0,"savedBy":"Owner (User 1)","createdAt":1795959041649,"updatedAt":1796024486868,"deletedAt":null},{"id":"6504e198-d21f-4b5f-8c3c-e20b96f70d2e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":16.0,"unitsUsed":16.0,"savedBy":"Owner (User 1)","createdAt":1796024493166,"updatedAt":1796024493166,"deletedAt":null},{"id":"b2ec98c7-3f71-4d60-aae5-fc3cbb9ba760","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b1759037-94cb-4287-b0a7-3de5d99dacd3","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":250.0,"unitsUsed":250.0,"savedBy":"Owner (User 1)","createdAt":1796024497131,"updatedAt":1796024497131,"deletedAt":null},{"id":"7a4c7533-e1e6-4816-bc24-026e70043d0c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"3ec3c24a-148a-4f7b-897c-fe37e1e17b1c","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":40.0,"unitsUsed":40.0,"savedBy":"Owner (User 1)","createdAt":1795870232820,"updatedAt":1796024501972,"deletedAt":null},{"id":"9bdcca81-5925-4d64-b5b4-1104ea8946e9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":31.0,"unitsUsed":31.0,"savedBy":"Owner (User 1)","createdAt":1796024511150,"updatedAt":1796024511150,"deletedAt":null},{"id":"05c8a01b-c944-4b6c-b7d3-1b6f08927dc7","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d27d954c-28eb-449a-bd0f-26b568455b13","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":42.0,"unitsUsed":42.0,"savedBy":"Owner (User 1)","createdAt":1796024515964,"updatedAt":1796024515964,"deletedAt":null},{"id":"a64d57a3-a392-4266-b3fa-9e6f6bfaabe4","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"902b0f2e-e572-4094-ab1d-e78c2b9a16f1","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":27.0,"unitsUsed":27.0,"savedBy":"Owner (User 1)","createdAt":1796024521458,"updatedAt":1796024521458,"deletedAt":null},{"id":"17a1f537-fc4a-4b45-ac28-7ae14c536a4e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"a7582159-6d8b-4382-9807-23040e959fb9","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":33.0,"unitsUsed":33.0,"savedBy":"Owner (User 1)","createdAt":1796024530112,"updatedAt":1796024530112,"deletedAt":null},{"id":"43c3422a-3f8c-4420-a6d3-22abe18b0bf7","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"89b06315-406c-431d-b7b3-9382585b5443","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":34.0,"unitsUsed":34.0,"savedBy":"Owner (User 1)","createdAt":1795942549987,"updatedAt":1796024541712,"deletedAt":null},{"id":"137b38d4-8f61-40b2-8a02-ac787975268b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d6381780-69e6-47b6-91d3-142bed6d8916","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":60.0,"unitsUsed":60.0,"savedBy":"Owner (User 1)","createdAt":1795802227527,"updatedAt":1796024559293,"deletedAt":null},{"id":"04b1378d-75a7-4f4a-95e1-62e7fbf356f3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"73273e02-1890-4543-845a-caf7e8d3d9d0","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":30.0,"unitsUsed":30.0,"savedBy":"Owner (User 1)","createdAt":1795942544980,"updatedAt":1796024562206,"deletedAt":null},{"id":"590d5572-619e-47d6-b75f-914f5da5d0cb","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":25.0,"unitsUsed":25.0,"savedBy":"Owner (User 1)","createdAt":1795802223169,"updatedAt":1796024408074,"deletedAt":null}],"bills":[{"id":"9756d5d7-1c5e-4d76-b009-843b8767cead","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","bookingId":"b18a1960-01f6-4b62-a0e6-236a19c8d10b","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":100.0,"unitsConsumed":100.0,"ratePerUnit":8.0,"elecCharge":800.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":300.0,"discount":0.0,"totalPayable":2900.0,"amountPaid":2500.0,"balanceDue":400.0,"status":"Partial","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1795956093177,"updatedAt":1795956093177,"deletedAt":null},{"id":"54e84350-0e5b-43be-9ca8-4e7d431482bd","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","bookingId":"3d487e8e-ff86-4bf6-b7e5-fa0b18426bb4","tenantId":"79a928f0-12f7-442c-9279-83502f4df1f2","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":40.0,"unitsConsumed":40.0,"ratePerUnit":10.0,"elecCharge":400.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":50.0,"discount":0.0,"totalPayable":2250.0,"amountPaid":0.0,"balanceDue":2250.0,"status":"Unpaid","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1795956447202,"updatedAt":1795956447202,"deletedAt":null},{"id":"9015f229-0af8-46fb-8a1a-d3f5d366c8b5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","bookingId":"fedbb3c7-a107-414a-8eb3-3953000d67e5","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","month":10,"year":2026,"rentAmount":120.0,"prevMeter":0.0,"currMeter":25.0,"unitsConsumed":25.0,"ratePerUnit":10.0,"elecCharge":250.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":370.0,"amountPaid":370.0,"balanceDue":0.0,"status":"Paid","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1795959042543,"updatedAt":1795959042543,"deletedAt":null},{"id":"008bfe79-23d6-4323-8ffb-79f54026596f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","bookingId":"e8a92775-b849-4c55-860b-1778b08111da","tenantId":"9fd63851-cb59-4e8f-b138-49caa44828d8","month":10,"year":2026,"rentAmount":120.0,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":700.0,"elecCharge":700.0,"fixedElectricityAmount":700.0,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":820.0,"amountPaid":0.0,"balanceDue":820.0,"status":"Unpaid","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796017343514,"updatedAt":1796017343514,"deletedAt":null},{"id":"1424ef9b-4fe9-4e57-a7ed-b282cd338f94","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","bookingId":"646f53a8-c851-42eb-ab60-75fbd185bfa3","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":45.0,"unitsConsumed":45.0,"ratePerUnit":10.0,"elecCharge":450.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":2250.0,"amountPaid":2100.0,"balanceDue":150.0,"status":"Partial","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796017352383,"updatedAt":1796017352383,"deletedAt":null},{"id":"dab3d0ba-6749-48fb-8c1f-771718057abb","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","bookingId":"6e2698a0-0d13-439e-8555-6788d06a9ea2","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","month":10,"year":2026,"rentAmount":60.0,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":16.67,"elecCharge":16.67,"fixedElectricityAmount":16.67,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":76.67,"amountPaid":0.0,"balanceDue":76.67,"status":"Unpaid","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796017866666,"updatedAt":1796017866666,"deletedAt":null},{"id":"a09dd95b-f778-4541-8607-9de82bfae08a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","bookingId":"5f70afe1-1764-4761-b200-158c7d965dec","tenantId":"8834f7a5-aa26-4f23-8b66-8fdf429f8802","month":10,"year":2026,"rentAmount":1140.0,"prevMeter":0.0,"currMeter":35.0,"unitsConsumed":35.0,"ratePerUnit":10.0,"elecCharge":350.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":1490.0,"amountPaid":1490.0,"balanceDue":0.0,"status":"Paid","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024415655,"updatedAt":1796024415655,"deletedAt":null},{"id":"7d5d26fd-ea79-45e2-bbf2-146428ad3820","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","bookingId":"dbdaf91d-d3cb-4dfc-811d-ecca57014efe","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":56.0,"unitsConsumed":56.0,"ratePerUnit":12.0,"elecCharge":672.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":30.0,"discount":0.0,"totalPayable":2502.0,"amountPaid":2500.0,"balanceDue":2.0,"status":"Partial","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024432734,"updatedAt":1796024432734,"deletedAt":null},{"id":"553ae25d-9096-4ae2-a94c-d9acd08e3d8b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","bookingId":"54acf79c-d7be-46d2-ade7-5d69bbe8b8fa","tenantId":"370c7cb3-8f72-4754-9587-054120185f96","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":300.0,"elecCharge":300.0,"fixedElectricityAmount":300.0,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":2100.0,"amountPaid":2000.0,"balanceDue":100.0,"status":"Partial","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024447610,"updatedAt":1796024447610,"deletedAt":null},{"id":"3fcc6666-b08e-4dad-be57-d3fc3fcf77ff","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","bookingId":"7b4901be-d36e-46e9-b889-20271f10b71e","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","month":10,"year":2026,"rentAmount":840.0,"prevMeter":0.0,"currMeter":29.0,"unitsConsumed":29.0,"ratePerUnit":10.0,"elecCharge":290.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":1130.0,"amountPaid":1130.0,"balanceDue":0.0,"status":"Paid","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024458105,"updatedAt":1796024458105,"deletedAt":null},{"id":"5e077098-7191-4c1c-9675-0b89d1a259fd","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b1759037-94cb-4287-b0a7-3de5d99dacd3","bookingId":"0cb12abb-1d49-4454-96f6-d5bb0e34ad10","tenantId":"7a555d3d-9241-4ed1-afeb-d85661dbbfa4","month":10,"year":2026,"rentAmount":660.0,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":220.0,"elecCharge":220.0,"fixedElectricityAmount":220.0,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":880.0,"amountPaid":0.0,"balanceDue":880.0,"status":"Unpaid","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024497853,"updatedAt":1796024497853,"deletedAt":null},{"id":"8974f809-c58b-49e9-89be-0ecaba459cc3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","bookingId":"32690a94-fbed-4945-8075-d494aa457040","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":31.0,"unitsConsumed":31.0,"ratePerUnit":10.0,"elecCharge":310.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":2110.0,"amountPaid":0.0,"balanceDue":2110.0,"status":"Unpaid","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024511955,"updatedAt":1796024511955,"deletedAt":null},{"id":"70ca7a50-51fb-416e-b9a4-f9bc56e7b82c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"a7582159-6d8b-4382-9807-23040e959fb9","bookingId":"a0da9d4c-54dc-49a8-86f0-462e70a27c51","tenantId":"7a6cadce-ca07-4c87-8428-25c205766db3","month":10,"year":2026,"rentAmount":840.0,"prevMeter":0.0,"currMeter":33.0,"unitsConsumed":33.0,"ratePerUnit":10.0,"elecCharge":330.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":1170.0,"amountPaid":0.0,"balanceDue":1170.0,"status":"Unpaid","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024531057,"updatedAt":1796024531057,"deletedAt":null},{"id":"c1a1e5f4-14ae-4d88-89a0-5bb02b0893d9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d6381780-69e6-47b6-91d3-142bed6d8916","bookingId":"c54043f4-e219-4ec2-ad02-ad1ff92a7971","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","month":10,"year":2026,"rentAmount":3066.67,"prevMeter":0.0,"currMeter":60.0,"unitsConsumed":60.0,"ratePerUnit":12.0,"elecCharge":720.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":200.0,"discount":0.0,"totalPayable":3986.67,"amountPaid":3986.67,"balanceDue":0.0,"status":"Paid","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024548063,"updatedAt":1796024548063,"deletedAt":null}],"payments":[{"id":"93ff1327-6f65-47c4-9ad4-869982df1fbd","receiptNo":"1032","billId":"7d5d26fd-ea79-45e2-bbf2-146428ad3820","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","amountReceived":2000.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":2.0,"totalPaidAfterPayment":2500.0,"createdAt":1796029367129,"updatedAt":1796029367129,"deletedAt":null},{"id":"71f5de95-1348-4560-a811-f07612d614c9","receiptNo":"1031","billId":"553ae25d-9096-4ae2-a94c-d9acd08e3d8b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","tenantId":"370c7cb3-8f72-4754-9587-054120185f96","amountReceived":2000.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":100.0,"totalPaidAfterPayment":2000.0,"createdAt":1796025412649,"updatedAt":1796025412649,"deletedAt":null},{"id":"70c9cfe8-182a-48ce-bdfc-4ba05c4b91a2","receiptNo":"1027","billId":"1424ef9b-4fe9-4e57-a7ed-b282cd338f94","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","amountReceived":2100.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":150.0,"totalPaidAfterPayment":2100.0,"createdAt":1796024730610,"updatedAt":1796024730610,"deletedAt":null},{"id":"0cb3cb3c-3bd7-4827-a8a6-5b40e9fcd55f","receiptNo":"1026","billId":"c1a1e5f4-14ae-4d88-89a0-5bb02b0893d9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d6381780-69e6-47b6-91d3-142bed6d8916","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","amountReceived":3986.67,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":3986.67,"createdAt":1796024711728,"updatedAt":1796024711728,"deletedAt":null},{"id":"15686e50-2d55-4930-9970-bd8c2800c02e","receiptNo":"1025","billId":"a09dd95b-f778-4541-8607-9de82bfae08a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"8834f7a5-aa26-4f23-8b66-8fdf429f8802","amountReceived":490.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":1490.0,"createdAt":1796024694649,"updatedAt":1796024694649,"deletedAt":null},{"id":"2c6b8f78-06ea-4653-bbe2-d5e4a559df6e","receiptNo":"1024","billId":"a09dd95b-f778-4541-8607-9de82bfae08a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"8834f7a5-aa26-4f23-8b66-8fdf429f8802","amountReceived":1000.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":490.0,"totalPaidAfterPayment":1000.0,"createdAt":1796024680820,"updatedAt":1796024680820,"deletedAt":null},{"id":"2e169cad-48b7-4122-adb2-dfc212ec1fae","receiptNo":"1023","billId":"9015f229-0af8-46fb-8a1a-d3f5d366c8b5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","amountReceived":370.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":370.0,"createdAt":1796024669808,"updatedAt":1796024669808,"deletedAt":null},{"id":"53a159fc-a907-4d43-a287-9174311895bf","receiptNo":"1022","billId":"3fcc6666-b08e-4dad-be57-d3fc3fcf77ff","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","amountReceived":1130.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":1130.0,"createdAt":1796024647855,"updatedAt":1796024647855,"deletedAt":null},{"id":"d37a57b2-e093-42b8-84ec-a36c94deeaff","receiptNo":"1021","billId":"9756d5d7-1c5e-4d76-b009-843b8767cead","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","amountReceived":2500.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":400.0,"totalPaidAfterPayment":2500.0,"createdAt":1796024602425,"updatedAt":1796024602425,"deletedAt":null},{"id":"98fe15d2-bae2-4121-8e66-4c8f4606f702","receiptNo":"1034","billId":"7d5d26fd-ea79-45e2-bbf2-146428ad3820","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","amountReceived":200.0,"paymentDate":"2026-11-29","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":2002.0,"totalPaidAfterPayment":500.0,"createdAt":1796029386046,"updatedAt":1796029386046,"deletedAt":null},{"id":"8927a60e-e6d0-4f19-902a-c96c4fd77054","receiptNo":"1033","billId":"7d5d26fd-ea79-45e2-bbf2-146428ad3820","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","amountReceived":300.0,"paymentDate":"2026-11-27","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":2202.0,"totalPaidAfterPayment":300.0,"createdAt":1796029377509,"updatedAt":1796029377509,"deletedAt":null}],"settings":{"users":[{"id":"u1","name":"Owner (User 1)","role":"Admin","colorHex":"#005B57"},{"id":"u2","name":"Partner (User 2)","role":"Co-Owner","colorHex":"#2C965D"},{"id":"u3","name":"Manager (User 3)","role":"Caretaker","colorHex":"#B4690E"}],"activeUserSlotId":"u1","landlordName":"Yadav Palace","landlordPhone":"","upiId":"","receiptPrefix":"","nextReceiptSeq":1035,"defaultElecRate":10,"updatedAt":1796029386046}}"##

    static func loadSampleData(into context: ModelContext) {
        guard let data = lovableSeedJSON.data(using: .utf8),
              let snapshot = try? JSONDecoder().decode(RentBookSnapshot.self, from: data) else {
            return
        }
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
