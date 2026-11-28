import SwiftData
import SwiftUI

struct BillsView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var allBills: [RBMonthlyBill]
    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]

    @Binding var selectedBillIDToOpen: String?
    let onShowAccountSheet: () -> Void

    @State private var buildingFilter = "ALL"
    @State private var statusFilter = "ALL"
    @State private var showGenerateBill = false
    @State private var navPath: [String] = []

    private var filteredBills: [RBMonthlyBill] {
        allBills
            .filter { bill in
                (buildingFilter == "ALL" || bill.buildingId == buildingFilter) &&
                (statusFilter == "ALL" || bill.status == statusFilter)
            }
            .sorted { ($0.year, $0.month, $0.createdAt) > ($1.year, $1.month, $1.createdAt) }
    }

    var body: some View {
        let totalBilled = filteredBills.reduce(0) { $0 + $1.totalPayable }
        let totalDue = filteredBills.reduce(0) { $0 + $1.balanceDue }

        NavigationStack(path: $navPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if !buildings.isEmpty {
                        Picker("Building", selection: $buildingFilter) {
                            Text("All buildings").tag("ALL")
                            ForEach(buildings) { b in
                                Text(b.name).tag(b.id)
                            }
                        }
                        .pickerStyle(.menu)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RentBookTheme.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(["ALL", "Unpaid", "Partial", "Paid"], id: \.self) { st in
                                Button {
                                    statusFilter = st
                                } label: {
                                    Text(st == "ALL" ? "All" : st)
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 13)
                                        .padding(.vertical, 7)
                                        .background(statusFilter == st ? RentBookTheme.primaryBlue : RentBookTheme.cardBg)
                                        .foregroundStyle(statusFilter == st ? .white : .primary)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }

                    HStack {
                        Text("Billed: \(RBFormat.inr(totalBilled))")
                        Text("·")
                        Text("Due: \(RBFormat.inr(totalDue))")
                            .foregroundStyle(totalDue > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.paidGreenText)
                            .fontWeight(.bold)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    if filteredBills.isEmpty {
                        VStack(spacing: 12) {
                            Text("No bills yet").font(.headline)
                            Text("Generate a monthly bill for any occupied room to calculate rent, electricity units & maintenance.")
                                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                            Button("+ Generate Bill") { showGenerateBill = true }
                                .buttonStyle(.borderedProminent)
                                .tint(RentBookTheme.primaryBlue)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(RentBookTheme.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    } else {
                        ForEach(filteredBills) { bill in
                            NavigationLink(value: bill.id) {
                                billRowCard(bill)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Monthly Bills")
            .toolbar {
                RentBookHeaderToolbar(onTapAccount: onShowAccountSheet)
                ToolbarItem(placement: .primaryAction) {
                    Button { showGenerateBill = true } label: { Label("Generate", systemImage: "plus") }
                }
            }
            .navigationDestination(for: String.self) { billID in
                if let bill = allBills.first(where: { $0.id == billID }) {
                    BillDetailView(bill: bill)
                } else {
                    Text("Bill removed").foregroundStyle(.secondary)
                }
            }
            .onChange(of: selectedBillIDToOpen) { _, newID in
                if let id = newID {
                    navPath = [id]
                    selectedBillIDToOpen = nil
                }
            }
            .sheet(isPresented: $showGenerateBill) {
                BillEditorSheet(editBill: nil)
            }
        }
    }

    private func billRowCard(_ bill: RBMonthlyBill) -> some View {
        let ten = tenants.first { $0.id == bill.tenantId }
        let rm = rooms.first { $0.id == bill.roomId }
        let bldg = buildings.first { $0.id == bill.buildingId }
        let pillStyle: StatusPill.PillStyle = bill.status == "Paid" ? .green : (bill.status == "Partial" ? .amber : .red)

        return HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(ten?.fullName ?? "Tenant").font(.headline).foregroundStyle(.primary)
                Text("\(bldg?.name ?? "") · Room \(rm?.roomNumber ?? "—") · \(RBFormat.monthTitle(monthZeroBased: bill.month, year: bill.year))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(RBFormat.inr(bill.balanceDue > 0 ? bill.balanceDue : bill.totalPayable))
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                StatusPill(text: bill.status, style: pillStyle)
            }
        }
        .padding(14)
        .background(RentBookTheme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct BillDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let bill: RBMonthlyBill

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]
    @Query(filter: #Predicate<RBPayment> { $0.deletedAt == nil }) private var allPayments: [RBPayment]

    @State private var payAmount = ""
    @State private var payDate = Date()
    @State private var payMethod = "UPI"
    @State private var payNotes = ""
    @State private var showEditBill = false
    @State private var receiptPayment: RBPayment?
    @State private var confirmDeleteBill = false

    var body: some View {
        let bldg = buildings.first { $0.id == bill.buildingId }
        let rm = rooms.first { $0.id == bill.roomId }
        let ten = tenants.first { $0.id == bill.tenantId }
        let billPayments = allPayments.filter { $0.billId == bill.id }.sorted { $0.createdAt > $1.createdAt }

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Blue Hero Summary Card
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(bldg?.name ?? "Building") · Room \(rm?.roomNumber ?? "—")")
                                .font(.caption).opacity(0.85)
                            Text(ten?.fullName ?? "Tenant")
                                .font(.title2.weight(.bold))
                            Text(RBFormat.monthTitle(monthZeroBased: bill.month, year: bill.year))
                                .font(.subheadline).opacity(0.85)
                        }
                        Spacer()
                        Text(bill.status)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.22))
                            .clipShape(Capsule())
                    }

                    Divider().background(Color.white.opacity(0.25))

                    HStack {
                        heroStat("Total", RBFormat.inr(bill.totalPayable), .white)
                        heroStat("Paid", RBFormat.inr(bill.amountPaid), .white)
                        heroStat("Due", RBFormat.inr(bill.balanceDue), bill.balanceDue > 0 ? Color(red: 1.0, green: 0.85, blue: 0.45) : Color(red: 0.66, green: 0.96, blue: 0.78))
                    }
                }
                .foregroundStyle(.white)
                .padding(18)
                .background(
                    LinearGradient(
                        colors: [RentBookTheme.darkBlue, RentBookTheme.primaryBlue],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                // Breakdown
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Bill Breakdown").font(.headline)
                        Spacer()
                        Button("Edit") { showEditBill = true }.font(.caption.weight(.semibold)).buttonStyle(.bordered)
                        if billPayments.isEmpty {
                            Button(role: .destructive) { confirmDeleteBill = true } label: {
                                Image(systemName: "trash").font(.caption)
                            }
                            .buttonStyle(.bordered)
                        }
                    }

                    breakdownRow("Monthly room rent", RBFormat.inr(bill.rentAmount))
                    breakdownRow("Previous meter reading", "\(Int(bill.prevMeter))")
                    breakdownRow("Current meter reading", "\(Int(bill.currMeter))")
                    breakdownRow("Units consumed", "\(bill.unitsConsumed)")
                    breakdownRow("Electricity (@ ₹\(Int(bill.ratePerUnit))/unit)", RBFormat.inr(bill.elecCharge))
                    breakdownRow("Maintenance charges", RBFormat.inr(bill.maintenanceCharge))
                    Divider()
                    HStack {
                        Text("Total payable").font(.headline)
                        Spacer()
                        Text(RBFormat.inr(bill.totalPayable)).font(.headline).monospacedDigit()
                    }
                }
                .padding(16)
                .background(RentBookTheme.cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                // Inline Record Payment
                if bill.balanceDue > 0 {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Record Payment").font(.headline)
                            Spacer()
                            Text("By \(sync.activeActorLabel(context: context))").font(.caption).foregroundStyle(.secondary)
                        }

                        HStack(spacing: 10) {
                            TextField("Amount ₹", text: $payAmount)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                            Picker("Mode", selection: $payMethod) {
                                ForEach(RentBookConstants.paymentModes, id: \.self) { m in
                                    Text(m).tag(m)
                                }
                            }
                            .pickerStyle(.menu)
                        }

                        DatePicker("Payment Date", selection: $payDate, displayedComponents: .date)
                        TextField("Note (optional, e.g. GPay ref)", text: $payNotes)
                            .textFieldStyle(.roundedBorder)

                        let entered = Double(payAmount) ?? 0
                        let remPreview = max(0, bill.balanceDue - entered)
                        Text(entered > bill.balanceDue ? "Includes advance/extra credit." : "Remaining balance after payment: \(RBFormat.inr(remPreview))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(RentBookTheme.primaryBlue)

                        Button {
                            recordPayment()
                        } label: {
                            Text("Record Payment & Receipt")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(RentBookTheme.primaryBlue)
                        .disabled((Double(payAmount) ?? 0) <= 0)
                    }
                    .padding(16)
                    .background(RentBookTheme.cardBg)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                // Receipts History
                VStack(alignment: .leading, spacing: 10) {
                    Text("Payment Receipts (\(billPayments.count))").font(.headline)
                    if billPayments.isEmpty {
                        Text("No receipts yet.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        ForEach(billPayments) { p in
                            Button {
                                receiptPayment = p
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(p.receiptNo) · \(p.paymentMethod)").font(.subheadline.weight(.bold)).foregroundStyle(.primary)
                                        Text("\(RBFormat.dateDisplay(p.paymentDate)) · By \(p.recordedBy)").font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(RBFormat.inr(p.amountReceived))
                                        .font(.subheadline.weight(.bold))
                                        .monospacedDigit()
                                        .foregroundStyle(RentBookTheme.paidGreenText)
                                }
                                .padding(12)
                                .background(RentBookTheme.cardBg)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(RentBookTheme.canvasBg)
        .navigationTitle("Bill Detail")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if payAmount.isEmpty {
                payAmount = bill.balanceDue.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(bill.balanceDue))" : "\(bill.balanceDue)"
            }
        }
        .sheet(isPresented: $showEditBill) {
            BillEditorSheet(editBill: bill)
        }
        .sheet(item: $receiptPayment) { pay in
            ReceiptDetailSheet(payment: pay, bill: bill)
        }
        .confirmationDialog("Delete this bill?", isPresented: $confirmDeleteBill, titleVisibility: .visible) {
            Button("Delete Bill", role: .destructive) {
                let now = RBFormat.nowMs()
                bill.deletedAt = now
                bill.updatedAt = now
                sync.scheduleSyncAfterLocalEdit(context: context)
                dismiss()
            }
        }
    }

    private func heroStat(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 3) {
            Text(title).font(.caption2).opacity(0.8)
            Text(value).font(.headline.weight(.bold)).monospacedDigit().foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
    }

    private func breakdownRow(_ label: String, _ val: String) -> some View {
        HStack {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            Text(val).font(.subheadline.weight(.semibold)).monospacedDigit()
        }
    }

    private func recordPayment() {
        let amt = Double(payAmount) ?? 0
        guard amt > 0 else { return }
        let now = RBFormat.nowMs()
        let settings = RentBookStoreHelper.ensureSettings(context: context)
        let prefix = settings.receiptPrefix.isEmpty ? "RB" : settings.receiptPrefix
        let seq = settings.nextReceiptSeq
        let receiptNo = "\(prefix)-\(seq)"
        settings.nextReceiptSeq = seq + 1
        settings.updatedAt = now

        let newPaid = ((bill.amountPaid + amt) * 100).rounded() / 100
        let newDue = max(0, ((bill.totalPayable - newPaid) * 100).rounded() / 100)
        let newStatus = newDue <= 0 ? "Paid" : (newPaid > 0 ? "Partial" : "Unpaid")
        let actor = sync.activeActorLabel(context: context)

        let payment = RBPayment(
            receiptNo: receiptNo,
            billId: bill.id,
            buildingId: bill.buildingId,
            roomId: bill.roomId,
            tenantId: bill.tenantId,
            amountReceived: amt,
            paymentDate: RBFormat.isoDate(payDate),
            paymentMethod: payMethod,
            notes: payNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            recordedBy: actor,
            balanceAfterPayment: newDue,
            totalPaidAfterPayment: newPaid,
            createdAt: now,
            updatedAt: now
        )
        context.insert(payment)
        bill.amountPaid = newPaid
        bill.balanceDue = newDue
        bill.status = newStatus
        bill.updatedBy = actor
        bill.updatedAt = now

        sync.scheduleSyncAfterLocalEdit(context: context)
        payNotes = ""
        payAmount = newDue > 0 ? "\(Int(newDue))" : ""
        receiptPayment = payment
    }
}

struct BillEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let editBill: RBMonthlyBill?
    var preRoomID: String?
    var preCurrMeter: Double?
    var preDate: Date?

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBMeterReading> { $0.deletedAt == nil }) private var readings: [RBMeterReading]
    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var allBills: [RBMonthlyBill]

    @State private var selectedBookingId = ""
    @State private var monthZero = Calendar.current.component(.month, from: Date()) - 1
    @State private var year = Calendar.current.component(.year, from: Date())
    @State private var rentAmount = "0"
    @State private var prevMeter = "0"
    @State private var currMeter = "0"
    @State private var ratePerUnit = "8"
    @State private var maintenanceCharge = "0"

    private var activeBookings: [RBBooking] {
        bookings.filter { $0.status == "Active" }
    }

    private var unitsConsumed: Double {
        max(0, (Double(currMeter) ?? 0) - (Double(prevMeter) ?? 0))
    }

    private var elecCharge: Double {
        ((unitsConsumed * (Double(ratePerUnit) ?? 0)) * 100).rounded() / 100
    }

    private var totalPayable: Double {
        (Double(rentAmount) ?? 0) + elecCharge + (Double(maintenanceCharge) ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let b = editBill {
                    Section("Editing Monthly Bill") {
                        let bName = buildings.first { $0.id == b.buildingId }?.name ?? ""
                        let rNum = rooms.first { $0.id == b.roomId }?.roomNumber ?? ""
                        let tName = tenants.first { $0.id == b.tenantId }?.fullName ?? ""
                        Text("\(bName) · Room \(rNum)").font(.headline)
                        Text(tName).foregroundStyle(.secondary)
                    }
                } else {
                    Section("Occupied Room & Tenant") {
                        if activeBookings.isEmpty {
                            Text("Book a tenant into a room first to generate monthly bills.").foregroundStyle(.secondary)
                        } else {
                            Picker("Select Room / Tenant *", selection: $selectedBookingId) {
                                ForEach(activeBookings) { bk in
                                    let bName = buildings.first { $0.id == bk.buildingId }?.name ?? ""
                                    let rNum = rooms.first { $0.id == bk.roomId }?.roomNumber ?? ""
                                    let tName = tenants.first { $0.id == bk.tenantId }?.fullName ?? ""
                                    Text("\(bName) · Room \(rNum) — \(tName)").tag(bk.id)
                                }
                            }
                            .onChange(of: selectedBookingId) { _, _ in autofill() }
                        }
                    }
                }

                Section("Billing Month") {
                    Picker("Month", selection: $monthZero) {
                        ForEach(0..<RentBookConstants.monthNames.count, id: \.self) { idx in
                            Text(RentBookConstants.monthNames[idx]).tag(idx)
                        }
                    }
                    Stepper("Year: \(year)", value: $year, in: 2020...2040)
                }

                Section("Rent & Electricity Meter") {
                    TextField("Monthly Room Rent ₹ *", text: $rentAmount).keyboardType(.decimalPad)
                    HStack {
                        TextField("Previous Meter", text: $prevMeter).keyboardType(.decimalPad)
                        TextField("Current Meter", text: $currMeter).keyboardType(.decimalPad)
                    }
                    HStack {
                        Text("Units Consumed")
                        Spacer()
                        Text("\(unitsConsumed, specifier: "%.2f") u")
                            .fontWeight(.bold)
                            .foregroundStyle(RentBookTheme.primaryBlue)
                    }
                    TextField("Rate ₹ / unit", text: $ratePerUnit).keyboardType(.decimalPad)
                    HStack {
                        Text("Electricity Charges")
                        Spacer()
                        Text(RBFormat.inr(elecCharge)).fontWeight(.semibold)
                    }
                    TextField("Maintenance Charges ₹", text: $maintenanceCharge).keyboardType(.decimalPad)
                }

                Section {
                    HStack {
                        Text("Total Payable").font(.headline)
                        Spacer()
                        Text(RBFormat.inr(totalPayable))
                            .font(.title3.weight(.bold))
                            .foregroundStyle(RentBookTheme.primaryBlue)
                    }
                }
            }
            .navigationTitle(editBill == nil ? "Generate Monthly Bill" : "Edit Bill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(editBill == nil ? "Generate" : "Save") { save() }
                        .disabled(editBill == nil && selectedBookingId.isEmpty)
                }
            }
            .onAppear {
                if let b = editBill {
                    monthZero = b.month
                    year = b.year
                    rentAmount = "\(b.rentAmount)"
                    prevMeter = "\(b.prevMeter)"
                    currMeter = "\(b.currMeter)"
                    ratePerUnit = "\(b.ratePerUnit)"
                    maintenanceCharge = "\(b.maintenanceCharge)"
                } else {
                    if let d = preDate {
                        monthZero = Calendar.current.component(.month, from: d) - 1
                        year = Calendar.current.component(.year, from: d)
                    }
                    if let rid = preRoomID, let match = activeBookings.first(where: { $0.roomId == rid }) {
                        selectedBookingId = match.id
                    } else {
                        selectedBookingId = activeBookings.first?.id ?? ""
                    }
                    autofill()
                }
            }
        }
    }

    private func autofill() {
        guard editBill == nil, let bk = bookings.first(where: { $0.id == selectedBookingId }) else { return }
        let rm = rooms.first { $0.id == bk.roomId }
        let bldg = buildings.first { $0.id == bk.buildingId }

        rentAmount = "\(rm?.rent ?? 0)"
        ratePerUnit = "\(bldg?.defaultElecRate ?? 8)"
        maintenanceCharge = "\(bldg?.defaultMaintenance ?? 0)"

        let mk = String(format: "%04d-%02d", year, monthZero + 1)
        if let savedMr = readings.first(where: { $0.roomId == bk.roomId && $0.monthKey == mk }) {
            prevMeter = "\(savedMr.prevReading)"
            currMeter = "\(savedMr.currReading)"
        } else if let prevBill = allBills.filter({ $0.roomId == bk.roomId }).sorted(by: { $0.createdAt > $1.createdAt }).first {
            prevMeter = "\(prevBill.currMeter)"
            currMeter = "\(max(prevBill.currMeter, rm?.lastMeterReading ?? prevBill.currMeter))"
        } else {
            let p = rm?.lastMeterReading ?? 0
            prevMeter = "\(p)"
            currMeter = "\(p)"
        }
        if let preCurr = preCurrMeter, preRoomID == bk.roomId {
            currMeter = "\(preCurr)"
        }
    }

    private func save() {
        let now = RBFormat.nowMs()
        let actor = sync.activeActorLabel(context: context)
        let rent = Double(rentAmount) ?? 0
        let prev = Double(prevMeter) ?? 0
        let curr = Double(currMeter) ?? 0
        let rate = Double(ratePerUnit) ?? 0
        let maint = Double(maintenanceCharge) ?? 0
        let units = max(0, ((curr - prev) * 100).rounded() / 100)
        let elec = ((units * rate) * 100).rounded() / 100
        let total = rent + elec + maint

        if let b = editBill {
            b.month = monthZero
            b.year = year
            b.rentAmount = rent
            b.prevMeter = prev
            b.currMeter = curr
            b.unitsConsumed = units
            b.ratePerUnit = rate
            b.elecCharge = elec
            b.maintenanceCharge = maint
            b.totalPayable = total
            let due = max(0, total - b.amountPaid)
            b.balanceDue = due
            b.status = due <= 0 ? "Paid" : (b.amountPaid > 0 ? "Partial" : "Unpaid")
            b.updatedBy = actor
            b.updatedAt = now
            if let rm = rooms.first(where: { $0.id == b.roomId }), curr > rm.lastMeterReading {
                rm.lastMeterReading = curr
                rm.updatedAt = now
            }
        } else if let bk = bookings.first(where: { $0.id == selectedBookingId }) {
            context.insert(RBMonthlyBill(
                buildingId: bk.buildingId,
                roomId: bk.roomId,
                bookingId: bk.id,
                tenantId: bk.tenantId,
                month: monthZero,
                year: year,
                rentAmount: rent,
                prevMeter: prev,
                currMeter: curr,
                unitsConsumed: units,
                ratePerUnit: rate,
                elecCharge: elec,
                maintenanceCharge: maint,
                totalPayable: total,
                amountPaid: 0,
                balanceDue: total,
                status: total <= 0 ? "Paid" : "Unpaid",
                createdBy: actor,
                updatedBy: actor,
                createdAt: now,
                updatedAt: now
            ))
            if let rm = rooms.first(where: { $0.id == bk.roomId }) {
                rm.lastMeterReading = curr
                rm.updatedAt = now
            }
        }
        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}

struct ReceiptDetailSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let payment: RBPayment
    let bill: RBMonthlyBill

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]

    @State private var shareURLItem: ShareItemURL?

    var body: some View {
        let bldg = buildings.first { $0.id == payment.buildingId }
        let room = rooms.first { $0.id == payment.roomId }
        let tenant = tenants.first { $0.id == payment.tenantId }
        let settings = sync.currentSettingsDTO(context: context)

        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // Visual Receipt Card
                    VStack(spacing: 0) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("PAYMENT RECEIPT").font(.caption2.weight(.bold)).opacity(0.85)
                                Text(bldg?.name ?? "RentBook").font(.headline.weight(.bold))
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(payment.receiptNo).font(.subheadline.weight(.bold))
                                Text(RBFormat.dateDisplay(payment.paymentDate)).font(.caption).opacity(0.85)
                            }
                        }
                        .foregroundStyle(.white)
                        .padding(16)
                        .background(
                            LinearGradient(
                                colors: [RentBookTheme.darkBlue, RentBookTheme.primaryBlue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                        VStack(spacing: 10) {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text("TENANT").font(.caption2).foregroundStyle(.secondary)
                                    Text(tenant?.fullName ?? "Tenant").font(.subheadline.weight(.bold))
                                }
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text("ROOM").font(.caption2).foregroundStyle(.secondary)
                                    Text("Room \(room?.roomNumber ?? "—")").font(.subheadline.weight(.bold))
                                }
                            }
                            Divider()
                            HStack {
                                Text("Amount Paid (\(payment.paymentMethod))").font(.subheadline.weight(.bold)).foregroundStyle(RentBookTheme.paidGreenText)
                                Spacer()
                                Text(RBFormat.inr(payment.amountReceived)).font(.title3.weight(.heavy)).foregroundStyle(RentBookTheme.paidGreenText)
                            }
                            HStack {
                                Text("Remaining Outstanding Due").font(.caption.weight(.bold))
                                Spacer()
                                Text(RBFormat.inr(bill.balanceDue)).font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(bill.balanceDue > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.paidGreenText)
                        }
                        .padding(16)
                        .background(RentBookTheme.cardBg)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    HStack(spacing: 10) {
                        Button {
                            let data = ReceiptRenderer.renderPDFData(payment: payment, bill: bill, building: bldg, room: room, tenant: tenant, settings: settings)
                            let url = FileManager.default.temporaryDirectory.appendingPathComponent("Receipt-\(payment.receiptNo).pdf")
                            try? data.write(to: url)
                            shareURLItem = ShareItemURL(url: url)
                        } label: {
                            Label("Share / Save PDF", systemImage: "square.and.arrow.up")
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(RentBookTheme.primaryBlue)

                        Button {
                            if let data = ReceiptRenderer.renderPNGData(payment: payment, bill: bill, building: bldg, room: room, tenant: tenant, settings: settings) {
                                let url = FileManager.default.temporaryDirectory.appendingPathComponent("Receipt-\(payment.receiptNo).png")
                                try? data.write(to: url)
                                shareURLItem = ShareItemURL(url: url)
                            }
                        } label: {
                            Label("PNG", systemImage: "photo")
                                .font(.subheadline.weight(.semibold))
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.bordered)
                    }

                    Button {
                        let text = ReceiptRenderer.buildReceiptText(payment: payment, bill: bill, building: bldg, room: room, tenant: tenant, settings: settings)
                        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Receipt-\(payment.receiptNo).txt")
                        try? text.write(to: url, atomically: true, encoding: .utf8)
                        shareURLItem = ShareItemURL(url: url)
                    } label: {
                        Label("Share Receipt Text / WhatsApp", systemImage: "text.bubble")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Receipt \(payment.receiptNo)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sheet(item: $shareURLItem) { item in
                ShareSheet(items: [item.url])
            }
        }
    }

    struct ShareItemURL: Identifiable {
        let id = UUID()
        let url: URL
    }
}
