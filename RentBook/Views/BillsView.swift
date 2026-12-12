import SwiftData
import SwiftUI

struct BillsView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var allBills: [RBMonthlyBill]
    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var allBookings: [RBBooking]
    @Query(filter: #Predicate<RBPayment> { $0.deletedAt == nil }) private var allPayments: [RBPayment]

    @Binding var selectedBuildingID: String
    @Binding var selectedBillIDToOpen: String?
    let onShowAccountSheet: () -> Void

    @State private var statusFilter = "ALL"
    @State private var expandedRoomIDs: Set<String> = []
    @State private var showGenerateBill = false
    @State private var showPastTenantDues = false
    @State private var navPath: [String] = []

    private var activeBuilding: RBBuilding? {
        buildings.first { $0.id == selectedBuildingID }
    }

    private var bookingsById: [String: RBBooking] {
        Dictionary(uniqueKeysWithValues: allBookings.map { ($0.id, $0) })
    }

    private var buildingSplit: (current: [RBMonthlyBill], pastTenants: [RBBilling.PastTenantEntry], pastDue: Double) {
        guard let bldg = activeBuilding else { return ([], [], 0) }
        return RBBilling.tenantBills(bills: allBills, bookingsById: bookingsById, buildingId: bldg.id)
    }

    private var buildingBills: [RBMonthlyBill] {
        buildingSplit.current
            .filter { bill in statusFilter == "ALL" || bill.status == statusFilter }
            .sorted { ($0.year, $0.month, $0.createdAt) > ($1.year, $1.month, $1.createdAt) }
    }

    private struct RoomBillGroup: Identifiable {
        let id: String
        let room: RBRoom?
        let roomNumber: String
        let tenant1Name: String?
        let bills: [RBMonthlyBill]
        let totalDue: Double
        let lastPaidOn: String?
    }

    private var groupedByRoom: [RoomBillGroup] {
        guard let bldg = activeBuilding else { return [] }
        let tenantsById = Dictionary(uniqueKeysWithValues: tenants.map { ($0.id, $0) })
        let scopedBookings = allBookings.filter { $0.buildingId == bldg.id }
        let buildingRooms = rooms.filter { $0.buildingId == bldg.id }
        return buildingRooms.compactMap { room -> RoomBillGroup? in
            let rb = buildingSplit.current
                .filter { $0.roomId == room.id }
                .sorted { ($0.year, $0.month, $0.createdAt) > ($1.year, $1.month, $1.createdAt) }
            let tot = rb.reduce(0) { $0 + $1.totalPayable }
            let paid = rb.reduce(0) { $0 + $1.amountPaid }
            let status = rb.isEmpty ? "" : RBBilling.paymentStatus(total: tot, paid: paid)
            if statusFilter != "ALL" && status != statusFilter { return nil }
            let due = rb.reduce(0) { $0 + RBBilling.outstanding(total: $1.totalPayable, paid: $1.amountPaid) }
            let rbIds = Set(rb.map(\.id))
            let lastPaidOn = allPayments
                .filter { rbIds.contains($0.billId) && !$0.paymentDate.isEmpty }
                .map(\.paymentDate)
                .max()
            let fallbackName = rb.first.flatMap { tenantsById[$0.tenantId]?.fullName }
            return RoomBillGroup(
                id: room.id,
                room: room,
                roomNumber: room.roomNumber,
                tenant1Name: RBBilling.roomTenant1Name(scopedBookings, roomId: room.id, tenantsById: tenantsById) ?? fallbackName,
                bills: rb,
                totalDue: RBBilling.round2(due),
                lastPaidOn: lastPaidOn
            )
        }
        .sorted { $0.roomNumber.localizedStandardCompare($1.roomNumber) == .orderedAscending }
    }

    var body: some View {
        let totalBilled = buildingBills.reduce(0) { $0 + $1.totalPayable }
        let totalDue = buildingBills.reduce(0) { $0 + $1.balanceDue }

        NavigationStack(path: $navPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    BuildingSelectionBar(buildings: buildings, selectedBuildingID: $selectedBuildingID)

                    if activeBuilding == nil {
                        EmptyPromptCard(
                            systemImage: "doc.text",
                            title: "Select a building",
                            message: "Choose a building above to view room-wise monthly bills and record payments."
                        )
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(["ALL", "Unpaid", "Partial", "Paid"], id: \.self) { st in
                                    Button {
                                        statusFilter = st
                                    } label: {
                                        Text(st == "ALL" ? "All status" : st)
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 7)
                                            .background(statusFilter == st ? RentBookTheme.primaryEmerald : RentBookTheme.cardBg)
                                            .foregroundStyle(statusFilter == st ? .white : RentBookTheme.ink)
                                            .clipShape(Capsule())
                                            .overlay(
                                                Capsule().stroke(
                                                    statusFilter == st ? RentBookTheme.primaryEmerald : RentBookTheme.borderWarm,
                                                    lineWidth: 1
                                                )
                                            )
                                    }
                                }
                            }
                        }

                        HStack {
                            HStack(spacing: 6) {
                                Text("Billed: \(RBFormat.inr(totalBilled))")
                                Text("·")
                                Text("Due: \(RBFormat.inr(totalDue))")
                                    .foregroundStyle(totalDue > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.paidGreenText)
                                    .fontWeight(.bold)
                            }
                            .font(.caption)
                            .foregroundStyle(RentBookTheme.mutedInk)

                            Spacer()

                            Button {
                                showGenerateBill = true
                            } label: {
                                Label("Generate bill", systemImage: "plus")
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(RentBookTheme.primaryEmerald)
                                    .foregroundStyle(.white)
                                    .clipShape(Capsule())
                            }
                        }

                        Button {
                            showPastTenantDues = true
                        } label: {
                            HStack {
                                Text("Past tenant due")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(RentBookTheme.ink)
                                Spacer()
                                Text(RBFormat.inr(buildingSplit.pastDue))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(buildingSplit.pastDue < 0 ? RentBookTheme.paidGreenText : RentBookTheme.unpaidRedText)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(RentBookTheme.cardBg)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                            )
                        }

                        if groupedByRoom.isEmpty {
                            EmptyPromptCard(
                                systemImage: "doc.text",
                                title: "No bills yet",
                                message: "Generate a monthly bill for any occupied room in \(activeBuilding?.name ?? "")."
                            )
                        } else {
                            ForEach(groupedByRoom) { group in
                                roomAccordionCard(group)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Bills")
            .toolbar {
                RentBookHeaderToolbar(onTapSync: onShowAccountSheet)
            }
            .navigationDestination(for: String.self) { billID in
                BillDetailView(billID: billID, onNavigateToBill: { targetID in
                    navPath.append(targetID)
                })
            }
            .sheet(isPresented: $showGenerateBill) {
                BillEditorSheet(editBill: nil, preBuildingID: selectedBuildingID)
            }
            .sheet(isPresented: $showPastTenantDues) {
                if let bldg = activeBuilding {
                    PastTenantDuesSheet(buildingName: bldg.name, pastTenants: buildingSplit.pastTenants, pastDue: buildingSplit.pastDue)
                }
            }
            .onChange(of: selectedBillIDToOpen) { _, newID in
                if let newID {
                    if let target = allBills.first(where: { $0.id == newID }) {
                        selectedBuildingID = target.buildingId
                        expandedRoomIDs.insert(target.roomId)
                    }
                    navPath = [newID]
                    selectedBillIDToOpen = nil
                }
            }
            .onAppear {
                if expandedRoomIDs.isEmpty, let first = groupedByRoom.first {
                    expandedRoomIDs.insert(first.id)
                }
            }
        }
    }

    private func roomAccordionCard(_ group: RoomBillGroup) -> some View {
        let isExpanded = expandedRoomIDs.contains(group.id)

        return VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    if isExpanded {
                        expandedRoomIDs.remove(group.id)
                    } else {
                        expandedRoomIDs.insert(group.id)
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(group.tenant1Name.map { "Room \(group.roomNumber) (\($0))" } ?? "Room \(group.roomNumber)")
                            .font(.headline)
                            .foregroundStyle(RentBookTheme.ink)
                        let paidTotal = group.bills.reduce(0) { $0 + $1.amountPaid }
                        Text(
                            group.bills.isEmpty
                                ? "No bills yet"
                                : (group.lastPaidOn.map { "Paid \(RBFormat.inr(paidTotal)) on \(RBFormat.shortDate($0))" } ?? "Paid \(RBFormat.inr(paidTotal))")
                        )
                        .font(.caption)
                        .foregroundStyle(RentBookTheme.mutedInk)
                    }

                    Spacer()

                    if !group.bills.isEmpty {
                        if abs(group.totalDue) > 0.005 {
                            StatusPill(text: "Due \(RBFormat.inr(group.totalDue))", style: group.totalDue < 0 ? .green : .red)
                        } else {
                            StatusPill(text: "All settled", style: .green)
                        }
                    }

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(RentBookTheme.mutedInk)
                }
                .padding(14)
            }

            if isExpanded {
                Divider()
                    .background(RentBookTheme.borderWarm)

                VStack(spacing: 0) {
                    ForEach(group.bills) { bill in
                        NavigationLink(value: bill.id) {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(RBFormat.monthTitle(monthZeroBased: bill.month, year: bill.year))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(RentBookTheme.ink)
                                    Text("Total \(RBFormat.inr(bill.totalPayable)) · Paid \(RBFormat.inr(bill.amountPaid))")
                                        .font(.caption)
                                        .foregroundStyle(RentBookTheme.mutedInk)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("Due \(RBFormat.inr(bill.balanceDue))")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(bill.balanceDue < 0 ? RentBookTheme.paidGreenText : (bill.balanceDue > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.paidGreenText))
                                    StatusPill(
                                        text: bill.status,
                                        style: bill.status == "Paid" ? .green : (bill.status == "Partial" ? .amber : .red)
                                    )
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                        }

                        if bill.id != group.bills.last?.id {
                            Divider()
                                .padding(.leading, 14)
                        }
                    }
                }
            }
        }
        .background(RentBookTheme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(RentBookTheme.borderWarm, lineWidth: 1)
        )
    }
}

struct BillDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    let billID: String
    let onNavigateToBill: (String) -> Void

    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var allBills: [RBMonthlyBill]
    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var allBookings: [RBBooking]
    @Query(filter: #Predicate<RBPayment> { $0.deletedAt == nil }) private var payments: [RBPayment]

    @Environment(\.dismiss) private var dismiss
    @State private var payAmount = ""
    @State private var payDiscount = "0"
    @State private var payMethod = "UPI"
    @State private var payDate = Date()
    @State private var payNotes = ""
    @State private var payError = ""
    @State private var showEditBill = false
    @State private var receiptPayment: RBPayment?

    private var bill: RBMonthlyBill? {
        allBills.first { $0.id == billID }
    }

    var body: some View {
        Group {
            if let bill {
                detailBody(bill)
            } else {
                Text("Bill not found")
                    .foregroundStyle(RentBookTheme.mutedInk)
            }
        }
        .background(RentBookTheme.canvasBg)
        .navigationTitle("Bill Details")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func detailBody(_ bill: RBMonthlyBill) -> some View {
        let tenant = tenants.first { $0.id == bill.tenantId }
        let room = rooms.first { $0.id == bill.roomId }
        let bldg = buildings.first { $0.id == bill.buildingId }
        let bk = allBookings.first { $0.id == bill.bookingId }
        let billPayments = payments.filter { $0.billId == bill.id }.sorted { $0.createdAt > $1.createdAt }
        let balanceInfo = RBBilling.billBalance(bill: bill, allBills: allBills)
        let previousDue = balanceInfo.previousDue
        let priorUnpaidBills = balanceInfo.priorBills

        let totalDue = balanceInfo.balanceDue
        let enteredDiscount = max(0, Double(payDiscount) ?? 0)
        let dueAfterDiscount = RBBilling.round2(totalDue - enteredDiscount)

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Emerald Gradient Hero Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Room \(room?.roomNumber ?? "—") · \(bldg?.name ?? "")")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.84))
                            Text(RBFormat.monthTitle(monthZeroBased: bill.month, year: bill.year))
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.white)
                            if !bill.finalBillThrough.isEmpty {
                                Text("Final bill · Till \(RBFormat.dateDisplay(bill.finalBillThrough))")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.84))
                            }
                        }
                        Spacer()
                                StatusPill(
                                    text: bill.status,
                                    style: bill.status == "Paid" ? .green : (bill.status == "Partial" ? .amber : .red)
                                )
                                .padding(1)
                                .background(Color.white.opacity(0.92), in: Capsule())
                    }

                    Text(tenant?.fullName ?? "Tenant")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                }
                .padding(18)
                .background(
                    LinearGradient(
                        colors: [RentBookTheme.heroStart, RentBookTheme.heroEnd],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                // Actions Bar
                HStack(spacing: 10) {
                    Button {
                        showEditBill = true
                    } label: {
                        Label("Edit bill", systemImage: "pencil")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(RentBookTheme.primaryEmerald)

                    if let phone = tenant?.contactNumber, !phone.isEmpty,
                       let waURL = whatsAppBillURL(bill: bill, tenant: tenant, room: room, building: bldg, previousDue: previousDue) {
                        Link(destination: waURL) {
                            Label("WhatsApp bill", systemImage: "message.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(RentBookTheme.successGreen)
                    }

                    if billPayments.isEmpty {
                        Button(role: .destructive) {
                            let now = RBFormat.nowMs()
                            bill.deletedAt = now
                            bill.updatedAt = now
                            try? context.save()
                            sync.scheduleSyncAfterLocalEdit(context: context)
                            dismiss()
                        } label: {
                            Image(systemName: "trash")
                                .font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                    }
                }

                // Bill Breakdown
                VStack(alignment: .leading, spacing: 10) {
                    Text("Bill breakdown")
                        .font(.headline)
                        .foregroundStyle(RentBookTheme.ink)

                    breakdownRow("Room rent \(RBBilling.rentPeriodLabel(bill: bill, booking: bk))", RBFormat.inr(bill.rentAmount))

                    if let fixed = bill.fixedElectricityAmount {
                        breakdownRow("Fixed light bill", RBFormat.inr(fixed))
                    } else {
                        breakdownRow(
                            "Meter (\(Int(bill.prevMeter.rounded())) → \(Int(bill.currMeter.rounded())) · \(Int(bill.unitsConsumed.rounded()))u × \(RBFormat.inr(bill.ratePerUnit)))",
                            RBFormat.inr(bill.elecCharge)
                        )
                    }

                    if bill.meterCharge > 0 {
                        breakdownRow("Monthly meter fee", RBFormat.inr(bill.meterCharge))
                    }
                    if bill.maintenanceCharge > 0 {
                        breakdownRow("Maintenance", RBFormat.inr(bill.maintenanceCharge))
                    }
                    if bill.discount > 0 {
                        breakdownRow("Discount", "-\(RBFormat.inr(bill.discount))", valueColor: RentBookTheme.paidGreenText)
                    }
                    if abs(previousDue) > 0.005 {
                        breakdownRow(
                            previousDue < 0 ? "Previous credit" : "Previous unpaid dues",
                            RBFormat.inr(previousDue),
                            valueColor: previousDue < 0 ? RentBookTheme.paidGreenText : RentBookTheme.unpaidRedText
                        )
                    }

                    Divider()
                    breakdownRow(
                        "Total payable",
                        RBFormat.inr(balanceInfo.totalPayable),
                        valueColor: balanceInfo.totalPayable < 0 ? RentBookTheme.paidGreenText : RentBookTheme.ink,
                        bold: true
                    )
                    if bill.amountPaid > 0 || balanceInfo.balanceDue < 0 {
                        breakdownRow(
                            "Balance due",
                            RBFormat.inr(balanceInfo.balanceDue),
                            valueColor: balanceInfo.balanceDue < 0 ? RentBookTheme.paidGreenText : (balanceInfo.balanceDue > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.ink),
                            bold: true
                        )
                    }
                }
                .padding(16)
                .background(RentBookTheme.cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                )

                // Previous Unpaid Bills Links
                if !priorUnpaidBills.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Previous unpaid bills")
                            .font(.headline)
                        ForEach(priorUnpaidBills) { oldBill in
                            Button {
                                onNavigateToBill(oldBill.id)
                            } label: {
                                HStack {
                                    Text(RBFormat.monthTitle(monthZeroBased: oldBill.month, year: oldBill.year))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(RentBookTheme.ink)
                                    Spacer()
                                    Text("Due \(RBFormat.inr(oldBill.balanceDue))")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(RentBookTheme.unpaidRedText)
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(RentBookTheme.mutedInk)
                                }
                                .padding(10)
                                .background(RentBookTheme.canvasBg)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                        }
                    }
                    .padding(16)
                    .background(RentBookTheme.cardBg)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                    )
                }

                // Record Payment (always available, supports overpayment & FIFO stay settlement)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Record payment")
                            .font(.headline)
                        Spacer()
                        if totalDue > 0 {
                            Button("Full \(RBFormat.inr(dueAfterDiscount))") {
                                payAmount = RBFormat.inrCompact(max(0, dueAfterDiscount))
                            }
                            .font(.caption.weight(.bold))
                            .foregroundStyle(RentBookTheme.primaryEmerald)
                        }
                    }

                    HStack {
                        Text("Total due")
                            .font(.subheadline)
                            .foregroundStyle(RentBookTheme.mutedInk)
                        Spacer()
                        Text(RBFormat.inr(totalDue))
                            .font(.title3.weight(.bold))
                            .foregroundStyle(totalDue < 0 ? RentBookTheme.paidGreenText : (totalDue > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.ink))
                    }

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Amount received ₹")
                                .font(.caption)
                                .foregroundStyle(RentBookTheme.mutedInk)
                            TextField("Amount ₹", text: $payAmount)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Discount ₹")
                                .font(.caption)
                                .foregroundStyle(RentBookTheme.mutedInk)
                            TextField("0", text: $payDiscount)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                        }
                        .frame(width: 110)
                    }

                    if enteredDiscount > 0 {
                        HStack {
                            Text("Due after discount")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(RentBookTheme.mutedInk)
                            Spacer()
                            Text(RBFormat.inr(dueAfterDiscount))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(dueAfterDiscount < 0 ? RentBookTheme.paidGreenText : RentBookTheme.primaryEmerald)
                        }
                    }

                    HStack(spacing: 10) {
                        DatePicker("Date", selection: $payDate, in: ...Date(), displayedComponents: .date)
                            .labelsHidden()
                        Picker("Mode", selection: $payMethod) {
                            ForEach(RentBookConstants.paymentModes, id: \.self) { m in
                                Text(m).tag(m)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    TextField("Notes (optional)", text: $payNotes)
                        .textFieldStyle(.roundedBorder)

                    if !payError.isEmpty {
                        Text(payError)
                            .font(.caption)
                            .foregroundStyle(RentBookTheme.destructiveRed)
                    }

                    Button {
                        recordPayment(for: bill, previousDue: previousDue, totalDue: totalDue)
                    } label: {
                        Label("Save payment & generate receipt", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(RentBookTheme.primaryEmerald)
                    .disabled((Double(payAmount) ?? 0) <= 0)
                }
                .padding(16)
                .background(RentBookTheme.cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                )

                // Payments & Receipts History
                VStack(alignment: .leading, spacing: 10) {
                    Text("Payments & receipts")
                        .font(.headline)

                    if billPayments.isEmpty {
                        Text("No payments recorded on this bill yet.")
                            .font(.subheadline)
                            .foregroundStyle(RentBookTheme.mutedInk)
                    } else {
                        ForEach(billPayments) { payment in
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Receipt #\(payment.receiptNo)")
                                        .font(.subheadline.weight(.bold))
                                    Text("\(RBFormat.dateDisplay(payment.paymentDate)) · \(payment.paymentMethod)")
                                        .font(.caption)
                                        .foregroundStyle(RentBookTheme.mutedInk)
                                    if !payment.notes.isEmpty {
                                        Text(payment.notes)
                                            .font(.caption2)
                                            .foregroundStyle(RentBookTheme.mutedInk)
                                    }
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text(RBFormat.inr(payment.amountReceived))
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(RentBookTheme.paidGreenText)
                                    HStack(spacing: 8) {
                                        Button("Receipt") {
                                            receiptPayment = payment
                                        }
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(RentBookTheme.primaryEmerald)
                                    }
                                }
                            }
                            .padding(12)
                            .background(RentBookTheme.canvasBg)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
                .padding(16)
                .background(RentBookTheme.cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                )
            }
            .padding()
        }
        .onAppear {
            if payAmount.isEmpty && bill.balanceDue > 0 {
                payAmount = RBFormat.inrCompact(bill.balanceDue)
            }
        }
        .sheet(isPresented: $showEditBill) {
            BillEditorSheet(editBill: bill)
        }
        .sheet(item: $receiptPayment) { p in
            ReceiptPreviewSheet(payment: p, bill: bill, previousDue: previousDue)
        }
    }

    private func breakdownRow(
        _ label: String,
        _ value: String,
        valueColor: Color = RentBookTheme.ink,
        bold: Bool = false
    ) -> some View {
        HStack {
            Text(label)
                .font(.subheadline.weight(bold ? .bold : .regular))
                .foregroundStyle(bold ? RentBookTheme.ink : RentBookTheme.mutedInk)
            Spacer()
            Text(value)
                .font(.subheadline.weight(bold ? .bold : .semibold))
                .foregroundStyle(valueColor)
                .monospacedDigit()
        }
    }

    private func whatsAppBillURL(
        bill: RBMonthlyBill,
        tenant: RBTenant?,
        room: RBRoom?,
        building: RBBuilding?,
        previousDue: Double
    ) -> URL? {
        guard let tenant else { return nil }
        var lines = [
            "Hello \(tenant.fullName),",
            "Rent bill for *\(building?.name ?? "RentBook")* — *Room \(room?.roomNumber ?? "—")* (\(RBFormat.monthTitle(monthZeroBased: bill.month, year: bill.year))):",
            "Rent: \(RBFormat.inr(bill.rentAmount))",
        ]
        if let fixed = bill.fixedElectricityAmount {
            lines.append("Fixed light bill: \(RBFormat.inr(fixed))")
        } else {
            lines.append("Light bill: \(Int(bill.prevMeter)) → \(Int(bill.currMeter)) (\(Int(bill.unitsConsumed)) u × \(RBFormat.inr(bill.ratePerUnit))) = \(RBFormat.inr(bill.elecCharge))")
        }
        if bill.meterCharge > 0 {
            lines.append("Monthly meter fee: \(RBFormat.inr(bill.meterCharge))")
        }
        if bill.maintenanceCharge > 0 {
            lines.append("Maintenance: \(RBFormat.inr(bill.maintenanceCharge))")
        }
        if bill.discount > 0 {
            lines.append("Discount: -\(RBFormat.inr(bill.discount))")
        }
        lines.append("*Month Total: \(RBFormat.inr(bill.totalPayable))*")
        lines.append("Paid so far: \(RBFormat.inr(bill.amountPaid))")
        lines.append("Balance on month: \(RBFormat.inr(bill.balanceDue))")
        if previousDue > 0 {
            lines.append("Previous unpaid dues: \(RBFormat.inr(previousDue))")
            lines.append("*Total Payable Due: \(RBFormat.inr(RBBilling.round2(bill.balanceDue + previousDue)))*")
        }
        return RBBilling.whatsappURL(phone: tenant.contactNumber, text: lines.joined(separator: "\n"))
    }

    private func recordPayment(for bill: RBMonthlyBill, previousDue: Double, totalDue: Double) {
        payError = ""
        let amt = RBBilling.round2(Double(payAmount) ?? 0)
        let extraDiscount = RBBilling.round2(max(0, Double(payDiscount) ?? 0))
        guard amt > 0 else {
            payError = "Enter a valid amount"
            return
        }
        let paidIso = RBFormat.isoDate(payDate)
        if paidIso > RBFormat.isoDate() {
            payError = "Payment date cannot be in the future"
            return
        }
        guard extraDiscount <= max(0, totalDue) else {
            payError = "Discount must be between zero and the total due"
            return
        }

        if previousDue > 0 {
            do {
                _ = try RentBookStoreHelper.recordStayPayment(
                    context: context,
                    bookingId: bill.bookingId,
                    amount: amt,
                    discount: extraDiscount,
                    paidOn: paidIso,
                    method: payMethod,
                    note: payNotes.trimmingCharacters(in: .whitespacesAndNewlines),
                    actor: sync.activeActorLabel(context: context)
                )
                sync.scheduleSyncAfterLocalEdit(context: context)
                payNotes = ""
                payDiscount = "0"
                payAmount = ""
                let refreshed = RBBilling.billBalance(bill: bill, allBills: allBills).balanceDue
                if refreshed > 0 {
                    payAmount = RBFormat.inrCompact(refreshed)
                }
            } catch {
                payError = error.localizedDescription
            }
            return
        }

        let now = RBFormat.nowMs()
        let actor = sync.activeActorLabel(context: context)

        if extraDiscount > 0 {
            let newDiscount = RBBilling.round2(bill.discount + extraDiscount)
            let calc = RBBilling.calcBill(
                rent: bill.rentAmount,
                prevReading: bill.prevMeter,
                currReading: bill.currMeter,
                unitRate: bill.ratePerUnit,
                maintenance: bill.maintenanceCharge,
                fixedElectricity: bill.fixedElectricityAmount,
                discount: newDiscount,
                meterCharge: bill.meterCharge
            )
            bill.discount = newDiscount
            bill.totalPayable = calc.total
        }

        let newPaid = RBBilling.round2(bill.amountPaid + amt)
        let newDue = RBBilling.outstanding(total: bill.totalPayable, paid: newPaid)
        let newStatus = RBBilling.paymentStatus(total: bill.totalPayable, paid: newPaid)

        let receiptNo = RentBookStoreHelper.nextNumericReceiptNo(context: context)
        let payment = RBPayment(
            receiptNo: receiptNo,
            billId: bill.id,
            buildingId: bill.buildingId,
            roomId: bill.roomId,
            tenantId: bill.tenantId,
            amountReceived: amt,
            paymentDate: paidIso,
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

        try? context.save()
        sync.scheduleSyncAfterLocalEdit(context: context)
        payNotes = ""
        payDiscount = "0"
        let nextTotalDue = RBBilling.billBalance(bill: bill, allBills: allBills).balanceDue
        payAmount = nextTotalDue > 0 ? RBFormat.inrCompact(nextTotalDue) : ""
        receiptPayment = payment
    }
}

struct BillEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let editBill: RBMonthlyBill?
    var preBuildingID: String?
    var preRoomID: String?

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
    @State private var useFixedElectricity = false
    @State private var fixedElectricity = "0"
    @State private var prevMeter = "0"
    @State private var currMeter = "0"
    @State private var ratePerUnit = "8"
    @State private var meterCharge = "0"
    @State private var maintenanceCharge = "0"
    @State private var discount = "0"
    @State private var validationError = ""

    private static func defaultBillableMonthYear() -> (monthZero: Int, year: Int) {
        let today = RBFormat.isoDate()
        let curMk = RBFormat.monthKey()
        let cal = Calendar.current
        let d = Date()
        if RBBilling.monthEnded(monthKey: curMk, todayIso: today) {
            return (cal.component(.month, from: d) - 1, cal.component(.year, from: d))
        }
        let prev = cal.date(byAdding: .month, value: -1, to: d) ?? d
        return (cal.component(.month, from: prev) - 1, cal.component(.year, from: prev))
    }

    private var activePrimaryBookings: [RBBooking] {
        RBBilling.roomBookings(bookings)
            .filter { bk in
                bk.status == "Active" &&
                (preBuildingID == nil || preBuildingID?.isEmpty == true || bk.buildingId == preBuildingID)
            }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private var selectedMonthKey: String {
        String(format: "%04d-%02d", year, monthZero + 1)
    }

    private var calculation: (units: Double, electricity: Double, total: Double) {
        let fixedVal: Double? = useFixedElectricity ? max(0, Double(fixedElectricity) ?? 0) : nil
        return RBBilling.calcBill(
            rent: Double(rentAmount) ?? 0,
            prevReading: Double(prevMeter) ?? 0,
            currReading: Double(currMeter) ?? 0,
            unitRate: Double(ratePerUnit) ?? 0,
            maintenance: Double(maintenanceCharge) ?? 0,
            fixedElectricity: fixedVal,
            discount: Double(discount) ?? 0,
            meterCharge: Double(meterCharge) ?? 0
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                if let b = editBill {
                    Section("Editing bill") {
                        let bName = buildings.first(where: { $0.id == b.buildingId })?.name ?? ""
                        let rNum = rooms.first(where: { $0.id == b.roomId })?.roomNumber ?? ""
                        let tName = tenants.first(where: { $0.id == b.tenantId })?.fullName ?? ""
                        Text("\(bName) · Room \(rNum)")
                            .font(.headline)
                        Text("Tenant: \(tName)")
                            .foregroundStyle(RentBookTheme.mutedInk)
                    }
                } else {
                    Section("Room & Billing Month") {
                        if activePrimaryBookings.isEmpty {
                            Text("No active occupied rooms in this building.")
                                .foregroundStyle(RentBookTheme.mutedInk)
                        } else {
                            Picker("Occupied room", selection: $selectedBookingId) {
                                ForEach(activePrimaryBookings) { bk in
                                    let rNum = rooms.first(where: { $0.id == bk.roomId })?.roomNumber ?? "—"
                                    let tName = tenants.first(where: { $0.id == bk.tenantId })?.fullName ?? "Tenant"
                                    Text("Room \(rNum) — \(tName)").tag(bk.id)
                                }
                            }
                            .onChange(of: selectedBookingId) { _, _ in autofillFromBooking() }
                        }

                        Picker("Month", selection: $monthZero) {
                            ForEach(0..<12, id: \.self) { m in
                                Text(RBFormat.monthTitle(monthZeroBased: m, year: year)).tag(m)
                            }
                        }
                        .onChange(of: monthZero) { _, _ in autofillFromBooking() }

                        Stepper("Year: \(String(year))", value: $year, in: 2020...2035)
                            .onChange(of: year) { _, _ in autofillFromBooking() }
                    }
                }

                if let eb = editBill, !eb.finalBillThrough.isEmpty {
                    Section {
                        Text("Final bill · Till \(RBFormat.dateDisplay(eb.finalBillThrough)) (month locked)")
                            .font(.caption)
                            .foregroundStyle(RentBookTheme.mutedInk)
                    }
                }

                if !validationError.isEmpty {
                    Section {
                        Text(validationError)
                            .font(.caption)
                            .foregroundStyle(RentBookTheme.destructiveRed)
                    }
                }

                Section("Rent & Electricity") {
                    TextField("Room rent ₹", text: $rentAmount)
                        .keyboardType(.decimalPad)

                    Toggle("Fixed light bill", isOn: $useFixedElectricity)

                    if useFixedElectricity {
                        TextField("Fixed monthly light bill ₹", text: $fixedElectricity)
                            .keyboardType(.decimalPad)
                    } else {
                        TextField("Previous meter reading", text: $prevMeter)
                            .keyboardType(.decimalPad)
                        TextField("Current meter reading", text: $currMeter)
                            .keyboardType(.decimalPad)
                        TextField("Electricity ₹ / unit", text: $ratePerUnit)
                            .keyboardType(.decimalPad)
                        LabeledContent(
                            "Calculated light bill",
                            value: "\(Int(calculation.units.rounded())) u · \(RBFormat.inr(calculation.electricity))"
                        )
                    }
                }

                Section("Fees & Discount") {
                    TextField("Monthly meter fee ₹", text: $meterCharge)
                        .keyboardType(.decimalPad)
                    TextField("Maintenance ₹", text: $maintenanceCharge)
                        .keyboardType(.decimalPad)
                    TextField("Discount ₹", text: $discount)
                        .keyboardType(.decimalPad)

                    LabeledContent("Total month payable", value: RBFormat.inr(calculation.total))
                        .font(.headline)
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle(editBill == nil ? "Generate bill" : "Edit bill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(editBill == nil && selectedBookingId.isEmpty)
                }
            }
            .onAppear {
                if let b = editBill {
                    selectedBookingId = b.bookingId
                    monthZero = b.month
                    year = b.year
                    rentAmount = RBFormat.inrCompact(b.rentAmount)
                    useFixedElectricity = b.fixedElectricityAmount != nil
                    fixedElectricity = RBFormat.inrCompact(b.fixedElectricityAmount ?? 0)
                    prevMeter = RBFormat.inrCompact(b.prevMeter)
                    currMeter = RBFormat.inrCompact(b.currMeter)
                    ratePerUnit = RBFormat.inrCompact(b.ratePerUnit)
                    meterCharge = RBFormat.inrCompact(b.meterCharge)
                    maintenanceCharge = RBFormat.inrCompact(b.maintenanceCharge)
                    discount = RBFormat.inrCompact(b.discount)
                } else {
                    if let rid = preRoomID,
                       let match = activePrimaryBookings.first(where: { $0.roomId == rid }) {
                        selectedBookingId = match.id
                    } else {
                        selectedBookingId = activePrimaryBookings.first?.id ?? ""
                    }
                    let def = Self.defaultBillableMonthYear()
                    monthZero = def.monthZero
                    year = def.year
                    autofillFromBooking()
                }
            }
        }
    }

    private func autofillFromBooking() {
        guard editBill == nil, let bk = bookings.first(where: { $0.id == selectedBookingId }),
              let rm = rooms.first(where: { $0.id == bk.roomId }) else { return }

        rentAmount = RBFormat.inrCompact(
            RBBilling.bookingRent(monthlyRent: rm.rent, booking: bk, billMonthKey: selectedMonthKey)
        )
        ratePerUnit = RBFormat.inrCompact(rm.electricityRate)
        meterCharge = RBFormat.inrCompact(rm.meterCharge)
        useFixedElectricity = bk.electricityMode == "fixed"
        fixedElectricity = RBFormat.inrCompact(
            RBBilling.bookingElectricity(monthlyAmount: bk.fixedElectricityAmount, booking: bk, billMonthKey: selectedMonthKey)
        )

        if let mr = readings.first(where: { $0.roomId == rm.id && $0.monthKey == selectedMonthKey }) {
            prevMeter = RBFormat.inrCompact(mr.prevReading)
            currMeter = RBFormat.inrCompact(mr.currReading)
        } else {
            prevMeter = RBFormat.inrCompact(rm.lastMeterReading)
            currMeter = RBFormat.inrCompact(rm.lastMeterReading)
        }
    }

    private func save() {
        let now = RBFormat.nowMs()
        let actor = sync.activeActorLabel(context: context)
        let today = RBFormat.isoDate()
        let def = Self.defaultBillableMonthYear()
        let capKey = String(format: "%04d-%02d", def.year, def.monthZero + 1)

        if selectedMonthKey > capKey && (editBill == nil || selectedMonthKey != RBBilling.billMonthKey(editBill!)) {
            validationError = "A month's bill can be made only after that month ends. Choose a past month."
            return
        }
        if let bk = (editBill == nil ? activePrimaryBookings : bookings).first(where: { $0.id == selectedBookingId }) {
            let unchangedPeriod = editBill != nil && editBill?.bookingId == bk.id && RBBilling.billMonthKey(editBill!) == selectedMonthKey
            if !unchangedPeriod && !RBBilling.billWithinBookingPeriod(monthKey: selectedMonthKey, startDate: bk.startDate, todayIso: today) {
                validationError = "Bills cannot be made for months before the tenant joined the room."
                return
            }
        }
        if let eb = editBill, !eb.finalBillThrough.isEmpty && selectedMonthKey != RBBilling.billMonthKey(eb) {
            validationError = "The final bill month must stay linked to the departure date."
            return
        }
        if editBill == nil && allBills.contains(where: { $0.bookingId == selectedBookingId && $0.year == year && $0.month == monthZero }) {
            validationError = "A bill for this month already exists."
            return
        }

        let calc = calculation
        let rent = Double(rentAmount) ?? 0
        let prev = Double(prevMeter) ?? 0
        let curr = Double(currMeter) ?? 0
        let rate = Double(ratePerUnit) ?? 0
        let maint = Double(maintenanceCharge) ?? 0
        let fee = Double(meterCharge) ?? 0
        let disc = Double(discount) ?? 0
        let fixedVal: Double? = useFixedElectricity ? max(0, Double(fixedElectricity) ?? 0) : nil

        if let b = editBill {
            b.month = monthZero
            b.year = year
            b.rentAmount = rent
            b.prevMeter = prev
            b.currMeter = curr
            b.unitsConsumed = calc.units
            b.ratePerUnit = rate
            b.elecCharge = calc.electricity
            b.fixedElectricityAmount = fixedVal
            b.maintenanceCharge = maint
            b.meterCharge = fee
            b.discount = disc
            b.totalPayable = calc.total
            b.balanceDue = RBBilling.outstanding(total: calc.total, paid: b.amountPaid)
            b.status = RBBilling.paymentStatus(total: calc.total, paid: b.amountPaid)
            b.updatedBy = actor
            b.updatedAt = now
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
                unitsConsumed: calc.units,
                ratePerUnit: rate,
                elecCharge: calc.electricity,
                fixedElectricityAmount: fixedVal,
                maintenanceCharge: maint,
                meterCharge: fee,
                discount: disc,
                totalPayable: calc.total,
                amountPaid: 0,
                balanceDue: calc.total,
                status: RBBilling.paymentStatus(total: calc.total, paid: 0),
                createdBy: actor,
                updatedBy: actor,
                createdAt: now,
                updatedAt: now
            ))
            if !useFixedElectricity, let rm = rooms.first(where: { $0.id == bk.roomId }), curr > rm.lastMeterReading {
                rm.lastMeterReading = curr
                rm.updatedAt = now
            }
        }

        try? context.save()
        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}

struct PastTenantDuesSheet: View {
    @Environment(\.dismiss) private var dismiss
    let buildingName: String
    let pastTenants: [RBBilling.PastTenantEntry]
    let pastDue: Double

    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]

    @State private var selectedEntryForPayment: RBBilling.PastTenantEntry?
    @State private var selectedTenantDetail: RBTenant?

    var body: some View {
        NavigationStack {
            List {
                if pastTenants.isEmpty {
                    Text("No past tenant dues.")
                        .foregroundStyle(RentBookTheme.mutedInk)
                } else {
                    Section {
                        HStack {
                            Text("Total due")
                                .font(.headline)
                            Spacer()
                            Text(RBFormat.inr(pastDue))
                                .font(.headline)
                                .foregroundStyle(pastDue < 0 ? RentBookTheme.paidGreenText : RentBookTheme.unpaidRedText)
                        }
                    }

                    Section(buildingName) {
                        ForEach(pastTenants) { entry in
                            let rm = rooms.first { $0.id == entry.booking.roomId }
                            let cust = tenants.first { $0.id == entry.booking.tenantId }
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Room \(rm?.roomNumber ?? "—")")
                                        .font(.subheadline.weight(.bold))
                                    if let c = cust {
                                        Button(c.fullName) {
                                            selectedTenantDetail = c
                                        }
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(RentBookTheme.primaryEmerald)
                                    } else {
                                        Text("Tenant")
                                            .font(.subheadline.weight(.semibold))
                                    }
                                    Spacer()
                                    Text(RBFormat.inr(entry.due))
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(entry.due < 0 ? RentBookTheme.paidGreenText : RentBookTheme.unpaidRedText)
                                }

                                HStack {
                                    Text("\(RBFormat.dateDisplay(entry.booking.startDate)) to \(entry.booking.moveOutDate.isEmpty ? "—" : RBFormat.dateDisplay(entry.booking.moveOutDate))")
                                        .font(.caption)
                                        .foregroundStyle(RentBookTheme.mutedInk)
                                    Spacer()
                                    Button("Save payment") {
                                        selectedEntryForPayment = entry
                                    }
                                    .font(.caption.weight(.semibold))
                                    .buttonStyle(.bordered)
                                    .tint(RentBookTheme.primaryEmerald)
                                }
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
            }
            .navigationTitle("Past tenant due")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $selectedTenantDetail) { t in
                TenantDetailSheet(tenant: t)
            }
            .sheet(item: $selectedEntryForPayment) { entry in
                let rm = rooms.first { $0.id == entry.booking.roomId }
                let cust = tenants.first { $0.id == entry.booking.tenantId }
                RecordStayPaymentSheet(
                    bookingId: entry.booking.id,
                    title: "Room \(rm?.roomNumber ?? "—") · \(cust?.fullName ?? "Tenant")",
                    due: entry.due
                )
            }
        }
    }
}

struct RecordStayPaymentSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let bookingId: String
    let title: String
    let due: Double

    @State private var amount = ""
    @State private var discount = "0"
    @State private var paidDate = Date()
    @State private var method = "Cash"
    @State private var note = ""
    @State private var errorMsg = ""

    private var discountVal: Double {
        max(0, Double(discount) ?? 0)
    }

    private var adjustedDue: Double {
        RBBilling.outstanding(total: due, paid: discountVal)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(title) {
                    TextField("Amount received ₹", text: $amount)
                        .keyboardType(.decimalPad)
                    TextField("Discount ₹", text: $discount)
                        .keyboardType(.decimalPad)
                    DatePicker("Date", selection: $paidDate, in: ...Date(), displayedComponents: .date)
                    Picker("Mode", selection: $method) {
                        ForEach(RentBookConstants.paymentModes, id: \.self) { m in
                            Text(m).tag(m)
                        }
                    }
                    TextField("Note (optional)", text: $note)
                }

                Section {
                    if discountVal > 0 {
                        LabeledContent("Due after discount", value: RBFormat.inr(adjustedDue))
                    }
                    if adjustedDue > 0 {
                        Button("Full \(RBFormat.inr(adjustedDue))") {
                            let clean = adjustedDue.truncatingRemainder(dividingBy: 1) == 0
                                ? String(Int64(adjustedDue))
                                : String(format: "%.2f", adjustedDue)
                            amount = clean
                        }
                        .foregroundStyle(RentBookTheme.primaryEmerald)
                    }
                }

                if !errorMsg.isEmpty {
                    Section {
                        Text(errorMsg)
                            .font(.caption)
                            .foregroundStyle(RentBookTheme.destructiveRed)
                    }
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle("Save payment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save payment") { save() } }
            }
        }
    }

    private func save() {
        let amt = Double(amount) ?? 0
        do {
            _ = try RentBookStoreHelper.recordStayPayment(
                context: context,
                bookingId: bookingId,
                amount: amt,
                discount: discountVal,
                paidOn: RBFormat.isoDate(paidDate),
                method: method,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                actor: sync.activeActorLabel(context: context)
            )
            sync.scheduleSyncAfterLocalEdit(context: context)
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct ReceiptPreviewSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let payment: RBPayment
    let bill: RBMonthlyBill
    let previousDue: Double

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]

    @State private var shareURLItem: AccountSyncSheet.IdentifiableURL?

    var body: some View {
        let bldg = buildings.first { $0.id == bill.buildingId }
        let room = rooms.first { $0.id == bill.roomId }
        let tenant = tenants.first { $0.id == bill.tenantId }
        let settings = RentBookStoreHelper.ensureSettings(context: context)

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 0) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("PAYMENT RECEIPT")
                                    .font(.caption2.weight(.bold))
                                    .opacity(0.85)
                                Text(bldg?.name ?? "RentBook")
                                    .font(.headline.weight(.bold))
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("Receipt #\(payment.receiptNo)")
                                    .font(.subheadline.weight(.bold))
                                Text(RBFormat.dateDisplay(payment.paymentDate))
                                    .font(.caption)
                                    .opacity(0.85)
                            }
                        }
                        .foregroundStyle(.white)
                        .padding(16)
                        .background(
                            LinearGradient(
                                colors: [RentBookTheme.heroStart, RentBookTheme.heroEnd],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                        VStack(spacing: 10) {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text("TENANT")
                                        .font(.caption2)
                                        .foregroundStyle(RentBookTheme.mutedInk)
                                    Text(tenant?.fullName ?? "Tenant")
                                        .font(.subheadline.weight(.bold))
                                }
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text("ROOM")
                                        .font(.caption2)
                                        .foregroundStyle(RentBookTheme.mutedInk)
                                    Text("Room \(room?.roomNumber ?? "—")")
                                        .font(.subheadline.weight(.bold))
                                }
                            }
                            Divider()
                            HStack {
                                Text("Amount Paid (\(payment.paymentMethod))")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(RentBookTheme.paidGreenText)
                                Spacer()
                                Text(RBFormat.inr(payment.amountReceived))
                                    .font(.title3.weight(.heavy))
                                    .foregroundStyle(RentBookTheme.paidGreenText)
                            }
                            HStack {
                                Text("Remaining Month Balance")
                                    .font(.caption.weight(.bold))
                                Spacer()
                                Text(RBFormat.inr(bill.balanceDue))
                                    .font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(bill.balanceDue > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.paidGreenText)
                        }
                        .padding(16)
                        .background(RentBookTheme.cardBg)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                    )

                    HStack(spacing: 10) {
                        Button {
                            let data = ReceiptRenderer.renderPDFData(
                                payment: payment,
                                bill: bill,
                                building: bldg,
                                room: room,
                                tenant: tenant,
                                settings: settings,
                                previousDue: previousDue
                            )
                            let url = FileManager.default.temporaryDirectory
                                .appendingPathComponent("Receipt-\(payment.receiptNo).pdf")
                            try? data.write(to: url)
                            shareURLItem = AccountSyncSheet.IdentifiableURL(url: url)
                        } label: {
                            Label("Share PDF", systemImage: "square.and.arrow.up")
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(RentBookTheme.primaryEmerald)

                        Button {
                            if let data = ReceiptRenderer.renderPNGData(
                                payment: payment,
                                bill: bill,
                                building: bldg,
                                room: room,
                                tenant: tenant,
                                settings: settings,
                                previousDue: previousDue
                            ) {
                                let url = FileManager.default.temporaryDirectory
                                    .appendingPathComponent("Receipt-\(payment.receiptNo).png")
                                try? data.write(to: url)
                                shareURLItem = AccountSyncSheet.IdentifiableURL(url: url)
                            }
                        } label: {
                            Label("PNG", systemImage: "photo")
                                .font(.subheadline.weight(.semibold))
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.bordered)
                        .tint(RentBookTheme.primaryEmerald)
                    }

                    if let phone = tenant?.contactNumber, !phone.isEmpty {
                        let text = ReceiptRenderer.buildReceiptText(
                            payment: payment,
                            bill: bill,
                            building: bldg,
                            room: room,
                            tenant: tenant,
                            settings: settings,
                            previousDue: previousDue
                        )
                        if let wa = RBBilling.whatsappURL(phone: phone, text: text) {
                            Link(destination: wa) {
                                Label("Send Receipt on WhatsApp", systemImage: "message.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.bordered)
                            .tint(RentBookTheme.successGreen)
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Receipt #\(payment.receiptNo)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $shareURLItem) { item in
                ShareSheet(items: [item.url])
            }
        }
    }
}
