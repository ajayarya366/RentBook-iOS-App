import Foundation
import SwiftData
import SwiftUI
import UIKit

// MARK: - Lovable Warm-Cream & Deep-Emerald Design Tokens

enum RentBookTheme {
    static let primaryEmerald = Color(red: 0.0 / 255.0, green: 91.0 / 255.0, blue: 87.0 / 255.0)     // #005B57
    static let heroStart = Color(red: 0.0 / 255.0, green: 72.0 / 255.0, blue: 72.0 / 255.0)           // #004848
    static let heroEnd = Color(red: 0.0 / 255.0, green: 104.0 / 255.0, blue: 90.0 / 255.0)            // #00685A
    static let secondaryMint = Color(red: 222.0 / 255.0, green: 240.0 / 255.0, blue: 236.0 / 255.0)   // #DEF0EC
    static let secondaryInk = Color(red: 0.0 / 255.0, green: 55.0 / 255.0, blue: 52.0 / 255.0)        // #003734
    static let softBlue = Color(red: 222.0 / 255.0, green: 240.0 / 255.0, blue: 236.0 / 255.0)        // #DEF0EC
    static let softBlueBorder = Color(red: 183.0 / 255.0, green: 221.0 / 255.0, blue: 213.0 / 255.0)  // #B7DDD5
    static let canvasBg = Color(red: 249.0 / 255.0, green: 246.0 / 255.0, blue: 241.0 / 255.0)        // #F9F6F1
    static let cardBg = Color.white
    static let mutedBg = Color(red: 241.0 / 255.0, green: 238.0 / 255.0, blue: 231.0 / 255.0)         // #F1EEE7
    static let mutedInk = Color(red: 86.0 / 255.0, green: 103.0 / 255.0, blue: 104.0 / 255.0)         // #566768
    static let borderWarm = Color(red: 227.0 / 255.0, green: 221.0 / 255.0, blue: 211.0 / 255.0)      // #E3DDD3
    static let accentAmber = Color(red: 247.0 / 255.0, green: 172.0 / 255.0, blue: 77.0 / 255.0)      // #F7AC4D
    static let successGreen = Color(red: 44.0 / 255.0, green: 150.0 / 255.0, blue: 93.0 / 255.0)      // #2C965D
    static let destructiveRed = Color(red: 215.0 / 255.0, green: 52.0 / 255.0, blue: 49.0 / 255.0)     // #D73431
    static let ink = Color(red: 7.0 / 255.0, green: 31.0 / 255.0, blue: 32.0 / 255.0)                 // #071F20

    static let paidGreenBg = Color(red: 44.0 / 255.0, green: 150.0 / 255.0, blue: 93.0 / 255.0).opacity(0.13)
    static let paidGreenText = Color(red: 31.0 / 255.0, green: 122.0 / 255.0, blue: 74.0 / 255.0)
    static let unpaidRedBg = Color(red: 215.0 / 255.0, green: 52.0 / 255.0, blue: 49.0 / 255.0).opacity(0.10)
    static let unpaidRedText = Color(red: 215.0 / 255.0, green: 52.0 / 255.0, blue: 49.0 / 255.0)
    static let partialAmberBg = Color(red: 247.0 / 255.0, green: 172.0 / 255.0, blue: 77.0 / 255.0).opacity(0.20)
    static let partialAmberText = Color(red: 140.0 / 255.0, green: 78.0 / 255.0, blue: 7.0 / 255.0)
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

    private static let compactNumberFormatter: NumberFormatter = {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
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

    static func numberCompact(_ amount: Double) -> String {
        let clean = amount.isFinite ? amount : 0
        return compactNumberFormatter.string(from: NSNumber(value: clean)) ?? "\(Int(clean))"
    }

    static func plainNumber(_ amount: Double) -> String {
        let clean = amount.isFinite ? amount : 0
        let rounded = (clean * 100).rounded() / 100
        if abs(rounded - rounded.rounded()) < 0.0001 {
            return String(Int(rounded.rounded()))
        }
        var str = String(format: "%.2f", rounded)
        while str.hasSuffix("0") { str.removeLast() }
        if str.hasSuffix(".") { str.removeLast() }
        return str
    }

    static func shortDate(_ iso: String) -> String {
        let parts = iso.prefix(10).split(separator: "-")
        guard parts.count == 3 else { return iso.isEmpty ? "—" : iso }
        return "\(parts[2])/\(parts[1])/\(parts[0].suffix(2))"
    }

    static func dateDisplay(_ iso: String) -> String {
        shortDate(iso)
    }

    static func sheetDate(_ iso: String) -> String {
        shortDate(iso)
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
        round2(total - paid)
    }

    static func paymentStatus(total: Double, paid: Double) -> String {
        if paid >= total - 0.005 { return "Paid" }
        if paid <= 0 { return "Unpaid" }
        return "Partial"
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
        guard booking.prorateFirstMonth,
              String(booking.startDate.prefix(7)) == String(billMonthKey.prefix(7)),
              let first = firstMonthRent(monthlyRent: monthlyAmount, joiningDate: booking.startDate),
              first.days < 28 else {
            return monthlyAmount
        }
        return first.rent
    }

    static func rentPeriod(bill: RBMonthlyBill, booking: RBBooking?) -> (from: String, to: String)? {
        let mk = billMonthKey(bill)
        let parts = mk.split(separator: "-")
        guard parts.count == 2, let y = Int(parts[0]), let m = Int(parts[1]), m >= 1, m <= 12 else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let lastDayNum = cal.date(from: DateComponents(year: y, month: m, day: 1))
            .flatMap { cal.range(of: .day, in: .month, for: $0) }
            .map { $0.upperBound - 1 } ?? 30
        let firstDay = "\(mk)-01"
        let lastDay = String(format: "%04d-%02d-%02d", y, m, lastDayNum)
        let startDate = String((booking?.startDate ?? "").prefix(10))
        let from = (booking?.prorateFirstMonth == true && startDate.prefix(7) == mk.prefix(7) && startDate > firstDay)
            ? startDate
            : firstDay
        let finalThrough = String(bill.finalBillThrough.prefix(10))
        let to = (!finalThrough.isEmpty && finalThrough.prefix(7) == mk.prefix(7) && finalThrough < lastDay)
            ? finalThrough
            : lastDay
        return (from, to < from ? from : to)
    }

    static func rentPeriodLabel(bill: RBMonthlyBill, booking: RBBooking?) -> String {
        guard let p = rentPeriod(bill: bill, booking: booking) else { return "" }
        return "(\(RBFormat.shortDate(p.from)) to \(RBFormat.shortDate(p.to)))"
    }

    static func homeSummary(
        buildings: [RBBuilding],
        rooms: [RBRoom],
        bookings: [RBBooking],
        bills: [RBMonthlyBill]
    ) -> (buildings: Int, rooms: Int, available: Int, tenants: Int, totalDue: Double) {
        var byBooking: [String: Double] = [:]
        for bill in bills where bill.deletedAt == nil {
            let key = bill.bookingId.isEmpty ? bill.id : bill.bookingId
            byBooking[key] = round2((byBooking[key] ?? 0) + outstanding(total: bill.totalPayable, paid: bill.amountPaid))
        }
        var totalDue = 0.0
        for net in byBooking.values where net > 0 {
            totalDue = round2(totalDue + net)
        }
        let activeTenants = Set(bookings.filter { $0.deletedAt == nil && $0.status == "Active" }.map(\.tenantId).filter { !$0.isEmpty })
        return (
            buildings.count,
            rooms.count,
            rooms.filter { $0.status == "Available" }.count,
            activeTenants.count,
            totalDue
        )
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
            abs(outstanding(total: other.totalPayable, paid: other.amountPaid)) > 0.005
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
        true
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

    static func priorMeterReading(readings: [RBMeterReading], roomId: String, monthKey: String) -> Double {
        let mk = String(monthKey.prefix(7))
        let prev = readings
            .filter { $0.deletedAt == nil && $0.roomId == roomId && $0.monthKey < mk }
            .sorted {
                if $0.monthKey != $1.monthKey { return $0.monthKey > $1.monthKey }
                return $0.createdAt > $1.createdAt
            }
            .first
        return prev?.currReading ?? 0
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

    static func monthEnded(monthKey: String, todayIso: String = RBFormat.isoDate()) -> Bool {
        let mk = String(monthKey.prefix(7))
        let parts = mk.split(separator: "-")
        guard parts.count == 2, let y = Int(parts[0]), let m = Int(parts[1]), (1...12).contains(m) else { return false }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let first = cal.date(from: DateComponents(year: y, month: m, day: 1)),
              let range = cal.range(of: .day, in: .month, for: first) else { return false }
        let lastIso = String(format: "%04d-%02d-%02d", y, m, range.upperBound - 1)
        return todayIso >= lastIso
    }

    static func billWithinBookingPeriod(monthKey: String, startDate: String, todayIso: String = RBFormat.isoDate()) -> Bool {
        let mk = String(monthKey.prefix(7))
        let start = String(startDate.prefix(10))
        return !start.isEmpty && start <= todayIso && mk >= String(start.prefix(7))
    }

    struct BookingDepositEntry: Identifiable {
        let id: String
        let amount: Double
        let paidOn: String
        let method: String
    }

    static func bookingDeposits(booking: RBBooking, extra: [RBBookingDeposit]) -> (entries: [BookingDepositEntry], total: Double) {
        var entries: [BookingDepositEntry] = []
        if booking.advanceDeposit > 0 {
            entries.append(BookingDepositEntry(id: "initial", amount: booking.advanceDeposit, paidOn: booking.startDate, method: "Cash"))
        }
        for d in extra where d.deletedAt == nil && d.bookingId == booking.id {
            entries.append(BookingDepositEntry(id: d.id, amount: d.amount, paidOn: d.paidOn, method: d.method.isEmpty ? "Cash" : d.method))
        }
        entries.sort { $0.paidOn < $1.paidOn }
        let total = round2(entries.reduce(0) { $0 + $1.amount })
        return (entries, total)
    }

    static func roomTenant1Name(_ bookings: [RBBooking], roomId: String, tenantsById: [String: RBTenant]) -> String? {
        guard let primary = roomTenants(bookings, roomId: roomId).first(where: { $0.tenantRole == "primary" }),
              let name = tenantsById[primary.tenantId]?.fullName.trimmingCharacters(in: .whitespacesAndNewlines),
              !name.isEmpty else {
            return nil
        }
        return name
    }

    static func searchBookingsAcrossStatuses(
        _ bookings: [RBBooking],
        search: String,
        tenantsById: [String: RBTenant],
        roomsById: [String: RBRoom]
    ) -> [RBBooking] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = q.isEmpty ? bookings : bookings.filter { bk in
            let name = (tenantsById[bk.tenantId]?.fullName ?? "").lowercased()
            let roomNo = (roomsById[bk.roomId]?.roomNumber ?? "").lowercased()
            return name.contains(q) || roomNo.contains(q)
        }
        return filtered.sorted { a, b in
            let aEnded = a.status == "Active" ? 0 : 1
            let bEnded = b.status == "Active" ? 0 : 1
            if aEnded != bEnded { return aEnded < bEnded }
            return a.createdAt > b.createdAt
        }
    }

    struct PastTenantEntry: Identifiable {
        var id: String { booking.id }
        let booking: RBBooking
        let bills: [RBMonthlyBill]
        let due: Double
    }

    static func tenantBills(
        bills: [RBMonthlyBill],
        bookingsById: [String: RBBooking],
        buildingId: String
    ) -> (current: [RBMonthlyBill], pastTenants: [PastTenantEntry], pastDue: Double) {
        var current: [RBMonthlyBill] = []
        var grouped: [String: (booking: RBBooking, bills: [RBMonthlyBill], due: Double)] = [:]
        let allBookings = Array(bookingsById.values)
        func isRebooked(_ bk: RBBooking) -> Bool {
            guard bk.status != "Active" else { return false }
            return allBookings.contains { next in
                next.deletedAt == nil &&
                next.roomId == bk.roomId &&
                next.id != bk.id &&
                next.tenantRole == "primary" &&
                (
                    next.status == "Active" ||
                    (
                        next.createdAt > bk.createdAt &&
                        (bk.moveOutDate.isEmpty || next.startDate >= bk.moveOutDate)
                    )
                )
            }
        }
        for bill in bills where bill.deletedAt == nil && bill.buildingId == buildingId {
            guard let bk = bookingsById[bill.bookingId] else {
                current.append(bill)
                continue
            }
            if bk.status == "Active" || !isRebooked(bk) {
                current.append(bill)
                continue
            }
            let due = outstanding(total: bill.totalPayable, paid: bill.amountPaid)
            if abs(due) <= 0.005 { continue }
            var entry = grouped[bill.bookingId] ?? (bk, [], 0)
            entry.bills.append(bill)
            entry.due = round2(entry.due + due)
            grouped[bill.bookingId] = entry
        }
        let pastTenants = grouped.values
            .filter { $0.due > 0.005 }
            .map { PastTenantEntry(booking: $0.booking, bills: $0.bills, due: $0.due) }
            .sorted { a, b in
                let aKey = !a.booking.moveOutDate.isEmpty ? a.booking.moveOutDate : String(a.booking.createdAt)
                let bKey = !b.booking.moveOutDate.isEmpty ? b.booking.moveOutDate : String(b.booking.createdAt)
                return aKey > bKey
            }
        let pastDue = round2(pastTenants.reduce(0) { $0 + $1.due })
        return (current, pastTenants, pastDue)
    }

    enum VacancyBillPeriod: String {
        case today = "today"
        case monthEnd = "month_end"
    }

    static func vacancyBillCharge(
        monthly: Double,
        joining: String,
        prorate: Bool,
        todayIso: String = RBFormat.isoDate(),
        period: VacancyBillPeriod
    ) -> (month: String, through: String, days: Int, amount: Double) {
        let mk = String(todayIso.prefix(7))
        let monthStart = "\(mk)-01"
        let parts = mk.split(separator: "-")
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let y = Int(parts.first ?? "2026") ?? 2026
        let m = Int(parts.last ?? "1") ?? 1
        let lastDay = cal.date(from: DateComponents(year: y, month: m, day: 1))
            .flatMap { cal.range(of: .day, in: .month, for: $0) }
            .map { $0.upperBound - 1 } ?? 30
        let monthEnd = String(format: "%04d-%02d-%02d", y, m, lastDay)
        let through = period == .today ? todayIso : monthEnd
        let start = (!joining.isEmpty && joining > monthStart) ? joining : monthStart
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.timeZone = TimeZone(secondsFromGMT: 0)
        df.locale = Locale(identifier: "en_US_POSIX")
        let sDate = df.date(from: String(start.prefix(10)))
        let eDate = df.date(from: String(through.prefix(10)))
        let days: Int
        if let s = sDate, let e = eDate {
            days = max(0, Int(round(e.timeIntervalSince(s) / 86400.0)) + 1)
        } else {
            days = 0
        }
        let amount: Double
        if period == .today {
            amount = round2((monthly / 30.0) * Double(days))
        } else if prorate && String(joining.prefix(7)) == mk {
            amount = firstMonthRent(monthlyRent: monthly, joiningDate: joining)?.rent ?? monthly
        } else {
            amount = monthly
        }
        return (monthStart, through, days, amount)
    }

    static func vacancyFixedElectricity(
        monthly: Double,
        joining: String,
        todayIso: String = RBFormat.isoDate(),
        period: VacancyBillPeriod
    ) -> (month: String, through: String, days: Int, amount: Double) {
        let charge = vacancyBillCharge(monthly: monthly, joining: joining, prorate: false, todayIso: todayIso, period: period)
        let amount: Double
        if period == .monthEnd {
            let tempBooking = RBBooking(
                buildingId: "", roomId: "", tenantId: "",
                startDate: joining, prorateFirstMonth: true
            )
            amount = bookingElectricity(monthlyAmount: monthly, booking: tempBooking, billMonthKey: String(charge.month.prefix(7)))
        } else {
            amount = charge.days < 28 ? round2((monthly / 30.0) * Double(charge.days)) : monthly
        }
        return (charge.month, charge.through, charge.days, amount)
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
    var alternatePhone: String = ""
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
        alternatePhone: String = "",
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
        self.alternatePhone = alternatePhone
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
final class RBBookingDeposit {
    @Attribute(.unique) var id: String
    var bookingId: String
    var amount: Double
    var paidOn: String
    var method: String = "Cash"
    var createdAt: Int64
    var updatedAt: Int64
    var deletedAt: Int64?

    init(
        id: String = RBFormat.genId("dep"),
        bookingId: String,
        amount: Double,
        paidOn: String = RBFormat.isoDate(),
        method: String = "Cash",
        createdAt: Int64 = RBFormat.nowMs(),
        updatedAt: Int64 = RBFormat.nowMs(),
        deletedAt: Int64? = nil
    ) {
        self.id = id
        self.bookingId = bookingId
        self.amount = amount
        self.paidOn = paidOn
        self.method = method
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
    var finalBillThrough: String = ""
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
        finalBillThrough: String = "",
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
        self.finalBillThrough = finalBillThrough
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
    var alternatePhone: String?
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

struct RBBookingDepositDTO: Codable, Identifiable {
    var id: String
    var bookingId: String
    var amount: Double
    var paidOn: String
    var method: String?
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
    var finalBillThrough: String?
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
    var bookingDeposits: [RBBookingDepositDTO]?
    var meterReadings: [RBMeterReadingDTO]
    var bills: [RBMonthlyBillDTO]
    var payments: [RBPaymentDTO]
    var settings: RBSettingsDTO

    static let empty = RentBookSnapshot(
        buildings: [], rooms: [], tenants: [], bookings: [], bookingDeposits: [],
        meterReadings: [], bills: [], payments: [], settings: .default()
    )

    var isEmpty: Bool {
        buildings.isEmpty && rooms.isEmpty && tenants.isEmpty && bookings.isEmpty && (bookingDeposits ?? []).isEmpty && bills.isEmpty && payments.isEmpty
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

    private static func addMonthsISO(_ iso: String, months: Int) -> String {
        let parts = iso.prefix(10).split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return "9999-12-31" }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let totalZero = (parts[1] - 1) + months
        let targetYear = parts[0] + Int(floor(Double(totalZero) / 12.0))
        let targetMonthZero = ((totalZero % 12) + 12) % 12
        let targetMonth = targetMonthZero + 1
        let maxDay = cal.date(from: DateComponents(year: targetYear, month: targetMonth, day: 1))
            .flatMap { cal.range(of: .day, in: .month, for: $0) }
            .map { $0.upperBound - 1 } ?? 28
        let day = min(parts[2], maxDay)
        return String(format: "%04d-%02d-%02d", targetYear, targetMonth, day)
    }

    /// Generate due monthly fixed-electricity bills matching Lovable `generate_due_bills()` (start_date + n months <= today).
    static func generateDueBills(context: ModelContext, actor: String) {
        let todayIso = RBFormat.isoDate()
        let now = RBFormat.nowMs()

        let bookings = ((try? context.fetch(FetchDescriptor<RBBooking>())) ?? [])
            .filter { $0.deletedAt == nil && $0.status == "Active" && $0.tenantRole == "primary" && $0.electricityMode == "fixed" }
        let rooms = (try? context.fetch(FetchDescriptor<RBRoom>())) ?? []
        let buildings = (try? context.fetch(FetchDescriptor<RBBuilding>())) ?? []
        var bills = (try? context.fetch(FetchDescriptor<RBMonthlyBill>())) ?? []

        var changed = false
        for bk in bookings {
            guard !bk.startDate.isEmpty else { continue }
            guard let room = rooms.first(where: { $0.id == bk.roomId && $0.deletedAt == nil }) else { continue }
            let bld = buildings.first(where: { $0.id == bk.buildingId && $0.deletedAt == nil })

            for n in 1...120 {
                let triggerDate = addMonthsISO(bk.startDate, months: n)
                if triggerDate > todayIso { break }

                let billDateIso = addMonthsISO(bk.startDate, months: n - 1)
                let mk = String(billDateIso.prefix(7))
                let parts = mk.split(separator: "-").compactMap { Int($0) }
                guard parts.count == 2 else { continue }
                let year = parts[0]
                let monthZero = parts[1] - 1

                let exists = bills.contains {
                    $0.deletedAt == nil && $0.roomId == bk.roomId && $0.year == year && $0.month == monthZero
                }
                if exists { continue }

                let rent = RBBilling.bookingRent(monthlyRent: room.rent, booking: bk, billMonthKey: mk)
                let fixedAmt = RBBilling.bookingElectricity(monthlyAmount: bk.fixedElectricityAmount, booking: bk, billMonthKey: mk)
                let maint = bld?.defaultMaintenance ?? 0
                let calc = RBBilling.calcBill(
                    rent: rent, prevReading: 0, currReading: 1, unitRate: fixedAmt,
                    maintenance: maint, fixedElectricity: fixedAmt, discount: 0, meterCharge: 0
                )
                let newBill = RBMonthlyBill(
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
                )
                context.insert(newBill)
                bills.append(newBill)
                changed = true
            }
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

        for bill in bills where bill.deletedAt == nil && bill.roomId == room.id && bill.finalBillThrough.isEmpty {
            guard let bk = bkById[bill.bookingId] else { continue }
            if bill.amountPaid >= bill.totalPayable - 0.005 && bill.totalPayable > 0 { continue }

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
                contactNumber: $0.contactNumber, alternatePhone: $0.alternatePhone, job: $0.job, aadhaarNumber: $0.aadhaarNumber,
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
        let bookingDeposits = ((try? context.fetch(FetchDescriptor<RBBookingDeposit>())) ?? []).map {
            RBBookingDepositDTO(
                id: $0.id, bookingId: $0.bookingId, amount: $0.amount, paidOn: $0.paidOn,
                method: $0.method, createdAt: $0.createdAt, updatedAt: $0.updatedAt, deletedAt: $0.deletedAt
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
                status: $0.status, finalBillThrough: $0.finalBillThrough, createdBy: $0.createdBy, updatedBy: $0.updatedBy,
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
            buildings: buildings, rooms: rooms, tenants: tenants, bookings: bookings, bookingDeposits: bookingDeposits,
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
            bookingDeposits: mergeList(local.bookingDeposits ?? [], remote.bookingDeposits ?? [], id: { $0.id }, ts: { $0.deletedAt ?? $0.updatedAt }),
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
            try? context.delete(model: RBBookingDeposit.self)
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
                contactNumber: t.contactNumber, alternatePhone: t.alternatePhone ?? "", job: t.job ?? "", aadhaarNumber: t.aadhaarNumber,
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
        for dp in snapshot.bookingDeposits ?? [] {
            context.insert(RBBookingDeposit(
                id: dp.id, bookingId: dp.bookingId, amount: dp.amount, paidOn: dp.paidOn,
                method: (dp.method ?? "").isEmpty ? "Cash" : dp.method!,
                createdAt: dp.createdAt, updatedAt: dp.updatedAt, deletedAt: dp.deletedAt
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
                status: bl.status, finalBillThrough: bl.finalBillThrough ?? "", createdBy: bl.createdBy, updatedBy: bl.updatedBy,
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

    private static let lovableSeedJSON: String = ##"{"buildings":[{"id":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","name":"Yadav palace 1 (Tanti)","address":"Tantithaiya","defaultElecRate":10.0,"defaultMaintenance":0.0,"createdBy":"Owner (User 1)","createdAt":1795544938656,"updatedAt":1795544938656,"deletedAt":null},{"id":"f4043d56-1fd0-413a-9730-efa22e79518e","name":"Yadav palace 2","address":"Tantithaiya","defaultElecRate":8.0,"defaultMaintenance":0.0,"createdBy":"Owner (User 1)","createdAt":1795547139278,"updatedAt":1795547139278,"deletedAt":null},{"id":"d7efe8aa-fb7f-4b61-b5d9-cc098cde9709","name":"Yadav residency’s","address":"Jolwa","defaultElecRate":8.0,"defaultMaintenance":0.0,"createdBy":"Owner (User 1)","createdAt":1796132896481,"updatedAt":1796132896481,"deletedAt":null},{"id":"33de6667-13c5-4099-9ba7-ee004e044e66","name":"Shaurya residency","address":"Jolwa","defaultElecRate":8.0,"defaultMaintenance":0.0,"createdBy":"Owner (User 1)","createdAt":1796302270664,"updatedAt":1796302270664,"deletedAt":null},{"id":"8d8e9e96-c14a-4b03-adfa-fbc7dcac527a","name":"Stay pay verify","address":"","defaultElecRate":8.0,"defaultMaintenance":0.0,"createdBy":"Owner (User 1)","createdAt":1796366025194,"updatedAt":1796366025194,"deletedAt":null}],"rooms":[{"id":"418c6da9-cb4e-45a5-98d3-de7bbc321424","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomNumber":"A-1","rent":3500.0,"advanceDeposit":0.0,"electricityRate":8.0,"meterCharge":0.0,"type":"Double","capacity":4,"status":"Available","lastMeterReading":250.0,"createdAt":1795581260399,"updatedAt":1795581260399,"deletedAt":null},{"id":"b467fc42-f140-40be-9b48-0e0d4e129b24","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomNumber":"A-2","rent":3500.0,"advanceDeposit":0.0,"electricityRate":8.0,"meterCharge":0.0,"type":"Double","capacity":4,"status":"Occupied","lastMeterReading":420.0,"createdAt":1795581267017,"updatedAt":1795581267017,"deletedAt":null},{"id":"e9e6cbbf-4da6-4cce-afe1-41cc0df85474","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomNumber":"A-3","rent":3500.0,"advanceDeposit":0.0,"electricityRate":8.0,"meterCharge":0.0,"type":"Double","capacity":4,"status":"Available","lastMeterReading":3280.0,"createdAt":1795581272443,"updatedAt":1795581272443,"deletedAt":null},{"id":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"02","rent":1800.0,"advanceDeposit":5000.0,"electricityRate":8.0,"meterCharge":300.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":150.0,"createdAt":1795600644169,"updatedAt":1795600644169,"deletedAt":null},{"id":"d77506f0-b5ed-4327-9eec-f992741f0df4","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"03","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":50.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":55.0,"createdAt":1795600649164,"updatedAt":1795600649164,"deletedAt":null},{"id":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"04","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":40.0,"createdAt":1795600657243,"updatedAt":1795600657243,"deletedAt":null},{"id":"082843b5-10c2-4c58-9dbe-0be2e070779c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"05","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":36.0,"createdAt":1795600669753,"updatedAt":1795600669753,"deletedAt":null},{"id":"56794cb7-5082-4bef-9f1f-7b0174d2809f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"06","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":453.0,"createdAt":1795600677270,"updatedAt":1795600677270,"deletedAt":null},{"id":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"07","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":23.0,"createdAt":1795600694718,"updatedAt":1795600694718,"deletedAt":null},{"id":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"08","rent":1800.0,"advanceDeposit":3000.0,"electricityRate":12.0,"meterCharge":30.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":80.0,"createdAt":1795600698881,"updatedAt":1795600698881,"deletedAt":null},{"id":"93affdb1-9f9a-4dee-a06f-0daa8824233b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"09","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":25.0,"createdAt":1795600703662,"updatedAt":1795600703662,"deletedAt":null},{"id":"d9a27818-841e-4ca1-b1ca-cb58f641ed7e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"10","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":37.0,"createdAt":1795600719942,"updatedAt":1795600719942,"deletedAt":null},{"id":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"11","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":22.0,"createdAt":1795600723473,"updatedAt":1795600723473,"deletedAt":null},{"id":"c2ca0c9c-b210-429e-af58-9aa2f5fe2499","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"12","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":42.0,"createdAt":1795600727092,"updatedAt":1795600727092,"deletedAt":null},{"id":"f2c73979-40b3-48df-9cef-139172a34818","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"13","rent":1800.0,"advanceDeposit":0.0,"electricityRate":12.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":40.0,"createdAt":1795600730839,"updatedAt":1795600730839,"deletedAt":null},{"id":"1a16a00d-7a38-4d6e-b998-609e96abd02a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"14","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":41.0,"createdAt":1795600738353,"updatedAt":1795600738353,"deletedAt":null},{"id":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"16","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":25.0,"createdAt":1795600746722,"updatedAt":1795600746722,"deletedAt":null},{"id":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"117","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":25.0,"createdAt":1795600767940,"updatedAt":1795600767940,"deletedAt":null},{"id":"b1759037-94cb-4287-b0a7-3de5d99dacd3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"118","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":323.0,"createdAt":1795600775152,"updatedAt":1795600775152,"deletedAt":null},{"id":"3ec3c24a-148a-4f7b-897c-fe37e1e17b1c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"119","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":50.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":40.0,"createdAt":1795600778720,"updatedAt":1795600778720,"deletedAt":null},{"id":"f82eb37e-7557-413c-bc07-dc8332ac309f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"120","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":48.0,"createdAt":1795600782099,"updatedAt":1795600782099,"deletedAt":null},{"id":"d27d954c-28eb-449a-bd0f-26b568455b13","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"121","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":42.0,"createdAt":1795600785511,"updatedAt":1795600785511,"deletedAt":null},{"id":"902b0f2e-e572-4094-ab1d-e78c2b9a16f1","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"122","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":27.0,"createdAt":1795600789002,"updatedAt":1795600789002,"deletedAt":null},{"id":"a7582159-6d8b-4382-9807-23040e959fb9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"123","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":33.0,"createdAt":1795600793894,"updatedAt":1795600793894,"deletedAt":null},{"id":"89b06315-406c-431d-b7b3-9382585b5443","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"124","rent":1800.0,"advanceDeposit":0.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Available","lastMeterReading":34.0,"createdAt":1795600804753,"updatedAt":1795600804753,"deletedAt":null},{"id":"d6381780-69e6-47b6-91d3-142bed6d8916","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"D1","rent":4000.0,"advanceDeposit":0.0,"electricityRate":12.0,"meterCharge":200.0,"type":"Shop","capacity":4,"status":"Occupied","lastMeterReading":60.0,"createdAt":1795605633434,"updatedAt":1795605633434,"deletedAt":null},{"id":"73273e02-1890-4543-845a-caf7e8d3d9d0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"D2","rent":4000.0,"advanceDeposit":5000.0,"electricityRate":10.0,"meterCharge":0.0,"type":"Shop","capacity":4,"status":"Available","lastMeterReading":30.0,"createdAt":1795857337659,"updatedAt":1795857337659,"deletedAt":null},{"id":"67ebd39f-fd17-477f-b9ac-2eef9fa3c9ff","buildingId":"8d8e9e96-c14a-4b03-adfa-fbc7dcac527a","roomNumber":"Pay test","rent":3000.0,"advanceDeposit":0.0,"electricityRate":8.0,"meterCharge":0.0,"type":"Single","capacity":3,"status":"Occupied","lastMeterReading":0.0,"createdAt":1796366025650,"updatedAt":1796366025650,"deletedAt":null},{"id":"d0448a3e-8634-47c0-b8bb-54d6865bf4ed","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomNumber":"D3","rent":3500.0,"advanceDeposit":10000.0,"electricityRate":12.0,"meterCharge":200.0,"type":"Shop","capacity":4,"status":"Available","lastMeterReading":0.0,"createdAt":1796628598842,"updatedAt":1796628598842,"deletedAt":null}],"tenants":[{"id":"15524058-6abc-4c3b-8740-42c2cf6f4e02","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Anil","contactNumber":"9328273285","alternatePhone":"","job":"Kalory","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796828667389,"updatedAt":1796828667389,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"1c4167ba-0057-4dab-ba64-5232ef762810","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Ranjay Mahto","contactNumber":"7990577594","alternatePhone":"","job":"Raghunandan","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796807560055,"updatedAt":1796807560055,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"f81a7731-9a32-49fa-b88b-5c36c5f8f485","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Abhishek paswan","contactNumber":"7079212023","alternatePhone":"","job":"Don giri","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796450123166,"updatedAt":1796450123166,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"23328564-58e9-4a1b-accd-7574477722bd","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Rajeev","contactNumber":"8155917135","alternatePhone":"","job":"Don giri","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796450075162,"updatedAt":1796450075162,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"c9cab94f-7afd-4a43-96d2-5f0ba75f59ae","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Nikhil","contactNumber":"9632587041","alternatePhone":"","job":"Don giri","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796449996250,"updatedAt":1796449996250,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"50d8cc17-7a22-4674-9354-99031ab5c317","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Devesh","contactNumber":"9632536985","alternatePhone":"","job":"KIPL","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796403648511,"updatedAt":1796403648511,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"f1393637-2340-4a9d-bb2d-150b5e41ed53","buildingId":"8d8e9e96-c14a-4b03-adfa-fbc7dcac527a","fullName":"Stay pay tenant","contactNumber":"0000000000","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796366025431,"updatedAt":1796366025431,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"9b1abfa5-dc82-473c-a882-94fd761be4ca","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Rahul","contactNumber":"9632584702","alternatePhone":"9632154870","job":"Politician","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796323416817,"updatedAt":1796323416817,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"df1b21cd-ef5e-44b4-ac3b-2137fd72c8c5","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","fullName":"Ramvisarjan saket","contactNumber":"9662113335","alternatePhone":"","job":"Kipl","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796024009328,"updatedAt":1796024009328,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"337315c0-50cd-4e33-8753-6c110be5227c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Ravi thakur","contactNumber":"8871450693","alternatePhone":"","job":"Kipl","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023967134,"updatedAt":1796023967134,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"9d49272c-483f-450e-894e-de2584a3ec9b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Amar","contactNumber":"6127536980","alternatePhone":"","job":"Kipl loading","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023912779,"updatedAt":1796023912779,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"7a4fd971-8f6c-446a-9d23-22be97a14cf1","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Hari","contactNumber":"9328168811","alternatePhone":"","job":"Kipl loading","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023871438,"updatedAt":1796023871438,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"8834f7a5-aa26-4f23-8b66-8fdf429f8802","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Rajlal Saket","contactNumber":"9644046836","alternatePhone":"","job":"Cement Driver","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023796761,"updatedAt":1796023796761,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"5da028a2-7d07-42b0-8bdc-07e4ebf443f5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Ratnesh shukla","contactNumber":"9638259625","alternatePhone":"","job":"Kipl","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023716861,"updatedAt":1796023716861,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"cbd03b27-4981-422d-a553-723535091131","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Suresh kumar","contactNumber":"9483692571","alternatePhone":"","job":"Shopkeeper","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023645828,"updatedAt":1796023645828,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"5eff7d1a-5887-4b11-a5bd-d5d48354e058","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Avneesh Kumar","contactNumber":"9558082329","alternatePhone":"","job":"Kipl","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023571472,"updatedAt":1796023571472,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Sushil kumar","contactNumber":"6397235537","alternatePhone":"","job":"KIPL","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023519455,"updatedAt":1796023519455,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"00f58fb4-6ece-4f4f-8fc9-5e14062e8b3a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Dharmendra kumar","contactNumber":"9664503582","alternatePhone":"","job":"Kipl","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023477967,"updatedAt":1796023477967,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"7a6cadce-ca07-4c87-8428-25c205766db3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Savi vidhwakarma","contactNumber":"7024790285","alternatePhone":"","job":"KIPL","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023432301,"updatedAt":1796023432301,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"68753149-23fd-46c7-ad91-49e2e279f2d8","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Vijay","contactNumber":"6358220781","alternatePhone":"","job":"KIPL","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023370255,"updatedAt":1796023370255,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"370c7cb3-8f72-4754-9587-054120185f96","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Suneel","contactNumber":"9691414230","alternatePhone":"","job":"KIPL","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023329499,"updatedAt":1796023329499,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"8fd03c59-5717-4228-a183-97012abdb0ea","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Anil kumar","contactNumber":"9328273285","alternatePhone":"","job":"Murlidhar mills","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1796023224319,"updatedAt":1796023224319,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"0ddd397d-f387-4eea-b96a-3ebfe3e1b74d","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"ZZ NoBtn Tenant","contactNumber":"9000000001","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795962309277,"updatedAt":1795962309277,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"1c7cc97b-4a04-4be5-ac19-5537c06f854f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"ZZ Temp Tenant","contactNumber":"9000000000","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795962072158,"updatedAt":1795962072158,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"9fd63851-cb59-4e8f-b138-49caa44828d8","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"ZZ Temp Tenant","contactNumber":"9000000000","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795962057623,"updatedAt":1795962057623,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"5ff3556e-a756-40af-9754-1706cb658d43","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"kumar sangakara","contactNumber":"9098867472","alternatePhone":"","job":"cricketer","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795942349810,"updatedAt":1795942349810,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"30ca675e-bfd2-4769-b41a-6ace8e12d438","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Pankaj paswan","contactNumber":"9316439384","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932684387,"updatedAt":1795932684387,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"7a555d3d-9241-4ed1-afeb-d85661dbbfa4","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Kuldeep","contactNumber":"9555964693","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932648251,"updatedAt":1795932648251,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Hemant kumar","contactNumber":"7880484011","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932610550,"updatedAt":1795932610550,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"c5a679bb-9474-49a4-b8ad-5573dc06f118","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Shyam babu","contactNumber":"9632589632","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932564995,"updatedAt":1795932564995,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Jitendra kumar","contactNumber":"7028836643","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932500480,"updatedAt":1795932500480,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"79a928f0-12f7-442c-9279-83502f4df1f2","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Neeraj","contactNumber":"8979080535","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795932458970,"updatedAt":1795932458970,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"175ef4f9-ac21-48e7-9c1f-92e6af6b3c09","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Yatrik","contactNumber":"3692581369","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795871184046,"updatedAt":1795871184046,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"25828895-3be6-4a05-af66-d7d747f161ea","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Nikhil","contactNumber":"2583691470","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795871152242,"updatedAt":1795871152242,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Aadhaar Flow Test","contactNumber":"9876543210","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795850889227,"updatedAt":1795850889227,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"401c42d9-6cff-4237-abd3-40e70337d4d0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Aadhaar Flow Test","contactNumber":"9876543210","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795850866570,"updatedAt":1795850866570,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"b9b840b5-e080-45f6-8aa0-f85bce809f4a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Avinash","contactNumber":"3691245780","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795795322219,"updatedAt":1795795322219,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"b3665480-00b8-41f0-a7e4-7b90ed17302c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Pappu","contactNumber":"1234567890","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795610521160,"updatedAt":1795610521160,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"fcc0f6b1-f97b-49e3-8361-fbb1582f155f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Chahan","contactNumber":"9825369853","alternatePhone":"","job":"","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795605689145,"updatedAt":1795605689145,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null},{"id":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","fullName":"Ajeet","contactNumber":"9557025053","alternatePhone":"","job":"Pani puri seller","aadhaarNumber":"","createdBy":"Owner (User 1)","createdAt":1795600917926,"updatedAt":1795600917926,"photoBase64":"","aadhaarImgBase64":"","aadhaarBackBase64":"","deletedAt":null}],"bookings":[{"id":"eae41276-4645-4372-82a0-6e839579e55a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"902b0f2e-e572-4094-ab1d-e78c2b9a16f1","tenantId":"15524058-6abc-4c3b-8740-42c2cf6f4e02","startDate":"2026-12-10","advanceDeposit":1000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796928381327,"updatedAt":1796928381327,"deletedAt":null},{"id":"e4a1b978-11b5-4058-815e-7f9ac4b1a211","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"902b0f2e-e572-4094-ab1d-e78c2b9a16f1","tenantId":"68753149-23fd-46c7-ad91-49e2e279f2d8","startDate":"2026-12-10","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796928381327,"updatedAt":1796928381327,"deletedAt":null},{"id":"f2ff57c8-7682-4f2b-bbbd-e74fe425c659","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomId":"b467fc42-f140-40be-9b48-0e0d4e129b24","tenantId":"df1b21cd-ef5e-44b4-ac3b-2137fd72c8c5","startDate":"2026-11-06","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":1000.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796629902136,"updatedAt":1796629902136,"deletedAt":null},{"id":"e56aa2b3-3f17-4dc1-8012-7a47f6cfb8dc","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"50d8cc17-7a22-4674-9354-99031ab5c317","startDate":"2026-12-06","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796543506173,"updatedAt":1796543506173,"deletedAt":null},{"id":"71951386-6889-485b-9831-5ec927e2bb8a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"b9b840b5-e080-45f6-8aa0-f85bce809f4a","startDate":"2026-12-06","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-06","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796543506173,"updatedAt":1796543506173,"deletedAt":null},{"id":"329722e9-41fc-43c7-953d-b607e64f513c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b1759037-94cb-4287-b0a7-3de5d99dacd3","tenantId":"f81a7731-9a32-49fa-b88b-5c36c5f8f485","startDate":"2026-12-05","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796497691814,"updatedAt":1796497691814,"deletedAt":null},{"id":"6803d562-8e61-40e5-a9ea-b84bf041d577","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","tenantId":"c9cab94f-7afd-4a43-96d2-5f0ba75f59ae","startDate":"2026-12-05","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":500.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796486022984,"updatedAt":1796486022984,"deletedAt":null},{"id":"d27c52c0-1acf-4b78-aaf5-61dc20d92f7b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"00f58fb4-6ece-4f4f-8fc9-5e14062e8b3a","startDate":"2026-12-05","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":600.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796465057378,"updatedAt":1796465057378,"deletedAt":null},{"id":"39bdbd3c-2b89-45d0-8ef2-4c52b0f5c6fd","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"1a16a00d-7a38-4d6e-b998-609e96abd02a","tenantId":"23328564-58e9-4a1b-accd-7574477722bd","startDate":"2026-11-25","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":400.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796451658668,"updatedAt":1796451658668,"deletedAt":null},{"id":"c4538acd-c0b0-4197-acfb-7131fc730e13","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","tenantId":"25828895-3be6-4a05-af66-d7d747f161ea","startDate":"2026-12-05","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796450671308,"updatedAt":1796450671308,"deletedAt":null},{"id":"ce585d7e-f576-4508-a974-93808818ff73","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","startDate":"2026-12-04","advanceDeposit":3000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796405662066,"updatedAt":1796405662066,"deletedAt":null},{"id":"c1f52b69-b1c4-4e5e-a27d-a5f59bdc5c9d","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","startDate":"2026-12-04","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796366476606,"updatedAt":1796366476606,"deletedAt":null},{"id":"0167df44-c718-484c-986b-83ee0b3031a5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"9d49272c-483f-450e-894e-de2584a3ec9b","startDate":"2026-12-04","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796366470378,"updatedAt":1796366470378,"deletedAt":null},{"id":"4c2e3754-36c3-4cf3-bd7f-91b1a1c6486b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"c5a679bb-9474-49a4-b8ad-5573dc06f118","startDate":"2026-12-04","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796366452994,"updatedAt":1796366452994,"deletedAt":null},{"id":"e2dbb267-e8a0-48cf-a710-e701451a6a24","buildingId":"8d8e9e96-c14a-4b03-adfa-fbc7dcac527a","roomId":"67ebd39f-fd17-477f-b9ac-2eef9fa3c9ff","tenantId":"f1393637-2340-4a9d-bb2d-150b5e41ed53","startDate":"2026-10-01","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796366025870,"updatedAt":1796366025870,"deletedAt":null},{"id":"abbb5fd4-56ff-4a5a-a5bb-adf285dafcd0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","tenantId":"fcc0f6b1-f97b-49e3-8361-fbb1582f155f","startDate":"2026-12-03","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-03","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796324049309,"updatedAt":1796324049309,"deletedAt":null},{"id":"906a2077-a107-45ac-a611-42d144e861ce","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","startDate":"2026-12-03","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-03","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796324049091,"updatedAt":1796324049091,"deletedAt":null},{"id":"9eec7bdb-6c7e-40b0-9926-74a307a92cb9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","startDate":"2026-12-03","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-03","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796324048955,"updatedAt":1796324048955,"deletedAt":null},{"id":"8ae32b3e-1887-4c0d-b19b-4ff87f087020","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","tenantId":"9b1abfa5-dc82-473c-a882-94fd761be4ca","startDate":"2026-12-03","advanceDeposit":1000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796323457827,"updatedAt":1796323457827,"deletedAt":null},{"id":"f2198865-7d3e-4e1a-aec4-b8de3c919b0d","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","startDate":"2026-11-30","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-02","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796029954160,"updatedAt":1796029954160,"deletedAt":null},{"id":"c54043f4-e219-4ec2-ad02-ad1ff92a7971","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d6381780-69e6-47b6-91d3-142bed6d8916","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","startDate":"2026-11-08","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024347595,"updatedAt":1796024347595,"deletedAt":null},{"id":"32690a94-fbed-4945-8075-d494aa457040","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","startDate":"2026-10-15","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024328351,"updatedAt":1796024328351,"deletedAt":null},{"id":"4e4710e1-d6d4-408f-aa72-0ed18266217a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b1759037-94cb-4287-b0a7-3de5d99dacd3","tenantId":"79a928f0-12f7-442c-9279-83502f4df1f2","startDate":"2026-11-20","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024296343,"updatedAt":1796024296343,"deletedAt":null},{"id":"0cb12abb-1d49-4454-96f6-d5bb0e34ad10","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b1759037-94cb-4287-b0a7-3de5d99dacd3","tenantId":"7a555d3d-9241-4ed1-afeb-d85661dbbfa4","startDate":"2026-11-20","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":600.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024296134,"updatedAt":1796024296134,"deletedAt":null},{"id":"41a25b0d-3d5e-4bbe-b07d-f36199c54e19","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"30ca675e-bfd2-4769-b41a-6ace8e12d438","startDate":"2026-11-17","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-04","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796024263771,"updatedAt":1796024263771,"deletedAt":null},{"id":"7b4901be-d36e-46e9-b889-20271f10b71e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","startDate":"2026-11-17","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-04","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796024263578,"updatedAt":1796024263578,"deletedAt":null},{"id":"d4965d13-ee6c-43d6-aba7-5d14b8e0329c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","tenantId":"0ddd397d-f387-4eea-b96a-3ebfe3e1b74d","startDate":"2026-11-01","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024247997,"updatedAt":1796024247997,"deletedAt":null},{"id":"54acf79c-d7be-46d2-ade7-5d69bbe8b8fa","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","tenantId":"370c7cb3-8f72-4754-9587-054120185f96","startDate":"2026-11-01","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":300.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024247809,"updatedAt":1796024247809,"deletedAt":null},{"id":"a0da9d4c-54dc-49a8-86f0-462e70a27c51","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"a7582159-6d8b-4382-9807-23040e959fb9","tenantId":"7a6cadce-ca07-4c87-8428-25c205766db3","startDate":"2026-11-17","advanceDeposit":2000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024216631,"updatedAt":1796024216631,"deletedAt":null},{"id":"19e5f53a-2ee2-4951-b1bd-c7e42c3f5238","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"00f58fb4-6ece-4f4f-8fc9-5e14062e8b3a","startDate":"2026-10-22","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-30","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796024199383,"updatedAt":1796024199383,"deletedAt":null},{"id":"dbdaf91d-d3cb-4dfc-811d-ecca57014efe","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","startDate":"2026-10-22","advanceDeposit":1500.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-30","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796024199074,"updatedAt":1796024199074,"deletedAt":null},{"id":"54f5e986-c459-4d19-9975-023003a2c452","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","tenantId":"8fd03c59-5717-4228-a183-97012abdb0ea","startDate":"2026-10-08","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024146446,"updatedAt":1796024146446,"deletedAt":null},{"id":"2dde579b-61c3-45db-b319-e4f1c92faea0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","tenantId":"5eff7d1a-5887-4b11-a5bd-d5d48354e058","startDate":"2026-10-08","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024146146,"updatedAt":1796024146146,"deletedAt":null},{"id":"ae5e1d14-9a06-4bec-8a8b-f872a57fefef","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","tenantId":"5da028a2-7d07-42b0-8bdc-07e4ebf443f5","startDate":"2026-10-08","advanceDeposit":2000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024145853,"updatedAt":1796024145853,"deletedAt":null},{"id":"16e4e7ab-810d-44bb-8d32-32a73519a995","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"68753149-23fd-46c7-ad91-49e2e279f2d8","startDate":"2026-11-12","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-06","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796024100297,"updatedAt":1796024100297,"deletedAt":null},{"id":"608c9ee1-2c77-4ed9-aa89-17c4363a6042","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"cbd03b27-4981-422d-a553-723535091131","startDate":"2026-11-12","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024100064,"updatedAt":1796024100064,"deletedAt":null},{"id":"5f70afe1-1764-4761-b200-158c7d965dec","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"8834f7a5-aa26-4f23-8b66-8fdf429f8802","startDate":"2026-11-12","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024099824,"updatedAt":1796024099824,"deletedAt":null},{"id":"e26451b6-bde7-423f-ae0e-020b2f82a975","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","tenantId":"7a4fd971-8f6c-446a-9d23-22be97a14cf1","startDate":"2026-11-30","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024078560,"updatedAt":1796024078560,"deletedAt":null},{"id":"af60fdfa-4698-4482-adbd-2e50f4f51812","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","tenantId":"337315c0-50cd-4e33-8753-6c110be5227c","startDate":"2026-11-30","advanceDeposit":1000.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":400.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1796024078365,"updatedAt":1796024078365,"deletedAt":null},{"id":"ff8e4d61-7adf-4547-9816-92e9253451a0","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"9d49272c-483f-450e-894e-de2584a3ec9b","startDate":"2026-11-01","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-04","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796024057850,"updatedAt":1796024057850,"deletedAt":null},{"id":"81f43cda-097a-49ad-9544-132b65df1521","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"df1b21cd-ef5e-44b4-ac3b-2137fd72c8c5","startDate":"2026-11-01","advanceDeposit":2000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-04","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796024057642,"updatedAt":1796024057642,"deletedAt":null},{"id":"6e2698a0-0d13-439e-8555-6788d06a9ea2","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","startDate":"2026-11-30","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":500.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-09","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1796017843193,"updatedAt":1796017843193,"deletedAt":null},{"id":"2aafb34a-29bc-4e4e-aac1-9f3f0cec0fcf","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795965960097,"updatedAt":1795965960097,"deletedAt":null},{"id":"3301e5fb-a4e8-4038-8f88-6eefe4e6212f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"30ca675e-bfd2-4769-b41a-6ace8e12d438","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795965959930,"updatedAt":1795965959930,"deletedAt":null},{"id":"6f243087-f922-4c62-8ad6-077326206267","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"0ddd397d-f387-4eea-b96a-3ebfe3e1b74d","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795965959681,"updatedAt":1795965959681,"deletedAt":null},{"id":"a7a5f782-716a-41e2-811b-6fa79bc7d165","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","tenantId":"175ef4f9-ac21-48e7-9c1f-92e6af6b3c09","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1795965666393,"updatedAt":1795965666393,"deletedAt":null},{"id":"e040f4c9-1142-4caf-8e53-215e1b5e3256","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","tenantId":"1c7cc97b-4a04-4be5-ac19-5537c06f854f","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1795965666107,"updatedAt":1795965666107,"deletedAt":null},{"id":"e8a92775-b849-4c55-860b-1778b08111da","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","tenantId":"9fd63851-cb59-4e8f-b138-49caa44828d8","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":700.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Active","moveOutDate":"","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"","createdAt":1795965665932,"updatedAt":1795965665932,"deletedAt":null},{"id":"fedbb3c7-a107-414a-8eb3-3953000d67e5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":true,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795959014464,"updatedAt":1795959014464,"deletedAt":null},{"id":"7a3eac8c-f2dc-47da-bddb-98efe06f7b5c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955791309,"updatedAt":1795955791309,"deletedAt":null},{"id":"197c8b24-5717-4f37-8be5-52402bfaab73","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955791132,"updatedAt":1795955791132,"deletedAt":null},{"id":"3d487e8e-ff86-4bf6-b7e5-fa0b18426bb4","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","tenantId":"79a928f0-12f7-442c-9279-83502f4df1f2","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955790961,"updatedAt":1795955790961,"deletedAt":null},{"id":"c0fbd4ab-caa0-40f0-9ba7-c904a9beaf48","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","tenantId":"b9b840b5-e080-45f6-8aa0-f85bce809f4a","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-02","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955585227,"updatedAt":1795955585227,"deletedAt":null},{"id":"696dade3-4e8c-4b29-ae06-59269de68224","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","tenantId":"c5a679bb-9474-49a4-b8ad-5573dc06f118","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-02","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955585046,"updatedAt":1795955585046,"deletedAt":null},{"id":"646f53a8-c851-42eb-ab60-75fbd185bfa3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-12-02","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955584835,"updatedAt":1795955584835,"deletedAt":null},{"id":"9122f985-a7ab-4cac-b78c-e04f817fb461","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"7a555d3d-9241-4ed1-afeb-d85661dbbfa4","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795955189750,"updatedAt":1795955189750,"deletedAt":null},{"id":"969e2619-d351-4533-9440-3227356123fc","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"30ca675e-bfd2-4769-b41a-6ace8e12d438","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795944323324,"updatedAt":1795944323324,"deletedAt":null},{"id":"b18a1960-01f6-4b62-a0e6-236a19c8d10b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","startDate":"2026-11-29","advanceDeposit":1000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795944323145,"updatedAt":1795944323145,"deletedAt":null},{"id":"f3c677d4-ed7d-4662-aeb9-40a24452fbe2","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"175ef4f9-ac21-48e7-9c1f-92e6af6b3c09","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795942269869,"updatedAt":1795942269869,"deletedAt":null},{"id":"7ba0ff8a-3315-45c0-865b-8d56fe7315d6","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795942269753,"updatedAt":1795942269753,"deletedAt":null},{"id":"cb1553a5-e95a-4797-9082-6cb652cdc6ab","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c2ca0c9c-b210-429e-af58-9aa2f5fe2499","tenantId":"c5a679bb-9474-49a4-b8ad-5573dc06f118","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795935300717,"updatedAt":1795935300717,"deletedAt":null},{"id":"392f0beb-4958-42dd-9d2f-63098aa04525","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c2ca0c9c-b210-429e-af58-9aa2f5fe2499","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795935300494,"updatedAt":1795935300494,"deletedAt":null},{"id":"82cf4abc-f5b3-4eb3-b1e2-8b8bbd8fc89c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"79a928f0-12f7-442c-9279-83502f4df1f2","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795934954353,"updatedAt":1795934954353,"deletedAt":null},{"id":"1bb4fb29-6750-40f8-89e0-be82fe18acee","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"7a555d3d-9241-4ed1-afeb-d85661dbbfa4","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795934954193,"updatedAt":1795934954193,"deletedAt":null},{"id":"6c791e01-7db1-49ae-863a-87b173f54166","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"30ca675e-bfd2-4769-b41a-6ace8e12d438","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795934954003,"updatedAt":1795934954003,"deletedAt":null},{"id":"f35820d4-0373-493b-a585-80ba51fe4bde","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795932133166,"updatedAt":1795932133166,"deletedAt":null},{"id":"f0b39ce4-bd7a-4398-8913-136955eb61a8","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","tenantId":"fcc0f6b1-f97b-49e3-8361-fbb1582f155f","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"roommate","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795932132846,"updatedAt":1795932132846,"deletedAt":null},{"id":"63728463-c030-4a4c-a3be-3c94adaa0516","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","tenantId":"401c42d9-6cff-4237-abd3-40e70337d4d0","startDate":"2026-11-29","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795932132627,"updatedAt":1795932132627,"deletedAt":null},{"id":"38044f80-9041-4584-97df-b1120605c3ba","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c2ca0c9c-b210-429e-af58-9aa2f5fe2499","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","startDate":"2026-11-29","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795931787432,"updatedAt":1795931787432,"deletedAt":null},{"id":"84c7516a-59f5-4c8a-8f05-ce621583dcef","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomId":"e9e6cbbf-4da6-4cce-afe1-41cc0df85474","tenantId":"25828895-3be6-4a05-af66-d7d747f161ea","startDate":"2026-11-29","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795930628285,"updatedAt":1795930628285,"deletedAt":null},{"id":"6060fb4a-55b8-4f85-8788-8c81238e401f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","startDate":"2026-11-28","advanceDeposit":500.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795881972468,"updatedAt":1795881972468,"deletedAt":null},{"id":"87949d78-30c6-446f-9294-1991db293049","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"3ec3c24a-148a-4f7b-897c-fe37e1e17b1c","tenantId":"401c42d9-6cff-4237-abd3-40e70337d4d0","startDate":"2026-11-19","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-28","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795870190526,"updatedAt":1795870190526,"deletedAt":null},{"id":"9bf1e042-68ee-4b2f-b179-bf3ede752f3e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","startDate":"2026-11-28","advanceDeposit":6000.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":500.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795856808499,"updatedAt":1795856808499,"deletedAt":null},{"id":"208e1f4b-4498-4a7b-8776-0b847161ec86","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d9a27818-841e-4ca1-b1ca-cb58f641ed7e","tenantId":"b9b840b5-e080-45f6-8aa0-f85bce809f4a","startDate":"2026-10-28","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"fixed","fixedElectricityAmount":800.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-29","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795856681773,"updatedAt":1795856681773,"deletedAt":null},{"id":"24a2fca8-b8b5-477b-a5c3-73a6c49473de","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","tenantId":"b9b840b5-e080-45f6-8aa0-f85bce809f4a","startDate":"2026-11-26","advanceDeposit":500.0,"tenantRole":"roommate","electricityMode":"fixed","fixedElectricityAmount":500.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-28","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795851816497,"updatedAt":1795851816497,"deletedAt":null},{"id":"f85f30ee-da05-4f82-9257-0f85efb81fe9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","startDate":"2026-11-25","advanceDeposit":0.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-28","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795610614740,"updatedAt":1795610614740,"deletedAt":null},{"id":"3a425304-33c9-4475-84c3-d0a14e5c0c8f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d6381780-69e6-47b6-91d3-142bed6d8916","tenantId":"fcc0f6b1-f97b-49e3-8361-fbb1582f155f","startDate":"2026-11-25","advanceDeposit":5000.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-28","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795605713384,"updatedAt":1795605713384,"deletedAt":null},{"id":"fa18d4e5-73cd-4429-9c25-ee042507aa26","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","startDate":"2026-11-25","advanceDeposit":500.0,"tenantRole":"primary","electricityMode":"meter","fixedElectricityAmount":0.0,"prorateFirstMonth":false,"refName":"","refContact":"","notes":"","status":"Ended","moveOutDate":"2026-11-28","vacateNotes":"","createdBy":"Owner (User 1)","vacatedBy":"Owner (User 1)","createdAt":1795600980467,"updatedAt":1795600980467,"deletedAt":null}],"bookingDeposits":[{"id":"ed89958a-31c0-4587-9576-ac4f372c2763","bookingId":"5f70afe1-1764-4761-b200-158c7d965dec","amount":500.0,"paidOn":"2026-12-10","method":"UPI","createdAt":1796982772071,"updatedAt":1796982772071,"deletedAt":null},{"id":"4ff28466-655e-471d-b843-07c56451ba75","bookingId":"eae41276-4645-4372-82a0-6e839579e55a","amount":500.0,"paidOn":"2026-12-10","method":"UPI","createdAt":1796928446072,"updatedAt":1796928446072,"deletedAt":null},{"id":"f7e6d7aa-d9cc-4a3b-a5fb-6c97536a0789","bookingId":"8ae32b3e-1887-4c0d-b19b-4ff87f087020","amount":500.0,"paidOn":"2026-12-09","method":"Cash","createdAt":1796920361481,"updatedAt":1796920361481,"deletedAt":null},{"id":"fede2068-b1dd-4744-9c55-14e0220e25ae","bookingId":"0cb12abb-1d49-4454-96f6-d5bb0e34ad10","amount":1000.0,"paidOn":"2026-12-05","method":"Cash","createdAt":1796497703108,"updatedAt":1796497703108,"deletedAt":null},{"id":"8594f915-b09a-46de-bf92-058c3f01be4b","bookingId":"5f70afe1-1764-4761-b200-158c7d965dec","amount":1500.0,"paidOn":"2026-12-05","method":"Cash","createdAt":1796463688366,"updatedAt":1796463688366,"deletedAt":null},{"id":"c8a25845-01b4-4669-bdaa-31401f5cd411","bookingId":"af60fdfa-4698-4482-adbd-2e50f4f51812","amount":500.0,"paidOn":"2026-12-05","method":"Cash","createdAt":1796463379228,"updatedAt":1796463379228,"deletedAt":null},{"id":"43b9bf51-1fbb-4ef1-a5f3-192384b8476b","bookingId":"32690a94-fbed-4945-8075-d494aa457040","amount":500.0,"paidOn":"2026-12-05","method":"Cash","createdAt":1796448219245,"updatedAt":1796448219245,"deletedAt":null},{"id":"d27852ac-f186-4186-ae81-aad7c719fb95","bookingId":"5f70afe1-1764-4761-b200-158c7d965dec","amount":500.0,"paidOn":"2026-12-04","method":"Cash","createdAt":1796407596171,"updatedAt":1796407596171,"deletedAt":null}],"meterReadings":[{"id":"459600ff-3fb9-4d7b-acf6-1434f3c2adeb","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","monthKey":"2026-12","readingDate":"2026-12-09","prevReading":13.0,"currReading":25.0,"unitsUsed":12.0,"savedBy":"Owner (User 1)","createdAt":1796800102206,"updatedAt":1796800102206,"deletedAt":null},{"id":"4d7cedc3-2e30-4050-bcc0-df6cf7ed212c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","monthKey":"2026-12","readingDate":"2026-12-05","prevReading":35.0,"currReading":40.0,"unitsUsed":5.0,"savedBy":"Owner (User 1)","createdAt":1796450209925,"updatedAt":1796450209925,"deletedAt":null},{"id":"a34f76a0-4854-491d-ba58-8f7a6017ad12","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","monthKey":"2026-12","readingDate":"2026-12-04","prevReading":25.0,"currReading":150.0,"unitsUsed":125.0,"savedBy":"Owner (User 1)","createdAt":1796366243859,"updatedAt":1796366243859,"deletedAt":null},{"id":"9a14060c-ee9a-49bc-a6d0-586156c8f810","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","monthKey":"2026-12","readingDate":"2026-12-03","prevReading":16.0,"currReading":25.0,"unitsUsed":9.0,"savedBy":"Owner (User 1)","createdAt":1796324084817,"updatedAt":1796324084817,"deletedAt":null},{"id":"5e5bc85d-5590-4265-98b4-d3849da66d64","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","monthKey":"2026-12","readingDate":"2026-12-02","prevReading":45.0,"currReading":453.0,"unitsUsed":408.0,"savedBy":"Owner (User 1)","createdAt":1796231120955,"updatedAt":1796231120955,"deletedAt":null},{"id":"d92d1fd9-9a3e-427d-b27a-613d8326fd38","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","monthKey":"2026-12","readingDate":"2026-12-02","prevReading":56.0,"currReading":80.0,"unitsUsed":24.0,"savedBy":"Owner (User 1)","createdAt":1796198648582,"updatedAt":1796198648582,"deletedAt":null},{"id":"403845f9-4d9f-4bc1-b35c-334d9bafc8f3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b1759037-94cb-4287-b0a7-3de5d99dacd3","monthKey":"2026-12","readingDate":"2026-12-02","prevReading":250.0,"currReading":323.0,"unitsUsed":73.0,"savedBy":"Owner (User 1)","createdAt":1796196962657,"updatedAt":1796230422794,"deletedAt":null},{"id":"5dfd0c3f-cb75-48f0-a157-a5f4bf18cbc5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","monthKey":"2026-12","readingDate":"2026-12-02","prevReading":31.0,"currReading":48.0,"unitsUsed":17.0,"savedBy":"Owner (User 1)","createdAt":1796196504273,"updatedAt":1796196504273,"deletedAt":null},{"id":"441b75af-9ed1-4a57-9f86-ee024719a9f3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","monthKey":"2026-12","readingDate":"2026-12-04","prevReading":29.0,"currReading":40.0,"unitsUsed":11.0,"savedBy":"Owner (User 1)","createdAt":1796139345277,"updatedAt":1796405579857,"deletedAt":null},{"id":"281450d3-2d10-4e52-8c4d-4405de178fc6","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","monthKey":"2026-12","readingDate":"2026-12-09","prevReading":46.0,"currReading":55.0,"unitsUsed":9.0,"savedBy":"Owner (User 1)","createdAt":1796139289594,"updatedAt":1796798642263,"deletedAt":null},{"id":"17a1f537-fc4a-4b45-ac28-7ae14c536a4e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"a7582159-6d8b-4382-9807-23040e959fb9","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":33.0,"unitsUsed":33.0,"savedBy":"Owner (User 1)","createdAt":1796024530112,"updatedAt":1796024530112,"deletedAt":null},{"id":"a64d57a3-a392-4266-b3fa-9e6f6bfaabe4","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"902b0f2e-e572-4094-ab1d-e78c2b9a16f1","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":27.0,"unitsUsed":27.0,"savedBy":"Owner (User 1)","createdAt":1796024521457,"updatedAt":1796024521457,"deletedAt":null},{"id":"05c8a01b-c944-4b6c-b7d3-1b6f08927dc7","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d27d954c-28eb-449a-bd0f-26b568455b13","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":42.0,"unitsUsed":42.0,"savedBy":"Owner (User 1)","createdAt":1796024515964,"updatedAt":1796024515964,"deletedAt":null},{"id":"9bdcca81-5925-4d64-b5b4-1104ea8946e9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":31.0,"unitsUsed":31.0,"savedBy":"Owner (User 1)","createdAt":1796024511149,"updatedAt":1796024511149,"deletedAt":null},{"id":"b2ec98c7-3f71-4d60-aae5-fc3cbb9ba760","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b1759037-94cb-4287-b0a7-3de5d99dacd3","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":250.0,"unitsUsed":250.0,"savedBy":"Owner (User 1)","createdAt":1796024497131,"updatedAt":1796024497131,"deletedAt":null},{"id":"6504e198-d21f-4b5f-8c3c-e20b96f70d2e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":16.0,"unitsUsed":16.0,"savedBy":"Owner (User 1)","createdAt":1796024493165,"updatedAt":1796024493165,"deletedAt":null},{"id":"0f23b022-c77f-49c4-aa3b-33ff4427ae59","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"1a16a00d-7a38-4d6e-b998-609e96abd02a","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":41.0,"unitsUsed":41.0,"savedBy":"Owner (User 1)","createdAt":1796024462592,"updatedAt":1796024462592,"deletedAt":null},{"id":"34787d9f-167e-4a9b-b73f-38d89490c4e4","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":29.0,"unitsUsed":29.0,"savedBy":"Owner (User 1)","createdAt":1796024457283,"updatedAt":1796024457283,"deletedAt":null},{"id":"7173372f-14a7-4690-99b9-b7afc21c96c3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c2ca0c9c-b210-429e-af58-9aa2f5fe2499","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":42.0,"unitsUsed":42.0,"savedBy":"Owner (User 1)","createdAt":1796024453385,"updatedAt":1796024453385,"deletedAt":null},{"id":"6d899644-b742-48bc-bf02-b9957e323595","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":22.0,"unitsUsed":22.0,"savedBy":"Owner (User 1)","createdAt":1796024446934,"updatedAt":1796024446934,"deletedAt":null},{"id":"27881d15-387c-4957-b6f1-cd8bfe5f787a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d9a27818-841e-4ca1-b1ca-cb58f641ed7e","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":37.0,"unitsUsed":37.0,"savedBy":"Owner (User 1)","createdAt":1796024443927,"updatedAt":1796024443927,"deletedAt":null},{"id":"0bd15ec8-1eac-4f66-b6bd-acf9c16443f1","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":23.0,"unitsUsed":23.0,"savedBy":"Owner (User 1)","createdAt":1796024426634,"updatedAt":1796024426634,"deletedAt":null},{"id":"91fc6eb8-2a41-4532-9e5a-a989f6bff40e","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":13.0,"unitsUsed":13.0,"savedBy":"Owner (User 1)","createdAt":1796017865264,"updatedAt":1796024438128,"deletedAt":null},{"id":"b587fe97-8058-4a5a-a398-d085408b957a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":45.0,"unitsUsed":45.0,"savedBy":"Owner (User 1)","createdAt":1796017351761,"updatedAt":1796024423496,"deletedAt":null},{"id":"011000b4-2fe7-477a-aa2b-449d8f943476","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":36.0,"unitsUsed":36.0,"savedBy":"Owner (User 1)","createdAt":1796017342710,"updatedAt":1796024418464,"deletedAt":null},{"id":"9193ab04-3a12-4ed2-b32e-8f114344cfee","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":25.0,"unitsUsed":25.0,"savedBy":"Owner (User 1)","createdAt":1795959041648,"updatedAt":1796024486867,"deletedAt":null},{"id":"43c3422a-3f8c-4420-a6d3-22abe18b0bf7","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"89b06315-406c-431d-b7b3-9382585b5443","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":34.0,"unitsUsed":34.0,"savedBy":"Owner (User 1)","createdAt":1795942549987,"updatedAt":1796024541711,"deletedAt":null},{"id":"04b1378d-75a7-4f4a-95e1-62e7fbf356f3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"73273e02-1890-4543-845a-caf7e8d3d9d0","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":30.0,"unitsUsed":30.0,"savedBy":"Owner (User 1)","createdAt":1795942544980,"updatedAt":1796024562206,"deletedAt":null},{"id":"bfea616e-461b-4255-98b6-693de612c28b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":56.0,"unitsUsed":56.0,"savedBy":"Owner (User 1)","createdAt":1795888625746,"updatedAt":1796024431996,"deletedAt":null},{"id":"f62fb42d-650b-492b-a445-a93f811a9624","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":35.0,"unitsUsed":35.0,"savedBy":"Owner (User 1)","createdAt":1795881982092,"updatedAt":1796024414945,"deletedAt":null},{"id":"7a4c7533-e1e6-4816-bc24-026e70043d0c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"3ec3c24a-148a-4f7b-897c-fe37e1e17b1c","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":40.0,"unitsUsed":40.0,"savedBy":"Owner (User 1)","createdAt":1795870232819,"updatedAt":1796024501972,"deletedAt":null},{"id":"0dc1bc55-42dd-40dc-a8e8-1a1b4fb527de","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":46.0,"unitsUsed":46.0,"savedBy":"Owner (User 1)","createdAt":1795849239931,"updatedAt":1796024412365,"deletedAt":null},{"id":"6ab23346-e333-4ce9-b852-1148246892d7","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomId":"e9e6cbbf-4da6-4cce-afe1-41cc0df85474","monthKey":"2026-11","readingDate":"2026-11-29","prevReading":0.0,"currReading":3280.0,"unitsUsed":3280.0,"savedBy":"Owner (User 1)","createdAt":1795847615035,"updatedAt":1795930601969,"deletedAt":null},{"id":"51d76893-9daf-4f79-85a6-dd4d7a5a6bb6","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomId":"b467fc42-f140-40be-9b48-0e0d4e129b24","monthKey":"2026-11","readingDate":"2026-11-28","prevReading":0.0,"currReading":420.0,"unitsUsed":420.0,"savedBy":"Owner (User 1)","createdAt":1795847607748,"updatedAt":1795847607748,"deletedAt":null},{"id":"41b19767-95b8-4d25-a5db-0af7246a3dcf","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomId":"418c6da9-cb4e-45a5-98d3-de7bbc321424","monthKey":"2026-11","readingDate":"2026-11-29","prevReading":0.0,"currReading":250.0,"unitsUsed":250.0,"savedBy":"Owner (User 1)","createdAt":1795847602426,"updatedAt":1795930598354,"deletedAt":null},{"id":"137b38d4-8f61-40b2-8a02-ac787975268b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d6381780-69e6-47b6-91d3-142bed6d8916","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":60.0,"unitsUsed":60.0,"savedBy":"Owner (User 1)","createdAt":1795802227527,"updatedAt":1796024559293,"deletedAt":null},{"id":"590d5572-619e-47d6-b75f-914f5da5d0cb","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","monthKey":"2026-11","readingDate":"2026-11-30","prevReading":0.0,"currReading":25.0,"unitsUsed":25.0,"savedBy":"Owner (User 1)","createdAt":1795802223169,"updatedAt":1796024408074,"deletedAt":null}],"bills":[{"id":"89f87e95-4845-48ff-b1c7-c45563b2df46","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","bookingId":"e8a92775-b849-4c55-860b-1778b08111da","tenantId":"9fd63851-cb59-4e8f-b138-49caa44828d8","month":10,"year":2026,"rentAmount":120.0,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":46.67,"elecCharge":46.67,"fixedElectricityAmount":46.67,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":166.67,"amountPaid":166.67,"balanceDue":0.0,"status":"Paid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796928085943,"updatedAt":1796928085943,"deletedAt":null},{"id":"d2511fad-2e29-455a-a6c8-d9522b84b64e","buildingId":"f4043d56-1fd0-413a-9730-efa22e79518e","roomId":"b467fc42-f140-40be-9b48-0e0d4e129b24","bookingId":"f2ff57c8-7682-4f2b-bbbd-e74fe425c659","tenantId":"df1b21cd-ef5e-44b4-ac3b-2137fd72c8c5","month":10,"year":2026,"rentAmount":2916.67,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":833.33,"elecCharge":833.33,"fixedElectricityAmount":833.33,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":3750.0,"amountPaid":0.0,"balanceDue":3750.0,"status":"Unpaid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796629920907,"updatedAt":1796629920907,"deletedAt":null},{"id":"7bf717e3-519a-4b46-b146-2574e3f35b17","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","bookingId":"81f43cda-097a-49ad-9544-132b65df1521","tenantId":"df1b21cd-ef5e-44b4-ac3b-2137fd72c8c5","month":11,"year":2026,"rentAmount":1800.0,"prevMeter":100.0,"currMeter":150.0,"unitsConsumed":50.0,"ratePerUnit":8.0,"elecCharge":400.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":300.0,"discount":0.0,"totalPayable":2500.0,"amountPaid":2500.0,"balanceDue":0.0,"status":"Paid","finalBillThrough":"2026-12-31","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796366243859,"updatedAt":1796366243859,"deletedAt":null},{"id":"0d29fef3-be1f-4fe2-a7a4-11d7d69e1fe5","buildingId":"8d8e9e96-c14a-4b03-adfa-fbc7dcac527a","roomId":"67ebd39f-fd17-477f-b9ac-2eef9fa3c9ff","bookingId":"e2dbb267-e8a0-48cf-a710-e701451a6a24","tenantId":"f1393637-2340-4a9d-bb2d-150b5e41ed53","month":10,"year":2026,"rentAmount":150.0,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":0.0,"elecCharge":0.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":150.0,"amountPaid":0.0,"balanceDue":150.0,"status":"Unpaid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796366026406,"updatedAt":1796366026406,"deletedAt":null},{"id":"d83e24a7-c9be-4415-96db-2b48a2d5a6a5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","bookingId":"9eec7bdb-6c7e-40b0-9926-74a307a92cb9","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","month":11,"year":2026,"rentAmount":1740.0,"prevMeter":16.0,"currMeter":25.0,"unitsConsumed":9.0,"ratePerUnit":10.0,"elecCharge":90.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":30.0,"totalPayable":1800.0,"amountPaid":1800.0,"balanceDue":0.0,"status":"Paid","finalBillThrough":"2026-12-31","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796324084817,"updatedAt":1796324084817,"deletedAt":null},{"id":"d7b6c701-f52f-4002-88ce-3f814fff0ab1","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","bookingId":"8ae32b3e-1887-4c0d-b19b-4ff87f087020","tenantId":"9b1abfa5-dc82-473c-a882-94fd761be4ca","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":20.0,"unitsConsumed":20.0,"ratePerUnit":10.0,"elecCharge":200.0,"fixedElectricityAmount":null,"maintenanceCharge":500.0,"meterCharge":0.0,"discount":0.0,"totalPayable":2500.0,"amountPaid":2000.0,"balanceDue":500.0,"status":"Partial","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796323504514,"updatedAt":1796323504514,"deletedAt":null},{"id":"4a909792-1174-4a35-8332-eb85b9db44c5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","bookingId":"646f53a8-c851-42eb-ab60-75fbd185bfa3","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","month":11,"year":2026,"rentAmount":1800.0,"prevMeter":45.0,"currMeter":453.0,"unitsConsumed":408.0,"ratePerUnit":10.0,"elecCharge":4080.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":5880.0,"amountPaid":0.0,"balanceDue":5880.0,"status":"Unpaid","finalBillThrough":"2026-12-31","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796231120955,"updatedAt":1796231120955,"deletedAt":null},{"id":"b830d11c-f3d7-4555-b92a-729de078e51f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","bookingId":"6e2698a0-0d13-439e-8555-6788d06a9ea2","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","month":11,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":500.0,"elecCharge":500.0,"fixedElectricityAmount":500.0,"maintenanceCharge":250.0,"meterCharge":0.0,"discount":0.0,"totalPayable":2550.0,"amountPaid":2550.0,"balanceDue":0.0,"status":"Paid","finalBillThrough":"2026-12-31","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796197337680,"updatedAt":1796197337680,"deletedAt":null},{"id":"c5265b7d-f884-4de5-bbab-12675c5b0d59","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","bookingId":"32690a94-fbed-4945-8075-d494aa457040","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","month":11,"year":2026,"rentAmount":1800.0,"prevMeter":31.0,"currMeter":48.0,"unitsConsumed":17.0,"ratePerUnit":10.0,"elecCharge":170.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":1970.0,"amountPaid":3470.0,"balanceDue":-1500.0,"status":"Paid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796196506224,"updatedAt":1796196506224,"deletedAt":null},{"id":"19f00144-7bc2-42a9-b7ba-903123362c0d","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","bookingId":"f2198865-7d3e-4e1a-aec4-b8de3c919b0d","tenantId":"8282a6f8-f670-4a87-8ee0-3c660d42fce1","month":11,"year":2026,"rentAmount":1800.0,"prevMeter":56.0,"currMeter":80.0,"unitsConsumed":24.0,"ratePerUnit":12.0,"elecCharge":288.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":30.0,"discount":0.0,"totalPayable":2118.0,"amountPaid":0.0,"balanceDue":2118.0,"status":"Unpaid","finalBillThrough":"2026-12-31","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796190747401,"updatedAt":1796190747401,"deletedAt":null},{"id":"efbaeb73-53dc-489a-a994-e3d851999b1b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","bookingId":"7b4901be-d36e-46e9-b889-20271f10b71e","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","month":11,"year":2026,"rentAmount":240.0,"prevMeter":29.0,"currMeter":40.0,"unitsConsumed":11.0,"ratePerUnit":10.0,"elecCharge":110.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":350.0,"amountPaid":350.0,"balanceDue":0.0,"status":"Paid","finalBillThrough":"2026-12-04","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796139346004,"updatedAt":1796139346004,"deletedAt":null},{"id":"c1a1e5f4-14ae-4d88-89a0-5bb02b0893d9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d6381780-69e6-47b6-91d3-142bed6d8916","bookingId":"c54043f4-e219-4ec2-ad02-ad1ff92a7971","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","month":10,"year":2026,"rentAmount":3066.67,"prevMeter":0.0,"currMeter":60.0,"unitsConsumed":60.0,"ratePerUnit":12.0,"elecCharge":720.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":200.0,"discount":0.0,"totalPayable":3986.67,"amountPaid":3986.67,"balanceDue":0.0,"status":"Paid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024548063,"updatedAt":1796024548063,"deletedAt":null},{"id":"70ca7a50-51fb-416e-b9a4-f9bc56e7b82c","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"a7582159-6d8b-4382-9807-23040e959fb9","bookingId":"a0da9d4c-54dc-49a8-86f0-462e70a27c51","tenantId":"7a6cadce-ca07-4c87-8428-25c205766db3","month":10,"year":2026,"rentAmount":840.0,"prevMeter":0.0,"currMeter":33.0,"unitsConsumed":33.0,"ratePerUnit":10.0,"elecCharge":330.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":1170.0,"amountPaid":0.0,"balanceDue":1170.0,"status":"Unpaid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024531057,"updatedAt":1796024531057,"deletedAt":null},{"id":"8974f809-c58b-49e9-89be-0ecaba459cc3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","bookingId":"32690a94-fbed-4945-8075-d494aa457040","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":31.0,"unitsConsumed":31.0,"ratePerUnit":10.0,"elecCharge":310.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":2110.0,"amountPaid":1000.0,"balanceDue":1110.0,"status":"Partial","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024511954,"updatedAt":1796024511954,"deletedAt":null},{"id":"5e077098-7191-4c1c-9675-0b89d1a259fd","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b1759037-94cb-4287-b0a7-3de5d99dacd3","bookingId":"0cb12abb-1d49-4454-96f6-d5bb0e34ad10","tenantId":"7a555d3d-9241-4ed1-afeb-d85661dbbfa4","month":10,"year":2026,"rentAmount":660.0,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":220.0,"elecCharge":220.0,"fixedElectricityAmount":220.0,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":880.0,"amountPaid":0.0,"balanceDue":880.0,"status":"Unpaid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024497853,"updatedAt":1796024497853,"deletedAt":null},{"id":"3fcc6666-b08e-4dad-be57-d3fc3fcf77ff","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","bookingId":"7b4901be-d36e-46e9-b889-20271f10b71e","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","month":10,"year":2026,"rentAmount":840.0,"prevMeter":0.0,"currMeter":29.0,"unitsConsumed":29.0,"ratePerUnit":10.0,"elecCharge":290.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":1130.0,"amountPaid":1130.0,"balanceDue":0.0,"status":"Paid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024458105,"updatedAt":1796024458105,"deletedAt":null},{"id":"553ae25d-9096-4ae2-a94c-d9acd08e3d8b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","bookingId":"54acf79c-d7be-46d2-ade7-5d69bbe8b8fa","tenantId":"370c7cb3-8f72-4754-9587-054120185f96","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":300.0,"elecCharge":300.0,"fixedElectricityAmount":300.0,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":2100.0,"amountPaid":2000.0,"balanceDue":100.0,"status":"Partial","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024447609,"updatedAt":1796024447609,"deletedAt":null},{"id":"7d5d26fd-ea79-45e2-bbf2-146428ad3820","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","bookingId":"dbdaf91d-d3cb-4dfc-811d-ecca57014efe","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":56.0,"unitsConsumed":56.0,"ratePerUnit":12.0,"elecCharge":672.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":30.0,"discount":0.0,"totalPayable":2502.0,"amountPaid":2500.0,"balanceDue":2.0,"status":"Partial","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024432734,"updatedAt":1796024432734,"deletedAt":null},{"id":"a09dd95b-f778-4541-8607-9de82bfae08a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","bookingId":"5f70afe1-1764-4761-b200-158c7d965dec","tenantId":"8834f7a5-aa26-4f23-8b66-8fdf429f8802","month":10,"year":2026,"rentAmount":1140.0,"prevMeter":0.0,"currMeter":35.0,"unitsConsumed":35.0,"ratePerUnit":10.0,"elecCharge":350.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":1490.0,"amountPaid":1490.0,"balanceDue":0.0,"status":"Paid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796024415655,"updatedAt":1796024415655,"deletedAt":null},{"id":"dab3d0ba-6749-48fb-8c1f-771718057abb","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","bookingId":"6e2698a0-0d13-439e-8555-6788d06a9ea2","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","month":10,"year":2026,"rentAmount":60.0,"prevMeter":0.0,"currMeter":1.0,"unitsConsumed":1.0,"ratePerUnit":16.67,"elecCharge":16.67,"fixedElectricityAmount":16.67,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":76.67,"amountPaid":76.67,"balanceDue":0.0,"status":"Paid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796017866665,"updatedAt":1796017866665,"deletedAt":null},{"id":"1424ef9b-4fe9-4e57-a7ed-b282cd338f94","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","bookingId":"646f53a8-c851-42eb-ab60-75fbd185bfa3","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":45.0,"unitsConsumed":45.0,"ratePerUnit":10.0,"elecCharge":450.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":2250.0,"amountPaid":2100.0,"balanceDue":150.0,"status":"Partial","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1796017352382,"updatedAt":1796017352382,"deletedAt":null},{"id":"9015f229-0af8-46fb-8a1a-d3f5d366c8b5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","bookingId":"fedbb3c7-a107-414a-8eb3-3953000d67e5","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","month":10,"year":2026,"rentAmount":120.0,"prevMeter":0.0,"currMeter":25.0,"unitsConsumed":25.0,"ratePerUnit":10.0,"elecCharge":250.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":0.0,"discount":0.0,"totalPayable":370.0,"amountPaid":370.0,"balanceDue":0.0,"status":"Paid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1795959042542,"updatedAt":1795959042542,"deletedAt":null},{"id":"54e84350-0e5b-43be-9ca8-4e7d431482bd","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d77506f0-b5ed-4327-9eec-f992741f0df4","bookingId":"3d487e8e-ff86-4bf6-b7e5-fa0b18426bb4","tenantId":"79a928f0-12f7-442c-9279-83502f4df1f2","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":40.0,"unitsConsumed":40.0,"ratePerUnit":10.0,"elecCharge":400.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":50.0,"discount":0.0,"totalPayable":2250.0,"amountPaid":0.0,"balanceDue":2250.0,"status":"Unpaid","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1795956447201,"updatedAt":1795956447201,"deletedAt":null},{"id":"9756d5d7-1c5e-4d76-b009-843b8767cead","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","bookingId":"b18a1960-01f6-4b62-a0e6-236a19c8d10b","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","month":10,"year":2026,"rentAmount":1800.0,"prevMeter":0.0,"currMeter":100.0,"unitsConsumed":100.0,"ratePerUnit":8.0,"elecCharge":800.0,"fixedElectricityAmount":null,"maintenanceCharge":0.0,"meterCharge":300.0,"discount":0.0,"totalPayable":2900.0,"amountPaid":2500.0,"balanceDue":400.0,"status":"Partial","finalBillThrough":"","createdBy":"Owner (User 1)","updatedBy":"Owner (User 1)","createdAt":1795956093176,"updatedAt":1795956093176,"deletedAt":null}],"payments":[{"id":"cc30948c-3ce0-4bdf-91d7-849ff84701ae","receiptNo":"1074","billId":"b830d11c-f3d7-4555-b92a-729de078e51f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","amountReceived":626.67,"paymentDate":"2026-12-11","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":2550.0,"createdAt":1796980784740,"updatedAt":1796980784740,"deletedAt":null},{"id":"852c3c38-f13a-4964-9cdb-b4ee6556b955","receiptNo":"1073","billId":"89f87e95-4845-48ff-b1c7-c45563b2df46","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"082843b5-10c2-4c58-9dbe-0be2e070779c","tenantId":"9fd63851-cb59-4e8f-b138-49caa44828d8","amountReceived":166.67,"paymentDate":"2026-12-10","paymentMethod":"UPI","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":166.67,"createdAt":1796928172088,"updatedAt":1796928172088,"deletedAt":null},{"id":"1269920d-1949-45d8-9ffe-553a4cf3737b","receiptNo":"1072","billId":"8974f809-c58b-49e9-89be-0ecaba459cc3","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","amountReceived":1000.0,"paymentDate":"2026-12-09","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":1110.0,"totalPaidAfterPayment":1000.0,"createdAt":1796800287148,"updatedAt":1796800287148,"deletedAt":null},{"id":"d0874e3f-9eee-4cc2-b7bc-a8b6e22c8188","receiptNo":"1070","billId":"dab3d0ba-6749-48fb-8c1f-771718057abb","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","amountReceived":76.67,"paymentDate":"2026-12-09","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":76.67,"createdAt":1796800203254,"updatedAt":1796800203254,"deletedAt":null},{"id":"0f2c0207-5d6d-4498-ab1f-2e5452131dfe","receiptNo":"1071","billId":"b830d11c-f3d7-4555-b92a-729de078e51f","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"93affdb1-9f9a-4dee-a06f-0daa8824233b","tenantId":"fe4a0426-7306-4c3f-bdfb-3dbdc57e8bf6","amountReceived":1923.33,"paymentDate":"2026-12-09","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":626.67,"totalPaidAfterPayment":1923.33,"createdAt":1796800203254,"updatedAt":1796800203254,"deletedAt":null},{"id":"a871d3e3-e4ad-4c4d-9aac-105dc5814961","receiptNo":"1062","billId":"c5265b7d-f884-4de5-bbab-12675c5b0d59","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","amountReceived":1000.0,"paymentDate":"2026-12-05","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":470.0,"totalPaidAfterPayment":1500.0,"createdAt":1796542650766,"updatedAt":1796542650766,"deletedAt":null},{"id":"11a2a97f-05d6-49d2-83fb-0ab3311acc3b","receiptNo":"1061","billId":"c5265b7d-f884-4de5-bbab-12675c5b0d59","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","amountReceived":500.0,"paymentDate":"2026-12-05","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":1470.0,"totalPaidAfterPayment":500.0,"createdAt":1796542624535,"updatedAt":1796542624535,"deletedAt":null},{"id":"d73485d1-2265-4226-945d-8d488087ac4a","receiptNo":"1058","billId":"c5265b7d-f884-4de5-bbab-12675c5b0d59","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f82eb37e-7557-413c-bc07-dc8332ac309f","tenantId":"4b9b0e5b-9c4a-4a63-9375-84132bc1ed84","amountReceived":1970.0,"paymentDate":"2026-12-25","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":-1500.0,"totalPaidAfterPayment":3470.0,"createdAt":1796542375293,"updatedAt":1796542375293,"deletedAt":null},{"id":"b1a3b302-bd0c-497a-969e-131866981d2a","receiptNo":"1057","billId":"d7b6c701-f52f-4002-88ce-3f814fff0ab1","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"b5224e0b-2a8f-43a9-b5a2-a1ecd12295fe","tenantId":"9b1abfa5-dc82-473c-a882-94fd761be4ca","amountReceived":2000.0,"paymentDate":"2026-12-03","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":500.0,"totalPaidAfterPayment":2000.0,"createdAt":1796406010904,"updatedAt":1796406010904,"deletedAt":null},{"id":"f9778bb4-2302-4dd6-bd9e-34a3a96961ec","receiptNo":"1056","billId":"efbaeb73-53dc-489a-a994-e3d851999b1b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","amountReceived":350.0,"paymentDate":"2026-12-04","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":350.0,"createdAt":1796405592435,"updatedAt":1796405592435,"deletedAt":null},{"id":"441674d6-c2b8-469b-b26e-0d7479aa2174","receiptNo":"1055","billId":"7bf717e3-519a-4b46-b146-2574e3f35b17","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"df1b21cd-ef5e-44b4-ac3b-2137fd72c8c5","amountReceived":2500.0,"paymentDate":"2026-12-04","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":2500.0,"createdAt":1796366281537,"updatedAt":1796366281537,"deletedAt":null},{"id":"1d550707-fb81-4c9d-94b3-0e27cfd2ade5","receiptNo":"1050","billId":"d83e24a7-c9be-4415-96db-2b48a2d5a6a5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5317536b-28ae-4e10-b78e-c6b524aa7cc8","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","amountReceived":1800.0,"paymentDate":"2026-12-03","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":1800.0,"createdAt":1796324103291,"updatedAt":1796324103291,"deletedAt":null},{"id":"98fe15d2-bae2-4121-8e66-4c8f4606f702","receiptNo":"1034","billId":"7d5d26fd-ea79-45e2-bbf2-146428ad3820","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","amountReceived":200.0,"paymentDate":"2026-11-29","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":2002.0,"totalPaidAfterPayment":500.0,"createdAt":1796029386045,"updatedAt":1796029386045,"deletedAt":null},{"id":"8927a60e-e6d0-4f19-902a-c96c4fd77054","receiptNo":"1033","billId":"7d5d26fd-ea79-45e2-bbf2-146428ad3820","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","amountReceived":300.0,"paymentDate":"2026-11-27","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":2202.0,"totalPaidAfterPayment":300.0,"createdAt":1796029377509,"updatedAt":1796029377509,"deletedAt":null},{"id":"93ff1327-6f65-47c4-9ad4-869982df1fbd","receiptNo":"1032","billId":"7d5d26fd-ea79-45e2-bbf2-146428ad3820","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5f6ab0d4-7e2f-47f9-85ca-315f042424f0","tenantId":"d8c876dc-b20b-46a1-8c77-0f7d740962e6","amountReceived":2000.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":2.0,"totalPaidAfterPayment":2500.0,"createdAt":1796029367129,"updatedAt":1796029367129,"deletedAt":null},{"id":"71f5de95-1348-4560-a811-f07612d614c9","receiptNo":"1031","billId":"553ae25d-9096-4ae2-a94c-d9acd08e3d8b","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d3a48198-ef69-4898-a7ee-bdd80f78dd1f","tenantId":"370c7cb3-8f72-4754-9587-054120185f96","amountReceived":2000.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":100.0,"totalPaidAfterPayment":2000.0,"createdAt":1796025412649,"updatedAt":1796025412649,"deletedAt":null},{"id":"70c9cfe8-182a-48ce-bdfc-4ba05c4b91a2","receiptNo":"1027","billId":"1424ef9b-4fe9-4e57-a7ed-b282cd338f94","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"56794cb7-5082-4bef-9f1f-7b0174d2809f","tenantId":"7ab518c4-7b29-4a11-bdd4-33f903d64c9e","amountReceived":2100.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":150.0,"totalPaidAfterPayment":2100.0,"createdAt":1796024730609,"updatedAt":1796024730609,"deletedAt":null},{"id":"0cb3cb3c-3bd7-4827-a8a6-5b40e9fcd55f","receiptNo":"1026","billId":"c1a1e5f4-14ae-4d88-89a0-5bb02b0893d9","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"d6381780-69e6-47b6-91d3-142bed6d8916","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","amountReceived":3986.67,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":3986.67,"createdAt":1796024711728,"updatedAt":1796024711728,"deletedAt":null},{"id":"15686e50-2d55-4930-9970-bd8c2800c02e","receiptNo":"1025","billId":"a09dd95b-f778-4541-8607-9de82bfae08a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"8834f7a5-aa26-4f23-8b66-8fdf429f8802","amountReceived":490.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":1490.0,"createdAt":1796024694648,"updatedAt":1796024694648,"deletedAt":null},{"id":"2c6b8f78-06ea-4653-bbe2-d5e4a559df6e","receiptNo":"1024","billId":"a09dd95b-f778-4541-8607-9de82bfae08a","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c98376a9-6cbe-4fa8-8c8f-d291b8d79c0c","tenantId":"8834f7a5-aa26-4f23-8b66-8fdf429f8802","amountReceived":1000.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":490.0,"totalPaidAfterPayment":1000.0,"createdAt":1796024680819,"updatedAt":1796024680819,"deletedAt":null},{"id":"2e169cad-48b7-4122-adb2-dfc212ec1fae","receiptNo":"1023","billId":"9015f229-0af8-46fb-8a1a-d3f5d366c8b5","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"5cc8acf5-78bd-48fb-9ec2-77b307421e91","tenantId":"b3665480-00b8-41f0-a7e4-7b90ed17302c","amountReceived":370.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":370.0,"createdAt":1796024669808,"updatedAt":1796024669808,"deletedAt":null},{"id":"53a159fc-a907-4d43-a287-9174311895bf","receiptNo":"1022","billId":"3fcc6666-b08e-4dad-be57-d3fc3fcf77ff","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"f2c73979-40b3-48df-9cef-139172a34818","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","amountReceived":1130.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":0.0,"totalPaidAfterPayment":1130.0,"createdAt":1796024647854,"updatedAt":1796024647854,"deletedAt":null},{"id":"d37a57b2-e093-42b8-84ec-a36c94deeaff","receiptNo":"1021","billId":"9756d5d7-1c5e-4d76-b009-843b8767cead","buildingId":"a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91","roomId":"c6399f78-ce8e-46fd-92ad-999efcb7cc57","tenantId":"5ff3556e-a756-40af-9754-1706cb658d43","amountReceived":2500.0,"paymentDate":"2026-11-30","paymentMethod":"Cash","notes":"","recordedBy":"Owner (User 1)","balanceAfterPayment":400.0,"totalPaidAfterPayment":2500.0,"createdAt":1796024602424,"updatedAt":1796024602424,"deletedAt":null}],"settings":{"users":[{"id":"u1","name":"Owner (User 1)","role":"Admin","color":"#005B57"},{"id":"u2","name":"Partner (User 2)","role":"Co-Owner","color":"#2C965D"},{"id":"u3","name":"Manager (User 3)","role":"Caretaker","color":"#B4690E"}],"activeUserSlotId":"u1","landlordName":"Yadav Palace","landlordPhone":"","upiId":"","receiptPrefix":"","nextReceiptSeq":1075,"defaultElecRate":10.0,"updatedAt":1796982772071}}"##

    static func loadSampleData(into context: ModelContext) {
        guard let data = lovableSeedJSON.data(using: .utf8),
              let snapshot = try? JSONDecoder().decode(RentBookSnapshot.self, from: data) else {
            return
        }
        applySnapshot(snapshot, to: context, clearFirst: true)
    }

    enum DomainActionError: LocalizedError {
        case message(String)
        var errorDescription: String? {
            switch self { case .message(let m): return m }
        }
    }

    static func recordStayPayment(
        context: ModelContext,
        bookingId: String,
        amount: Double,
        discount: Double,
        paidOn: String,
        method: String,
        note: String,
        actor: String
    ) throws -> Int {
        let amt = RBBilling.round2(amount)
        let disc = RBBilling.round2(discount)
        guard amt.isFinite, amt > 0 else { throw DomainActionError.message("Enter a valid amount") }
        guard disc.isFinite, disc >= 0 else { throw DomainActionError.message("Enter a valid discount") }
        if !paidOn.isEmpty && String(paidOn.prefix(10)) > RBFormat.isoDate() {
            throw DomainActionError.message("Payment date cannot be in the future")
        }

        let bookings = (try? context.fetch(FetchDescriptor<RBBooking>())) ?? []
        guard bookings.contains(where: { $0.deletedAt == nil && $0.id == bookingId }) else {
            throw DomainActionError.message("Stay not found or unavailable")
        }

        let allStayBills = ((try? context.fetch(FetchDescriptor<RBMonthlyBill>())) ?? [])
            .filter { $0.deletedAt == nil && $0.bookingId == bookingId }
            .sorted {
                let ak = RBBilling.billMonthKey($0)
                let bk = RBBilling.billMonthKey($1)
                if ak != bk { return ak < bk }
                return $0.createdAt < $1.createdAt
            }
        guard !allStayBills.isEmpty else { throw DomainActionError.message("No bills found for this stay") }

        let bills = allStayBills.filter { RBBilling.outstanding(total: $0.totalPayable, paid: $0.amountPaid) > 0 }
        let netDue = RBBilling.round2(allStayBills.reduce(0) { $0 + RBBilling.outstanding(total: $1.totalPayable, paid: $1.amountPaid) })
        guard disc <= max(0, netDue) else { throw DomainActionError.message("Discount cannot exceed the total due") }

        var remainingDiscount = disc
        var remainingAmount = amt
        let lastBill = bills.last ?? allStayBills.last
        var receipts = 0
        let now = RBFormat.nowMs()

        for bill in bills {
            var due = RBBilling.outstanding(total: bill.totalPayable, paid: bill.amountPaid)
            if remainingDiscount > 0 && due > 0 {
                let partDisc = RBBilling.round2(min(remainingDiscount, due))
                bill.discount = RBBilling.round2(bill.discount + partDisc)
                bill.totalPayable = max(0, RBBilling.round2(bill.totalPayable - partDisc))
                bill.balanceDue = RBBilling.outstanding(total: bill.totalPayable, paid: bill.amountPaid)
                bill.status = RBBilling.paymentStatus(total: bill.totalPayable, paid: bill.amountPaid)
                bill.updatedBy = actor
                bill.updatedAt = now
                remainingDiscount = RBBilling.round2(remainingDiscount - partDisc)
                due = RBBilling.outstanding(total: bill.totalPayable, paid: bill.amountPaid)
            }
            if remainingAmount > 0 && due > 0 {
                let isLastPositive = (bill.id == bills.last?.id && bill.id == lastBill?.id)
                let partAmt = (isLastPositive && remainingAmount >= due) ? remainingAmount : RBBilling.round2(min(remainingAmount, due))
                bill.amountPaid = RBBilling.round2(bill.amountPaid + partAmt)
                bill.balanceDue = RBBilling.outstanding(total: bill.totalPayable, paid: bill.amountPaid)
                bill.status = RBBilling.paymentStatus(total: bill.totalPayable, paid: bill.amountPaid)
                bill.updatedBy = actor
                bill.updatedAt = now
                let receiptNo = nextNumericReceiptNo(context: context)
                context.insert(RBPayment(
                    receiptNo: receiptNo,
                    billId: bill.id,
                    buildingId: bill.buildingId,
                    roomId: bill.roomId,
                    tenantId: bill.tenantId,
                    amountReceived: partAmt,
                    paymentDate: paidOn,
                    paymentMethod: method.isEmpty ? "Cash" : method,
                    notes: note,
                    recordedBy: actor,
                    balanceAfterPayment: bill.balanceDue,
                    totalPaidAfterPayment: bill.amountPaid,
                    createdAt: now,
                    updatedAt: now
                ))
                remainingAmount = RBBilling.round2(remainingAmount - partAmt)
                receipts += 1
            }
        }

        if remainingAmount > 0, let lb = lastBill {
            lb.amountPaid = RBBilling.round2(lb.amountPaid + remainingAmount)
            lb.balanceDue = RBBilling.outstanding(total: lb.totalPayable, paid: lb.amountPaid)
            lb.status = RBBilling.paymentStatus(total: lb.totalPayable, paid: lb.amountPaid)
            lb.updatedBy = actor
            lb.updatedAt = now
            let receiptNo = nextNumericReceiptNo(context: context)
            context.insert(RBPayment(
                receiptNo: receiptNo,
                billId: lb.id,
                buildingId: lb.buildingId,
                roomId: lb.roomId,
                tenantId: lb.tenantId,
                amountReceived: remainingAmount,
                paymentDate: paidOn,
                paymentMethod: method.isEmpty ? "Cash" : method,
                notes: note,
                recordedBy: actor,
                balanceAfterPayment: lb.balanceDue,
                totalPaidAfterPayment: lb.amountPaid,
                createdAt: now,
                updatedAt: now
            ))
            receipts += 1
        }

        if receipts == 0 { throw DomainActionError.message("Payment could not be saved") }
        try? context.save()
        return receipts
    }

    static func vacateRoomWithFinalBill(
        context: ModelContext,
        roomId: String,
        period: RBBilling.VacancyBillPeriod,
        currentReading: Double,
        todayIso: String = RBFormat.isoDate(),
        actor: String
    ) throws -> String? {
        guard currentReading.isFinite, currentReading >= 0 else {
            throw DomainActionError.message("Enter a valid current meter reading")
        }
        let rooms = (try? context.fetch(FetchDescriptor<RBRoom>())) ?? []
        guard let room = rooms.first(where: { $0.deletedAt == nil && $0.id == roomId }) else {
            throw DomainActionError.message("Room not found or unavailable")
        }
        let allBookings = (try? context.fetch(FetchDescriptor<RBBooking>())) ?? []
        let activeList = allBookings.filter { $0.deletedAt == nil && $0.roomId == roomId && $0.status == "Active" }
        guard !activeList.isEmpty else {
            throw DomainActionError.message("No tenants are staying in this room")
        }
        let primary = activeList.first(where: { $0.tenantRole == "primary" })

        let allReadings = (try? context.fetch(FetchDescriptor<RBMeterReading>())) ?? []
        let sortedReadings = allReadings
            .filter { $0.deletedAt == nil && $0.roomId == roomId }
            .sorted {
                let aKey = !$0.readingDate.isEmpty ? $0.readingDate : $0.monthKey
                let bKey = !$1.readingDate.isEmpty ? $1.readingDate : $1.monthKey
                if aKey != bKey { return aKey > bKey }
                return $0.createdAt > $1.createdAt
            }
        let lastSaved = sortedReadings.first?.currReading ?? 0
        if currentReading < lastSaved {
            throw DomainActionError.message("Current reading cannot be less than the last saved reading (\(String(format: "%g", lastSaved)))")
        }

        let monthKey = String(todayIso.prefix(7))
        let parts = monthKey.split(separator: "-")
        let year = Int(parts.first ?? "2026") ?? 2026
        let monthZero = (Int(parts.last ?? "1") ?? 1) - 1
        let now = RBFormat.nowMs()
        var createdOrUpdatedBillId: String? = nil

        if let bk = primary {
            if !bk.startDate.isEmpty && bk.startDate > todayIso {
                throw DomainActionError.message("This stay has not started yet")
            }
            let allBills = (try? context.fetch(FetchDescriptor<RBMonthlyBill>())) ?? []
            let existing = allBills.first {
                $0.deletedAt == nil && $0.bookingId == bk.id && $0.year == year && $0.month == monthZero
            }
            var previous: Double = 0
            if let ex = existing {
                previous = ex.prevMeter
            } else {
                let priorMeter = allBills
                    .filter { $0.deletedAt == nil && $0.roomId == roomId && RBBilling.billMonthKey($0) < monthKey && $0.fixedElectricityAmount == nil }
                    .sorted {
                        let ak = RBBilling.billMonthKey($0)
                        let bkKey = RBBilling.billMonthKey($1)
                        if ak != bkKey { return ak > bkKey }
                        return $0.createdAt > $1.createdAt
                    }
                    .first
                if let pm = priorMeter {
                    previous = pm.currMeter
                } else if let pr = sortedReadings.first(where: { $0.monthKey < monthKey }) {
                    previous = pr.currReading
                }
            }
            let isFixed = bk.electricityMode == "fixed"
            if !isFixed && currentReading < previous {
                throw DomainActionError.message("Current reading cannot be less than the previous bill reading (\(String(format: "%g", previous)))")
            }

            let rentInfo = RBBilling.vacancyBillCharge(
                monthly: room.rent, joining: bk.startDate, prorate: bk.prorateFirstMonth, todayIso: todayIso, period: period
            )
            let fixedInfo: Double? = isFixed
                ? RBBilling.vacancyFixedElectricity(monthly: bk.fixedElectricityAmount, joining: bk.startDate, todayIso: todayIso, period: period).amount
                : nil

            let bldgs = (try? context.fetch(FetchDescriptor<RBBuilding>())) ?? []
            let maint = bldgs.first(where: { $0.deletedAt == nil && $0.id == room.buildingId })?.defaultMaintenance ?? 0
            let rate = fixedInfo ?? room.electricityRate
            let meterFee = fixedInfo != nil ? 0 : room.meterCharge
            let prevUsed = fixedInfo != nil ? 0 : previous
            let currUsed = fixedInfo != nil ? 1 : currentReading
            let existingDisc = existing?.discount ?? 0
            let calc = RBBilling.calcBill(
                rent: rentInfo.amount, prevReading: prevUsed, currReading: currUsed, unitRate: rate,
                maintenance: maint, fixedElectricity: fixedInfo, discount: existingDisc, meterCharge: meterFee
            )
            if let ex = existing, calc.total < ex.amountPaid {
                throw DomainActionError.message("The final bill would be less than the amount already paid. Review the existing bill before marking this room vacant.")
            }

            if let ex = existing {
                ex.rentAmount = rentInfo.amount
                ex.prevMeter = prevUsed
                ex.currMeter = currUsed
                ex.unitsConsumed = calc.units
                ex.ratePerUnit = rate
                ex.elecCharge = calc.electricity
                ex.fixedElectricityAmount = fixedInfo
                ex.maintenanceCharge = maint
                ex.meterCharge = meterFee
                ex.totalPayable = calc.total
                ex.balanceDue = RBBilling.outstanding(total: calc.total, paid: ex.amountPaid)
                ex.status = RBBilling.paymentStatus(total: calc.total, paid: ex.amountPaid)
                ex.finalBillThrough = rentInfo.through
                ex.updatedBy = actor
                ex.updatedAt = now
                createdOrUpdatedBillId = ex.id
            } else {
                let newBill = RBMonthlyBill(
                    buildingId: bk.buildingId, roomId: room.id, bookingId: bk.id, tenantId: bk.tenantId,
                    month: monthZero, year: year, rentAmount: rentInfo.amount,
                    prevMeter: prevUsed, currMeter: currUsed, unitsConsumed: calc.units,
                    ratePerUnit: rate, elecCharge: calc.electricity, fixedElectricityAmount: fixedInfo,
                    maintenanceCharge: maint, meterCharge: meterFee, discount: 0,
                    totalPayable: calc.total, amountPaid: 0, balanceDue: calc.total,
                    status: calc.total <= 0 ? "Paid" : "Unpaid",
                    finalBillThrough: rentInfo.through,
                    createdBy: actor, updatedBy: actor, createdAt: now, updatedAt: now
                )
                context.insert(newBill)
                createdOrUpdatedBillId = newBill.id
            }
        }

        if let existingMr = sortedReadings.first(where: { $0.monthKey == monthKey }) {
            existingMr.currReading = currentReading
            existingMr.readingDate = todayIso
            existingMr.unitsUsed = max(0, RBBilling.round2(currentReading - existingMr.prevReading))
            existingMr.savedBy = actor
            existingMr.updatedAt = now
        } else {
            context.insert(RBMeterReading(
                buildingId: room.buildingId, roomId: room.id, monthKey: monthKey, readingDate: todayIso,
                prevReading: lastSaved, currReading: currentReading,
                unitsUsed: max(0, RBBilling.round2(currentReading - lastSaved)),
                savedBy: actor, createdAt: now, updatedAt: now
            ))
        }
        room.lastMeterReading = currentReading
        room.updatedAt = now

        for bk in activeList {
            bk.status = "Ended"
            bk.moveOutDate = todayIso
            bk.vacatedBy = actor
            bk.updatedAt = now
        }
        recalculateRoomStatus(context: context, roomId: roomId)
        try? context.save()
        return createdOrUpdatedBillId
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
