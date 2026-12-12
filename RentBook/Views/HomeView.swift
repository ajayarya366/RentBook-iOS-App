import SwiftData
import SwiftUI

// MARK: - Shared Building & Room Editors, Room Actions/Details/History & Meter Readings

struct BuildingEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let building: RBBuilding?

    @State private var name = ""
    @State private var address = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Building Details") {
                    TextField("Building name *", text: $name)
                    TextField("Address (optional)", text: $address)
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle(building == nil ? "Add building" : "Edit building")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(building == nil ? "Add building" : "Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let b = building {
                    name = b.name
                    address = b.address
                }
            }
        }
    }

    private func save() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        let cleanAddress = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let now = RBFormat.nowMs()
        let actor = sync.activeActorLabel(context: context)

        if let b = building {
            b.name = cleanName
            b.address = cleanAddress
            b.updatedAt = now
        } else {
            let settings = RentBookStoreHelper.ensureSettings(context: context)
            context.insert(RBBuilding(
                name: cleanName,
                address: cleanAddress,
                defaultElecRate: settings.defaultElecRate,
                defaultMaintenance: 0,
                createdBy: actor,
                createdAt: now,
                updatedAt: now
            ))
        }
        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}

struct RoomEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let room: RBRoom?
    let defaultBuildingID: String

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]

    @State private var buildingId = ""
    @State private var roomNumber = ""
    @State private var rent = ""
    @State private var advanceDeposit = "0"
    @State private var electricityRate = "8"
    @State private var meterCharge = "0"
    @State private var type = "Single"
    @State private var initialReading = "0"

    var body: some View {
        NavigationStack {
            Form {
                Section("Room & Rent") {
                    if room == nil && buildings.count > 1 {
                        Picker("Building", selection: $buildingId) {
                            ForEach(buildings) { b in
                                Text(b.name).tag(b.id)
                            }
                        }
                    }
                    TextField("Room number *", text: $roomNumber)
                    Picker("Room type", selection: $type) {
                        ForEach(RentBookConstants.roomTypes, id: \.self) { t in
                            Text(t).tag(t)
                        }
                    }
                    HStack {
                        Text("Capacity")
                            .foregroundStyle(RentBookTheme.mutedInk)
                        Spacer()
                        Text("\(RentBookConstants.roomCapacity(for: type)) people")
                            .font(.subheadline.weight(.semibold))
                    }
                }

                Section("Charges & Meter") {
                    TextField("Monthly rent ₹ *", text: $rent)
                        .keyboardType(.decimalPad)
                    TextField("Advance deposit ₹", text: $advanceDeposit)
                        .keyboardType(.decimalPad)
                    TextField("Electricity ₹ / unit", text: $electricityRate)
                        .keyboardType(.decimalPad)
                    TextField("Monthly meter fee ₹", text: $meterCharge)
                        .keyboardType(.decimalPad)
                    if room == nil {
                        TextField("Starting meter reading", text: $initialReading)
                            .keyboardType(.decimalPad)
                    }
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle(room == nil ? "Add room" : "Edit Room \(room?.roomNumber ?? "")")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(room == nil ? "Add room" : "Save") { save() }
                        .disabled(
                            roomNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                            (Double(rent) ?? 0) <= 0 ||
                            buildingId.isEmpty
                        )
                }
            }
            .onAppear {
                if let r = room {
                    buildingId = r.buildingId
                    roomNumber = r.roomNumber
                    rent = RBFormat.inrCompact(r.rent)
                    advanceDeposit = RBFormat.inrCompact(r.advanceDeposit)
                    electricityRate = RBFormat.inrCompact(r.electricityRate)
                    meterCharge = RBFormat.inrCompact(r.meterCharge)
                    type = r.type
                } else {
                    buildingId = defaultBuildingID.isEmpty ? (buildings.first?.id ?? "") : defaultBuildingID
                    let bldg = buildings.first(where: { $0.id == buildingId })
                    let settings = RentBookStoreHelper.ensureSettings(context: context)
                    electricityRate = RBFormat.inrCompact(bldg?.defaultElecRate ?? settings.defaultElecRate)
                }
            }
        }
    }

    private func save() {
        let cleanNumber = roomNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        let rentVal = Double(rent) ?? 0
        guard !cleanNumber.isEmpty, rentVal > 0, !buildingId.isEmpty else { return }

        let advVal = max(0, Double(advanceDeposit) ?? 0)
        let rateVal = max(0, Double(electricityRate) ?? 8)
        let feeVal = max(0, Double(meterCharge) ?? 0)
        let capVal = RentBookConstants.roomCapacity(for: type)
        let now = RBFormat.nowMs()
        let actor = sync.activeActorLabel(context: context)

        if let r = room {
            r.buildingId = buildingId
            r.roomNumber = cleanNumber
            r.rent = rentVal
            r.advanceDeposit = advVal
            r.electricityRate = rateVal
            r.meterCharge = feeVal
            r.type = type
            r.capacity = capVal
            r.updatedAt = now
            try? context.save()
            RentBookStoreHelper.syncRoomChargesToOpenBills(context: context, room: r, actor: actor)
        } else {
            context.insert(RBRoom(
                buildingId: buildingId,
                roomNumber: cleanNumber,
                rent: rentVal,
                advanceDeposit: advVal,
                electricityRate: rateVal,
                meterCharge: feeVal,
                type: type,
                capacity: capVal,
                status: "Available",
                lastMeterReading: Double(initialReading) ?? 0,
                createdAt: now,
                updatedAt: now
            ))
        }
        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}

struct RoomActionsSheet: View {
    @Environment(\.dismiss) private var dismiss

    let room: RBRoom
    let building: RBBuilding?
    let onNavigateToBill: (String) -> Void

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }) private var allBuildings: [RBBuilding]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]
    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var bills: [RBMonthlyBill]

    @State private var showBookRoom = false
    @State private var showAllMonthReadings = false
    @State private var showGenerateBill = false
    @State private var showRoomDetails = false
    @State private var showVacantRoom = false
    @State private var tenantToInspect: RBTenant?
    @State private var bookingToRemove: RBBooking?

    private var activeRoomTenants: [RBBooking] {
        RBBilling.roomTenants(bookings, roomId: room.id)
    }

    private var isEmpty: Bool {
        RBBilling.isRoomEmpty(roomId: room.id, bookings: bookings)
    }

    private var effectiveBuilding: RBBuilding? {
        building ?? allBuildings.first { $0.id == room.buildingId }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Room \(room.roomNumber)")
                                .font(.title3.weight(.bold))
                            Text("\(building?.name ?? "Building") · \(room.type)")
                                .font(.caption)
                                .foregroundStyle(RentBookTheme.mutedInk)
                        }
                        Spacer()
                        StatusPill(
                            text: isEmpty ? "Available" : "Occupied",
                            style: isEmpty ? .emerald : .green
                        )
                    }

                    HStack(spacing: 12) {
                        detailChip(label: "Rent", value: RBFormat.inr(room.rent))
                        detailChip(label: "Rate", value: "\(RBFormat.inr(room.electricityRate))/u")
                        detailChip(label: "Tenants", value: "\(activeRoomTenants.count) staying")
                    }
                    .padding(.vertical, 4)
                }

                if !activeRoomTenants.isEmpty {
                    Section("Current tenants") {
                        ForEach(activeRoomTenants) { bk in
                            let tenant = tenants.first { $0.id == bk.tenantId }
                            HStack(spacing: 12) {
                                TenantAvatarView(
                                    name: tenant?.fullName ?? "Tenant",
                                    photoData: tenant?.photoData,
                                    size: 40
                                )
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(tenant?.fullName ?? "Tenant")
                                            .font(.subheadline.weight(.semibold))
                                        if RBBilling.isPrimaryBilling(bk) {
                                            StatusPill(text: "Primary", style: .emerald)
                                        }
                                    }
                                    Text("Since \(RBFormat.dateDisplay(bk.startDate))")
                                        .font(.caption)
                                        .foregroundStyle(RentBookTheme.mutedInk)
                                }
                                Spacer()
                                Button("Remove") {
                                    bookingToRemove = bk
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(RentBookTheme.destructiveRed)
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                }

                Section("Actions") {
                    if isEmpty {
                        Button {
                            showBookRoom = true
                        } label: {
                            Label("Book room", systemImage: "key.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(RentBookTheme.primaryEmerald)
                        }
                    }

                    Button {
                        showBookRoom = true
                    } label: {
                        Label("Add tenant", systemImage: "person.badge.plus")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(RentBookTheme.primaryEmerald)
                    }

                    Button {
                        showAllMonthReadings = true
                    } label: {
                        Label("All month readings", systemImage: "tablecells")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(RentBookTheme.primaryEmerald)
                    }

                    if !isEmpty {
                        Button {
                            showGenerateBill = true
                        } label: {
                            Label("Generate bill", systemImage: "doc.text.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(RentBookTheme.primaryEmerald)
                        }

                        Button {
                            showVacantRoom = true
                        } label: {
                            Label("Vacant room", systemImage: "door.left.hand.open")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(RentBookTheme.destructiveRed)
                        }
                    }

                    Button {
                        showRoomDetails = true
                    } label: {
                        Label("Room details", systemImage: "info.circle")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(RentBookTheme.ink)
                    }
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle("Room \(room.roomNumber)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showBookRoom) {
                BookingEditorSheet(
                    booking: nil,
                    preBuildingID: room.buildingId,
                    preRoomID: room.id,
                    addAsRoommate: !isEmpty
                )
            }
            .sheet(isPresented: $showAllMonthReadings) {
                if let bldg = effectiveBuilding {
                    MeterReadingHistorySheet(building: bldg, scopedRoomID: room.id)
                }
            }
            .sheet(isPresented: $showGenerateBill) {
                BillEditorSheet(editBill: nil, preRoomID: room.id)
            }
            .sheet(isPresented: $showRoomDetails) {
                RoomDetailsSheet(
                    room: room,
                    building: building,
                    onNavigateToBill: { billID in
                        dismiss()
                        onNavigateToBill(billID)
                    }
                )
            }
            .sheet(isPresented: $showVacantRoom) {
                VacantRoomSheet(room: room)
            }
            .sheet(item: $tenantToInspect) { tenant in
                TenantDetailSheet(tenant: tenant)
            }
            .sheet(item: $bookingToRemove) { bk in
                RemoveRoomTenantSheet(booking: bk, tenant: tenants.first { $0.id == bk.tenantId })
            }
        }
    }

    private func detailChip(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(RentBookTheme.mutedInk)
            Text(value)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(RentBookTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(RentBookTheme.canvasBg)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct RoomDetailsSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let room: RBRoom
    let building: RBBuilding?
    let onNavigateToBill: (String) -> Void

    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]
    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var bills: [RBMonthlyBill]
    @Query(filter: #Predicate<RBBookingDeposit> { $0.deletedAt == nil }) private var bookingDeposits: [RBBookingDeposit]

    @State private var showEditRoom = false
    @State private var showEditElectricity = false
    @State private var showHistory = false
    @State private var showDepositBreakdown = false
    @State private var showAddDeposit = false
    @State private var confirmDelete = false
    @State private var deleteBlocked = false
    @State private var selectedTenant: RBTenant?

    private var activeRoomTenants: [RBBooking] {
        RBBilling.roomTenants(bookings, roomId: room.id)
    }

    private var primaryBooking: RBBooking? {
        activeRoomTenants.first(where: { RBBilling.isPrimaryBilling($0) })
    }

    private var roomBills: [RBMonthlyBill] {
        bills
            .filter { $0.roomId == room.id }
            .sorted { ($0.year, $0.month, $0.createdAt) > ($1.year, $1.month, $1.createdAt) }
    }

    var body: some View {
        let primaryTenant = primaryBooking.flatMap { bk in tenants.first { $0.id == bk.tenantId } }
        let extraDeposits = primaryBooking.map { bk in bookingDeposits.filter { $0.bookingId == bk.id } } ?? []
        let depositSummary = primaryBooking.map { RBBilling.bookingDeposits(booking: $0, extra: extraDeposits) }

        NavigationStack {
            List {
                Section("Room") {
                    HStack {
                        StatusPill(
                            text: activeRoomTenants.isEmpty ? "Available" : "Occupied",
                            style: activeRoomTenants.isEmpty ? .emerald : .green
                        )
                        Spacer()
                        Text(room.type)
                            .font(.subheadline)
                            .foregroundStyle(RentBookTheme.mutedInk)
                        Button {
                            showEditRoom = true
                        } label: {
                            Label("Edit", systemImage: "pencil")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                    }

                    if let bk = primaryBooking, let summary = depositSummary {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Starting date- \(RBFormat.dateDisplay(bk.startDate)) · By \(primaryTenant?.fullName ?? "—")")
                                .font(.caption)
                                .foregroundStyle(RentBookTheme.mutedInk)
                            HStack(spacing: 4) {
                                Text("Paid deposit-")
                                    .font(.subheadline)
                                    .foregroundStyle(RentBookTheme.mutedInk)
                                Button {
                                    showDepositBreakdown = true
                                } label: {
                                    Text(RBFormat.inr(summary.total))
                                        .font(.subheadline.weight(.bold))
                                        .underline()
                                        .foregroundStyle(RentBookTheme.primaryEmerald)
                                }
                                Spacer()
                                Button {
                                    showAddDeposit = true
                                } label: {
                                    Label("Add deposit", systemImage: "plus")
                                        .font(.caption.weight(.semibold))
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("Current tenants") {
                    if activeRoomTenants.isEmpty {
                        Text("No one staying right now.")
                            .foregroundStyle(RentBookTheme.mutedInk)
                    } else {
                        ForEach(activeRoomTenants) { bk in
                            let ten = tenants.first { $0.id == bk.tenantId }
                            HStack {
                                if let t = ten {
                                    Button {
                                        selectedTenant = t
                                    } label: {
                                        Text(t.fullName)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(RentBookTheme.primaryEmerald)
                                    }
                                } else {
                                    Text("Tenant")
                                        .font(.subheadline.weight(.medium))
                                }
                                Spacer()
                                Text("since \(RBFormat.dateDisplay(bk.startDate))")
                                    .font(.caption)
                                    .foregroundStyle(RentBookTheme.mutedInk)
                            }
                        }
                    }
                }

                Section("Electricity billing") {
                    if let bk = primaryBooking, bk.electricityMode == "fixed" {
                        LabeledContent("Electricity bill type", value: "Fixed light bill")
                        LabeledContent("Fixed monthly amount", value: RBFormat.inr(bk.fixedElectricityAmount))
                    } else {
                        LabeledContent("Electricity bill type", value: "Meter reading")
                        LabeledContent("Rate per unit", value: "\(RBFormat.inr(room.electricityRate))/unit")
                        LabeledContent("Last meter reading", value: RBFormat.numberCompact(room.lastMeterReading))
                    }
                    if room.meterCharge > 0 {
                        LabeledContent("Monthly meter fee", value: RBFormat.inr(room.meterCharge))
                    }

                    Button {
                        showEditElectricity = true
                    } label: {
                        Label("Electricity bill type", systemImage: "bolt.circle")
                            .foregroundStyle(RentBookTheme.primaryEmerald)
                    }
                }

                Section {
                    Button {
                        showHistory = true
                    } label: {
                        Label("History & payment ledger", systemImage: "clock.arrow.circlepath")
                            .foregroundStyle(RentBookTheme.primaryEmerald)
                    }
                }

                if !roomBills.isEmpty {
                    Section("Recent bills") {
                        ForEach(roomBills.prefix(6)) { bill in
                            Button {
                                onNavigateToBill(bill.id)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(RBFormat.monthTitle(monthZeroBased: bill.month, year: bill.year))
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(RentBookTheme.ink)
                                        Text("Total \(RBFormat.inr(bill.totalPayable))")
                                            .font(.caption)
                                            .foregroundStyle(RentBookTheme.mutedInk)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 3) {
                                        Text("Due \(RBFormat.inr(bill.balanceDue))")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(bill.balanceDue > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.paidGreenText)
                                        StatusPill(
                                            text: bill.status,
                                            style: bill.status == "Paid" ? .green : (bill.status == "Partial" ? .amber : .red)
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle("Room \(room.roomNumber) Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItemGroup(placement: .primaryAction) {
                    Button("Edit") { showEditRoom = true }
                    Button(role: .destructive) {
                        let hasHistory = bookings.contains { $0.roomId == room.id } || bills.contains { $0.roomId == room.id }
                        if hasHistory {
                            deleteBlocked = true
                        } else {
                            confirmDelete = true
                        }
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
            .sheet(isPresented: $showEditRoom) {
                RoomEditorSheet(room: room, defaultBuildingID: room.buildingId)
            }
            .sheet(isPresented: $showEditElectricity) {
                EditElectricityBillingSheet(room: room, activePrimaryBooking: primaryBooking)
            }
            .sheet(isPresented: $showHistory) {
                RoomHistorySheet(room: room)
            }
            .sheet(isPresented: $showDepositBreakdown) {
                if let bk = primaryBooking {
                    let extras = bookingDeposits.filter { $0.bookingId == bk.id }
                    let summary = RBBilling.bookingDeposits(booking: bk, extra: extras)
                    PaidDepositBreakdownSheet(entries: summary.entries, total: summary.total)
                }
            }
            .sheet(isPresented: $showAddDeposit) {
                if let bk = primaryBooking {
                    AddDepositSheet(booking: bk)
                }
            }
            .sheet(item: $selectedTenant) { ten in
                TenantDetailSheet(tenant: ten)
            }
            .alert("Cannot Delete Room", isPresented: $deleteBlocked) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Rooms with active stays or past bills/bookings cannot be deleted.")
            }
            .confirmationDialog("Delete Room \(room.roomNumber)?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete Room", role: .destructive) {
                    room.deletedAt = RBFormat.nowMs()
                    room.updatedAt = RBFormat.nowMs()
                    sync.scheduleSyncAfterLocalEdit(context: context)
                    dismiss()
                }
            }
        }
    }
}

struct EditElectricityBillingSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let room: RBRoom
    let activePrimaryBooking: RBBooking?

    @State private var mode = "meter" // meter | fixed
    @State private var unitRate = "8"
    @State private var fixedAmount = "0"
    @State private var meterCharge = "0"

    var body: some View {
        NavigationStack {
            Form {
                if activePrimaryBooking != nil {
                    Section("Electricity bill type") {
                        Picker("Electricity bill type", selection: $mode) {
                            Text("Meter reading").tag("meter")
                            Text("Fixed light bill").tag("fixed")
                        }
                        .pickerStyle(.segmented)
                    }
                }

                Section("Rates & Monthly Meter Fee") {
                    if mode == "fixed" && activePrimaryBooking != nil {
                        TextField("Fixed monthly light bill ₹", text: $fixedAmount)
                            .keyboardType(.decimalPad)
                    } else {
                        TextField("Electricity ₹ / unit", text: $unitRate)
                            .keyboardType(.decimalPad)
                    }
                    TextField("Monthly meter fee ₹", text: $meterCharge)
                        .keyboardType(.decimalPad)
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle("Electricity bill type")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() } }
            }
            .onAppear {
                mode = activePrimaryBooking?.electricityMode == "fixed" ? "fixed" : "meter"
                unitRate = RBFormat.inrCompact(room.electricityRate)
                fixedAmount = RBFormat.inrCompact(activePrimaryBooking?.fixedElectricityAmount ?? 0)
                meterCharge = RBFormat.inrCompact(room.meterCharge)
            }
        }
    }

    private func save() {
        let now = RBFormat.nowMs()
        let actor = sync.activeActorLabel(context: context)
        room.electricityRate = max(0, Double(unitRate) ?? room.electricityRate)
        room.meterCharge = max(0, Double(meterCharge) ?? 0)
        room.updatedAt = now

        if let bk = activePrimaryBooking {
            bk.electricityMode = mode
            bk.fixedElectricityAmount = mode == "fixed" ? max(0, Double(fixedAmount) ?? 0) : 0
            bk.updatedAt = now
        }

        try? context.save()
        RentBookStoreHelper.syncRoomChargesToOpenBills(context: context, room: room, actor: actor)
        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}

struct RoomHistorySheet: View {
    @Environment(\.dismiss) private var dismiss

    let room: RBRoom

    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]
    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var bills: [RBMonthlyBill]
    @Query(filter: #Predicate<RBPayment> { $0.deletedAt == nil }) private var payments: [RBPayment]

    @State private var selectedStayId = "ALL"

    private var stays: [(booking: RBBooking, residents: [RBBooking])] {
        RBBilling.roomHistory(bookings, roomId: room.id)
    }

    private struct LedgerDisplayRow: Identifiable {
        let id: String
        let lightBill: Double
        let rent: Double
        let maintenance: Double
        let lastDue: Double
        let paidTotal: Double
        let paidDetails: String
        let currentDue: Double
        let monthTitle: String
    }

    private var ledgerRows: [LedgerDisplayRow] {
        let entries = RBBilling.roomLedger(
            roomId: room.id,
            bills: bills,
            payments: payments,
            bookingId: selectedStayId == "ALL" ? "" : selectedStayId
        )
        return entries.map { entry in
            let details = entry.payments.map { p in
                "\(RBFormat.inr(p.amountReceived)) · \(RBFormat.dateDisplay(p.paymentDate))"
            }.joined(separator: "\n")
            return LedgerDisplayRow(
                id: entry.id,
                lightBill: RBBilling.round2(entry.light + entry.meterCharge),
                rent: entry.rent,
                maintenance: entry.maintenance,
                lastDue: entry.lastDue,
                paidTotal: entry.paid,
                paidDetails: details,
                currentDue: entry.runningDue,
                monthTitle: RBFormat.monthTitle(monthKey: entry.month)
            )
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !stays.isEmpty {
                        Picker("Stay", selection: $selectedStayId) {
                            Text("All stays").tag("ALL")
                            ForEach(stays, id: \.booking.id) { entry in
                                let stay = entry.booking
                                let tName = tenants.first(where: { $0.id == stay.tenantId })?.fullName ?? "Tenant"
                                Text("\(tName) (\(RBFormat.dateDisplay(stay.startDate)))").tag(stay.id)
                            }
                        }
                        .pickerStyle(.menu)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RentBookTheme.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    Text("Stays")
                        .font(.headline)

                    if stays.isEmpty {
                        EmptyPromptCard(
                            systemImage: "clock",
                            title: "No history yet",
                            message: "Bookings and monthly rent ledger for Room \(room.roomNumber) will appear here."
                        )
                    } else {
                        ForEach(stays, id: \.booking.id) { entry in
                            let stay = entry.booking
                            let primaryName = tenants.first(where: { $0.id == stay.tenantId })?.fullName ?? "Tenant"
                            let coNames = entry.residents
                                .compactMap { r in tenants.first(where: { $0.id == r.tenantId })?.fullName }
                                .joined(separator: ", ")
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(coNames.isEmpty ? primaryName : "\(primaryName) (\(coNames))")
                                        .font(.subheadline.weight(.bold))
                                    Spacer()
                                    StatusPill(
                                        text: stay.status,
                                        style: stay.status == "Active" ? .green : .neutral
                                    )
                                }
                                Text("\(RBFormat.dateDisplay(stay.startDate)) → \(stay.moveOutDate.isEmpty ? "Present" : RBFormat.dateDisplay(stay.moveOutDate)) · Deposit \(RBFormat.inr(stay.advanceDeposit))")
                                    .font(.caption)
                                    .foregroundStyle(RentBookTheme.mutedInk)
                                if !stay.vacateNotes.isEmpty {
                                    Text(stay.vacateNotes)
                                        .font(.caption)
                                        .foregroundStyle(RentBookTheme.mutedInk)
                                }
                            }
                            .padding(12)
                            .background(RentBookTheme.cardBg)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                            )
                        }
                    }

                    Text("Ledger")
                        .font(.headline)
                        .padding(.top, 4)

                    if ledgerRows.isEmpty {
                        Text("No monthly bills recorded yet.")
                            .font(.subheadline)
                            .foregroundStyle(RentBookTheme.mutedInk)
                    } else {
                        ScrollView(.horizontal, showsIndicators: true) {
                            VStack(spacing: 0) {
                                HStack(spacing: 0) {
                                    ledgerHeaderCell("Light bill", width: 92)
                                    ledgerHeaderCell("Rent", width: 108)
                                    ledgerHeaderCell("Last due", width: 92)
                                    ledgerHeaderCell("Paid amount", width: 174)
                                    ledgerHeaderCell("Current due", width: 98)
                                    ledgerHeaderCell("Month", width: 118)
                                }
                                .background(RentBookTheme.secondaryMint)

                                ForEach(ledgerRows) { row in
                                    HStack(alignment: .top, spacing: 0) {
                                        ledgerCell(RBFormat.inr(row.lightBill), width: 92)
                                        ledgerCell(
                                            row.maintenance > 0
                                                ? "\(RBFormat.inr(row.rent))\nMaint. \(RBFormat.inr(row.maintenance))"
                                                : RBFormat.inr(row.rent),
                                            width: 108
                                        )
                                        ledgerCell(
                                            RBFormat.inr(row.lastDue),
                                            width: 92,
                                            color: row.lastDue < 0 ? RentBookTheme.paidGreenText : (row.lastDue > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.ink)
                                        )
                                        ledgerCell(
                                            row.paidDetails.isEmpty
                                                ? RBFormat.inr(row.paidTotal)
                                                : "\(RBFormat.inr(row.paidTotal))\n\(row.paidDetails)",
                                            width: 174
                                        )
                                        ledgerCell(
                                            RBFormat.inr(row.currentDue),
                                            width: 98,
                                            color: row.currentDue < 0 ? RentBookTheme.paidGreenText : (row.currentDue > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.ink)
                                        )
                                        ledgerCell(row.monthTitle, width: 118)
                                    }
                                    .background(RentBookTheme.cardBg)
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                            )
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Room \(room.roomNumber) History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func ledgerHeaderCell(_ text: String, width: CGFloat) -> some View {
        Text(text)
            .font(.caption.weight(.bold))
            .foregroundStyle(RentBookTheme.secondaryInk)
            .frame(width: width, alignment: .leading)
            .padding(10)
            .overlay(Rectangle().stroke(RentBookTheme.borderWarm, lineWidth: 0.5))
    }

    private func ledgerCell(_ text: String, width: CGFloat, color: Color = RentBookTheme.ink) -> some View {
        Text(text)
            .font(.caption.weight(.medium))
            .foregroundStyle(color)
            .frame(width: width, alignment: .leading)
            .padding(10)
            .overlay(Rectangle().stroke(RentBookTheme.borderWarm, lineWidth: 0.5))
    }
}

struct RemoveRoomTenantSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let booking: RBBooking
    let tenant: RBTenant?

    @State private var moveOutDate = Date()
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Removing \(tenant?.fullName ?? "Tenant")") {
                    DatePicker("Move-out date", selection: $moveOutDate, displayedComponents: .date)
                    TextField("Settlement / reason note (optional)", text: $note)
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle("Remove tenant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm Remove", role: .destructive) { removeTenant() }
                }
            }
        }
    }

    private func removeTenant() {
        let now = RBFormat.nowMs()
        let actor = sync.activeActorLabel(context: context)
        booking.status = "Ended"
        booking.moveOutDate = RBFormat.isoDate(moveOutDate)
        booking.vacateNotes = note.trimmingCharacters(in: .whitespacesAndNewlines)
        booking.vacatedBy = actor
        booking.updatedAt = now
        try? context.save()
        RentBookStoreHelper.recalculateRoomStatus(context: context, roomId: booking.roomId)
        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}

struct PaidDepositBreakdownSheet: View {
    @Environment(\.dismiss) private var dismiss
    let entries: [RBBilling.BookingDepositEntry]
    let total: Double

    var body: some View {
        NavigationStack {
            List {
                if entries.isEmpty {
                    Text("No deposits paid.")
                        .foregroundStyle(RentBookTheme.mutedInk)
                } else {
                    ForEach(entries) { entry in
                        HStack {
                            Text(RBFormat.inr(entry.amount))
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("(\(entry.method) · \(RBFormat.dateDisplay(entry.paidOn)))")
                                .font(.caption)
                                .foregroundStyle(RentBookTheme.mutedInk)
                        }
                    }
                }
                Section {
                    HStack {
                        Text("Total")
                            .font(.subheadline.weight(.bold))
                        Spacer()
                        Text(RBFormat.inr(total))
                            .font(.subheadline.weight(.bold))
                    }
                }
            }
            .navigationTitle("Paid deposit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}

struct AddDepositSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let booking: RBBooking

    @State private var amount = ""
    @State private var paidDate = Date()
    @State private var method = "Cash"
    @State private var errText = ""

    private var startDayDate: Date {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        return df.date(from: booking.startDate) ?? Date()
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Add deposit") {
                    TextField("Paid deposit ₹", text: $amount)
                        .keyboardType(.decimalPad)
                    DatePicker("Date", selection: $paidDate, in: startDayDate...Date(), displayedComponents: .date)
                    Picker("Mode", selection: $method) {
                        Text("Cash").tag("Cash")
                        Text("Online").tag("Online")
                    }
                }
                if !errText.isEmpty {
                    Section {
                        Text(errText)
                            .font(.caption)
                            .foregroundStyle(RentBookTheme.destructiveRed)
                    }
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle("Add deposit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save deposit") { save() } }
            }
        }
    }

    private func save() {
        let amt = RBBilling.round2(Double(amount) ?? 0)
        let paidIso = RBFormat.isoDate(paidDate)
        let today = RBFormat.isoDate()
        guard amt.isFinite, amt > 0 else {
            errText = "Enter a valid deposit amount"
            return
        }
        guard paidIso >= booking.startDate, paidIso <= today else {
            errText = "Choose a deposit date between the starting date and today"
            return
        }
        let now = RBFormat.nowMs()
        context.insert(RBBookingDeposit(
            bookingId: booking.id,
            amount: amt,
            paidOn: paidIso,
            method: method,
            createdAt: now,
            updatedAt: now
        ))
        try? context.save()
        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}

struct VacantRoomSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let room: RBRoom

    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]

    @State private var periodChoice = "" // "" | "today" | "month_end"
    @State private var currentReading = ""
    @State private var errorMsg = ""

    private var activeStays: [RBBooking] {
        RBBilling.roomTenants(bookings, roomId: room.id)
    }

    private var primaryStay: RBBooking? {
        activeStays.first(where: { RBBilling.isPrimaryBilling($0) })
    }

    var body: some View {
        let today = RBFormat.isoDate()
        let selectedPeriod = RBBilling.VacancyBillPeriod(rawValue: periodChoice)
        let primaryTenant = primaryStay.flatMap { bk in tenants.first { $0.id == bk.tenantId } }
        let rentPreview = primaryStay.flatMap { bk in
            selectedPeriod.map { RBBilling.vacancyBillCharge(monthly: room.rent, joining: bk.startDate, prorate: bk.prorateFirstMonth, todayIso: today, period: $0) }
        }
        let fixedPreview = (primaryStay?.electricityMode == "fixed" ? primaryStay : nil).flatMap { bk in
            selectedPeriod.map { RBBilling.vacancyFixedElectricity(monthly: bk.fixedElectricityAmount, joining: bk.startDate, todayIso: today, period: $0) }
        }
        let numReading = Double(currentReading.trimmingCharacters(in: .whitespacesAndNewlines))
        let canConfirm = selectedPeriod != nil && (numReading ?? -1) >= 0

        NavigationStack {
            Form {
                Section("Mark room \(room.roomNumber) vacant?") {
                    let names = activeStays.compactMap { bk in tenants.first(where: { $0.id == bk.tenantId })?.fullName }
                    Text(names.isEmpty
                         ? "The tenants stop staying in this room from today. Earlier bills and payments remain unchanged."
                         : "\(names.joined(separator: ", ")) \(names.count == 1 ? "stops" : "stop") staying in room \(room.roomNumber) from today. Earlier bills and payments remain unchanged.")
                        .font(.caption)
                        .foregroundStyle(RentBookTheme.mutedInk)
                }

                Section("Final bill details") {
                    Picker("Bill period", selection: $periodChoice) {
                        Text("Choose bill period").tag("")
                        Text("Till today").tag("today")
                        Text("Till end of the month").tag("month_end")
                    }
                    TextField("Current meter reading", text: $currentReading)
                        .keyboardType(.decimalPad)
                }

                if let prev = rentPreview {
                    Section("Final bill for \(primaryTenant?.fullName ?? "Tenant") · Till \(RBFormat.dateDisplay(prev.through))") {
                        LabeledContent("Rent", value: RBFormat.inr(prev.amount))
                        if let fp = fixedPreview {
                            LabeledContent("Fixed electricity", value: RBFormat.inr(fp.amount))
                        }
                    }
                } else if primaryStay == nil {
                    Section {
                        Text("There is no current billing tenant. Only the reading and departure will be saved.")
                            .font(.caption)
                            .foregroundStyle(RentBookTheme.mutedInk)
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
            .navigationTitle("Vacant Room \(room.roomNumber)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Mark vacant", role: .destructive) { vacateAll() }
                        .disabled(!canConfirm)
                }
            }
        }
    }

    private func vacateAll() {
        guard let p = RBBilling.VacancyBillPeriod(rawValue: periodChoice),
              let val = Double(currentReading.trimmingCharacters(in: .whitespacesAndNewlines)),
              val >= 0 else {
            errorMsg = "Choose a bill period and enter the current meter reading."
            return
        }
        do {
            _ = try RentBookStoreHelper.vacateRoomWithFinalBill(
                context: context,
                roomId: room.id,
                period: p,
                currentReading: val,
                todayIso: RBFormat.isoDate(),
                actor: sync.activeActorLabel(context: context)
            )
            sync.scheduleSyncAfterLocalEdit(context: context)
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct MeterReadingsSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let building: RBBuilding

    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var allRooms: [RBRoom]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]
    @Query(filter: #Predicate<RBMeterReading> { $0.deletedAt == nil }) private var readings: [RBMeterReading]
    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var allBills: [RBMonthlyBill]

    @State private var readingDate = Date()
    @State private var roomSearchText = ""
    @State private var currDrafts: [String: String] = [:]
    @State private var savedWhatsAppKey: String?
    @State private var savedStatusBanner: String?
    @State private var showHistorySheet = false
    @State private var validationAlert: String?

    private var buildingRooms: [RBRoom] {
        allRooms
            .filter { $0.buildingId == building.id }
            .sorted { $0.roomNumber.localizedStandardCompare($1.roomNumber) == .orderedAscending }
    }

    private var visibleRooms: [RBRoom] {
        let q = roomSearchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return buildingRooms }
        return buildingRooms.filter { $0.roomNumber.lowercased().contains(q) }
    }

    private var currentMonthKey: String {
        RBFormat.monthKey(readingDate)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(spacing: 10) {
                        DatePicker("Reading date", selection: $readingDate, in: ...Date(), displayedComponents: .date)
                            .font(.subheadline.weight(.semibold))

                        Text("Billing month: \(RBFormat.monthTitle(monthKey: currentMonthKey))")
                            .font(.caption)
                            .foregroundStyle(RentBookTheme.mutedInk)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Button {
                            showHistorySheet = true
                        } label: {
                            Label("All month readings", systemImage: "tablecells")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(RentBookTheme.primaryEmerald)
                    }
                    .padding(14)
                    .background(RentBookTheme.cardBg)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                    )

                    if !buildingRooms.isEmpty {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(RentBookTheme.mutedInk)
                            TextField("Search room number", text: $roomSearchText)
                                .textInputAutocapitalization(.never)
                            if !roomSearchText.isEmpty {
                                Button {
                                    roomSearchText = ""
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(RentBookTheme.mutedInk)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(RentBookTheme.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                        )
                    }

                    if let banner = savedStatusBanner {
                        Text(banner)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(RentBookTheme.secondaryInk)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RentBookTheme.secondaryMint)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }

                    if buildingRooms.isEmpty {
                        EmptyPromptCard(
                            systemImage: "bolt.slash",
                            title: "No rooms in \(building.name)",
                            message: "Add rooms to this building before recording meter readings."
                        )
                    } else if visibleRooms.isEmpty {
                        EmptyPromptCard(
                            systemImage: "magnifyingglass",
                            title: "No room matches \"\(roomSearchText.trimmingCharacters(in: .whitespacesAndNewlines))\"",
                            message: "Try a different room number."
                        )
                    } else {
                        ForEach(visibleRooms) { room in
                            roomMeterCard(room)
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Meter readings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onChange(of: readingDate) { _, _ in
                savedStatusBanner = nil
            }
            .sheet(isPresented: $showHistorySheet) {
                MeterReadingHistorySheet(building: building)
            }
            .alert("Invalid Meter Reading", isPresented: Binding(
                get: { validationAlert != nil },
                set: { if !$0 { validationAlert = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(validationAlert ?? "")
            }
        }
    }

    private func roomMeterCard(_ room: RBRoom) -> some View {
        let activeTenants = RBBilling.roomTenants(bookings, roomId: room.id)
        let primaryBooking = activeTenants.first(where: { RBBilling.isPrimaryBilling($0) })
        let primaryTenant = primaryBooking.flatMap { bk in tenants.first(where: { $0.id == bk.tenantId }) }
        let occupantNames = activeTenants.compactMap { bk in tenants.first(where: { $0.id == bk.tenantId })?.fullName }.joined(separator: ", ")

        let existing = readings.first { $0.roomId == room.id && $0.monthKey == currentMonthKey }
        let prevVal = RBBilling.priorMeterReading(readings: readings, roomId: room.id, monthKey: currentMonthKey)
        let draftKey = "\(room.id):\(currentMonthKey)"
        let defaultCurrStr = existing.map { RBFormat.plainNumber($0.currReading) } ?? ""
        let draftStr = currDrafts[draftKey] ?? defaultCurrStr
        let trimmedDraft = draftStr.trimmingCharacters(in: .whitespacesAndNewlines)
        let parsedCurr = trimmedDraft.isEmpty ? nil : Double(trimmedDraft)
        let isValidInput = parsedCurr.map { $0.isFinite && $0 >= prevVal } ?? false
        let units = parsedCurr.map { max(0, RBBilling.round2($0 - prevVal)) } ?? 0

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Room \(room.roomNumber)")
                        .font(.headline)
                    Text(occupantNames.isEmpty ? "Vacant room" : occupantNames)
                        .font(.caption)
                        .foregroundStyle(RentBookTheme.mutedInk)
                }
                Spacer()
                if let ex = existing, !ex.readingDate.isEmpty {
                    StatusPill(text: "Written on \(RBFormat.dateDisplay(ex.readingDate))", style: .green)
                } else if existing != nil {
                    StatusPill(text: "Saved for \(currentMonthKey)", style: .green)
                } else {
                    StatusPill(text: "Not saved yet", style: .neutral)
                }
            }

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Previous")
                        .font(.caption2)
                        .foregroundStyle(RentBookTheme.mutedInk)
                    Text(RBFormat.numberCompact(prevVal))
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                }
                .frame(width: 78, alignment: .leading)

                TextField("Enter reading", text: Binding(
                    get: { currDrafts[draftKey] ?? defaultCurrStr },
                    set: { currDrafts[draftKey] = $0 }
                ))
                .keyboardType(.decimalPad)
                .textFieldStyle(.roundedBorder)

                Button("Save") {
                    if let val = parsedCurr {
                        saveReading(room: room, prev: prevVal, curr: val, draftKey: draftKey, primaryBooking: primaryBooking)
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(RentBookTheme.primaryEmerald)
                .disabled(!isValidInput)
            }

            if !trimmedDraft.isEmpty && !isValidInput {
                Text("Reading must be \(RBFormat.numberCompact(prevVal)) or more")
                    .font(.caption2)
                    .foregroundStyle(RentBookTheme.destructiveRed)
            }

            HStack {
                Text("Units: \(RBFormat.numberCompact(units)) · Rate \(RBFormat.inr(room.electricityRate))/u")
                    .font(.caption)
                    .foregroundStyle(RentBookTheme.mutedInk)
                Spacer()
                if let bk = primaryBooking, bk.electricityMode == "fixed" {
                    Text("Fixed \(RBFormat.inr(bk.fixedElectricityAmount))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(RentBookTheme.secondaryInk)
                }
            }

            if savedWhatsAppKey == draftKey,
               let tenant = primaryTenant,
               let bkId = primaryBooking?.id,
               let bill = allBills.first(where: { $0.bookingId == bkId && RBBilling.billMonthKey($0) == currentMonthKey }),
               let url = whatsAppBillURL(tenant: tenant, room: room, bill: bill) {
                Link(destination: url) {
                    HStack {
                        Image(systemName: "message.fill")
                        Text("Send bill to \(tenant.fullName) on WhatsApp")
                            .font(.caption.weight(.bold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(RentBookTheme.paidGreenBg)
                    .foregroundStyle(RentBookTheme.paidGreenText)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
        .padding(14)
        .background(RentBookTheme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(RentBookTheme.borderWarm, lineWidth: 1)
        )
    }

    private func saveReading(room: RBRoom, prev: Double, curr: Double, draftKey: String, primaryBooking: RBBooking?) {
        let todayIso = RBFormat.isoDate()
        let isoDate = RBFormat.isoDate(readingDate)
        if isoDate > todayIso {
            validationAlert = "Future meter reading dates are not allowed."
            return
        }
        if !curr.isFinite || curr < prev {
            validationAlert = "Current reading (\(RBFormat.numberCompact(curr))) cannot be lower than previous reading (\(RBFormat.numberCompact(prev)))."
            return
        }

        let now = RBFormat.nowMs()
        let actor = sync.activeActorLabel(context: context)
        let units = max(0, RBBilling.round2(curr - prev))

        if let ex = readings.first(where: { $0.roomId == room.id && $0.monthKey == currentMonthKey }) {
            ex.readingDate = isoDate
            ex.prevReading = prev
            ex.currReading = curr
            ex.unitsUsed = units
            ex.savedBy = actor
            ex.updatedAt = now
        } else {
            context.insert(RBMeterReading(
                buildingId: room.buildingId,
                roomId: room.id,
                monthKey: currentMonthKey,
                readingDate: isoDate,
                prevReading: prev,
                currReading: curr,
                unitsUsed: units,
                savedBy: actor,
                createdAt: now,
                updatedAt: now
            ))
        }

        let hasNewerReading = readings.contains {
            $0.roomId == room.id &&
            $0.monthKey != currentMonthKey &&
            ((!$0.readingDate.isEmpty ? $0.readingDate : $0.monthKey) > isoDate)
        }
        if !hasNewerReading {
            room.lastMeterReading = curr
        }
        room.updatedAt = now
        currDrafts.removeValue(forKey: draftKey)

        savedStatusBanner = nil
        if savedWhatsAppKey == draftKey {
            savedWhatsAppKey = nil
        }
        if let bk = primaryBooking {
            let cal = Calendar.current
            let mZero = cal.component(.month, from: readingDate) - 1
            let yr = cal.component(.year, from: readingDate)
            let existingBill = allBills.first { $0.bookingId == bk.id && $0.month == mZero && $0.year == yr }
            let isFixed = bk.electricityMode == "fixed"
            let rentForMonth = RBBilling.bookingRent(monthlyRent: room.rent, booking: bk, billMonthKey: currentMonthKey)
            let fixedElec: Double? = isFixed
                ? RBBilling.bookingElectricity(monthlyAmount: bk.fixedElectricityAmount, booking: bk, billMonthKey: currentMonthKey)
                : nil

            if !RBBilling.billWithinBookingPeriod(monthKey: currentMonthKey, startDate: bk.startDate, todayIso: todayIso) {
                savedStatusBanner = "Reading saved for Room \(room.roomNumber). No bill was made because this tenant was not staying in the room yet."
            } else if existingBill == nil && !RBBilling.monthEnded(monthKey: currentMonthKey, todayIso: todayIso) {
                savedStatusBanner = "Reading saved for Room \(room.roomNumber). The \(RBFormat.monthTitle(monthKey: currentMonthKey)) bill can be made only when the month ends."
            } else if let existingBill {
                if isFixed {
                    existingBill.meterCharge = 0
                } else {
                    existingBill.prevMeter = prev
                    existingBill.currMeter = curr
                    let calc = RBBilling.calcBill(
                        rent: existingBill.rentAmount,
                        prevReading: prev,
                        currReading: curr,
                        unitRate: room.electricityRate,
                        maintenance: existingBill.maintenanceCharge,
                        fixedElectricity: nil,
                        discount: existingBill.discount,
                        meterCharge: existingBill.meterCharge
                    )
                    existingBill.unitsConsumed = calc.units
                    existingBill.ratePerUnit = room.electricityRate
                    existingBill.elecCharge = calc.electricity
                    existingBill.fixedElectricityAmount = nil
                }
                existingBill.totalPayable = RBBilling.round2(
                    existingBill.rentAmount + existingBill.elecCharge + existingBill.maintenanceCharge + existingBill.meterCharge - existingBill.discount
                )
                let due = RBBilling.outstanding(total: existingBill.totalPayable, paid: existingBill.amountPaid)
                existingBill.balanceDue = due
                existingBill.status = RBBilling.paymentStatus(total: existingBill.totalPayable, paid: existingBill.amountPaid)
                existingBill.updatedBy = actor
                existingBill.updatedAt = now
                savedWhatsAppKey = draftKey
                savedStatusBanner = "Room \(room.roomNumber): reading saved and bill updated."
            } else {
                let calc = RBBilling.calcBill(
                    rent: rentForMonth,
                    prevReading: isFixed ? 0 : prev,
                    currReading: isFixed ? 1 : curr,
                    unitRate: fixedElec ?? room.electricityRate,
                    maintenance: building.defaultMaintenance,
                    fixedElectricity: fixedElec,
                    discount: 0,
                    meterCharge: isFixed ? 0 : room.meterCharge
                )
                context.insert(RBMonthlyBill(
                    buildingId: room.buildingId,
                    roomId: room.id,
                    bookingId: bk.id,
                    tenantId: bk.tenantId,
                    month: mZero,
                    year: yr,
                    rentAmount: rentForMonth,
                    prevMeter: isFixed ? 0 : prev,
                    currMeter: isFixed ? 1 : curr,
                    unitsConsumed: calc.units,
                    ratePerUnit: fixedElec ?? room.electricityRate,
                    elecCharge: calc.electricity,
                    fixedElectricityAmount: fixedElec,
                    maintenanceCharge: building.defaultMaintenance,
                    meterCharge: isFixed ? 0 : room.meterCharge,
                    discount: 0,
                    totalPayable: calc.total,
                    amountPaid: 0,
                    balanceDue: calc.total,
                    status: RBBilling.paymentStatus(total: calc.total, paid: 0),
                    createdBy: actor,
                    updatedBy: actor,
                    createdAt: now,
                    updatedAt: now
                ))
                savedWhatsAppKey = draftKey
                savedStatusBanner = "Room \(room.roomNumber): reading saved and bill generated."
            }
        } else {
            savedStatusBanner = "Reading saved. This room has no active billing booking, so no bill was generated."
        }

        try? context.save()
        sync.scheduleSyncAfterLocalEdit(context: context)
    }

    private func whatsAppBillURL(tenant: RBTenant, room: RBRoom, bill: RBMonthlyBill) -> URL? {
        let prevDue = RBBilling.billBalance(bill: bill, allBills: allBills).previousDue
        var lines = [
            "Hello \(tenant.fullName),",
            "Rent bill for *\(building.name)* — *Room \(room.roomNumber)* (\(RBFormat.monthTitle(monthZeroBased: bill.month, year: bill.year))):",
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
        if bill.discount > 0 {
            lines.append("Discount: -\(RBFormat.inr(bill.discount))")
        }
        lines.append("*Month Total: \(RBFormat.inr(bill.totalPayable))*")
        if prevDue > 0 {
            lines.append("Previous unpaid dues: \(RBFormat.inr(prevDue))")
        }
        lines.append("*Total Balance Due: \(RBFormat.inr(RBBilling.round2(bill.balanceDue + prevDue)))*")
        return RBBilling.whatsappURL(phone: tenant.contactNumber, text: lines.joined(separator: "\n"))
    }
}

struct MeterReadingHistorySheet: View {
    @Environment(\.dismiss) private var dismiss

    let building: RBBuilding
    var scopedRoomID: String? = nil

    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var allRooms: [RBRoom]
    @Query(filter: #Predicate<RBMeterReading> { $0.deletedAt == nil }) private var allReadings: [RBMeterReading]

    @State private var selectedMonth = "ALL"

    private var buildingRooms: [RBRoom] {
        allRooms
            .filter { $0.buildingId == building.id && (scopedRoomID == nil || $0.id == scopedRoomID) }
            .sorted { $0.roomNumber.localizedStandardCompare($1.roomNumber) == .orderedAscending }
    }

    private var buildingReadings: [RBMeterReading] {
        allReadings.filter { $0.buildingId == building.id && (scopedRoomID == nil || $0.roomId == scopedRoomID) }
    }

    private var availableMonths: [String] {
        Array(Set(buildingReadings.map(\.monthKey))).sorted(by: >)
    }

    private var filteredReadings: [RBMeterReading] {
        buildingReadings.filter { selectedMonth == "ALL" || $0.monthKey == selectedMonth }
    }

    private var dateColumns: [String] {
        Array(Set(filteredReadings.map { mr in
            mr.readingDate.isEmpty ? "\(mr.monthKey)-01" : mr.readingDate
        })).sorted()
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                if !availableMonths.isEmpty {
                    Picker("Month", selection: $selectedMonth) {
                        Text("All months").tag("ALL")
                        ForEach(availableMonths, id: \.self) { mk in
                            Text(RBFormat.monthTitle(monthKey: mk)).tag(mk)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RentBookTheme.cardBg)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.horizontal)
                }

                if buildingRooms.isEmpty || dateColumns.isEmpty {
                    EmptyPromptCard(
                        systemImage: "tablecells",
                        title: "No saved readings yet",
                        message: "Saved monthly meter readings for \(building.name) will appear in a dated sheet here."
                    )
                    .padding()
                } else {
                    ScrollView([.vertical, .horizontal]) {
                        VStack(spacing: 0) {
                            HStack(spacing: 0) {
                                sheetHeader("Room no.", width: 96)
                                ForEach(dateColumns, id: \.self) { colDate in
                                    sheetHeader(RBFormat.sheetDate(colDate), width: 108)
                                }
                            }
                            .background(RentBookTheme.secondaryMint)

                            ForEach(buildingRooms) { room in
                                HStack(spacing: 0) {
                                    sheetCell("Room \(room.roomNumber)", width: 96, bold: true)
                                    ForEach(dateColumns, id: \.self) { colDate in
                                        let match = filteredReadings.first { mr in
                                            let mrCol = mr.readingDate.isEmpty ? "\(mr.monthKey)-01" : mr.readingDate
                                            return mr.roomId == room.id && mrCol == colDate
                                        }
                                        sheetCell(match.map { RBFormat.numberCompact($0.currReading) } ?? "—", width: 108)
                                    }
                                }
                                .background(RentBookTheme.cardBg)
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                        )
                        .padding()
                    }
                }
                Spacer(minLength: 0)
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("All month readings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func sheetHeader(_ title: String, width: CGFloat) -> some View {
        Text(title)
            .font(.caption.weight(.bold))
            .foregroundStyle(RentBookTheme.secondaryInk)
            .frame(width: width, alignment: .leading)
            .padding(10)
            .overlay(Rectangle().stroke(RentBookTheme.borderWarm, lineWidth: 0.5))
    }

    private func sheetCell(_ text: String, width: CGFloat, bold: Bool = false) -> some View {
        Text(text)
            .font(.caption.weight(bold ? .bold : .medium))
            .foregroundStyle(RentBookTheme.ink)
            .frame(width: width, alignment: .leading)
            .padding(10)
            .overlay(Rectangle().stroke(RentBookTheme.borderWarm, lineWidth: 0.5))
    }
}
