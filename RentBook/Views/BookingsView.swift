import SwiftData
import SwiftUI

struct BookingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]

    @Binding var selectedBuildingID: String
    let onShowAccountSheet: () -> Void

    @State private var subTab = "Current" // Current | Past
    @State private var searchText = ""
    @State private var showNewBooking = false
    @State private var editingBooking: RBBooking?
    @State private var vacatingRoom: RBRoom?

    private var activeSelectedBuilding: RBBuilding? {
        buildings.first { $0.id == selectedBuildingID }
    }

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var primaryBookingsInBuilding: [RBBooking] {
        guard let bldg = activeSelectedBuilding else { return [] }
        let scoped = RBBilling.roomBookings(bookings).filter { $0.buildingId == bldg.id }
        if isSearching {
            let tMap = Dictionary(uniqueKeysWithValues: tenants.map { ($0.id, $0) })
            let rMap = Dictionary(uniqueKeysWithValues: rooms.map { ($0.id, $0) })
            return RBBilling.searchBookingsAcrossStatuses(scoped, search: searchText, tenantsById: tMap, roomsById: rMap)
        }
        return scoped
            .filter { bk in (subTab == "Current" ? bk.status == "Active" : bk.status != "Active") }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    BuildingSelectionBar(buildings: buildings, selectedBuildingID: $selectedBuildingID)

                    if activeSelectedBuilding == nil {
                        EmptyPromptCard(
                            systemImage: "building.2",
                            title: "Select a building",
                            message: "Choose a building above to view current or past room bookings."
                        )
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(RentBookTheme.mutedInk)
                                TextField("Search tenant name or room number", text: $searchText)
                                    .textInputAutocapitalization(.never)
                                if !searchText.isEmpty {
                                    Button {
                                        searchText = ""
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

                            if isSearching {
                                Text("Showing current and past tenants for this search.")
                                    .font(.caption)
                                    .foregroundStyle(RentBookTheme.mutedInk)
                            }
                        }

                        HStack(spacing: 10) {
                            Picker("Stay Status", selection: $subTab) {
                                Text("Current").tag("Current")
                                Text("Past tenants").tag("Past")
                            }
                            .pickerStyle(.segmented)

                            Button {
                                showNewBooking = true
                            } label: {
                                Label("Book", systemImage: "plus")
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(RentBookTheme.primaryEmerald)
                                    .foregroundStyle(.white)
                                    .clipShape(Capsule())
                            }
                        }

                        if primaryBookingsInBuilding.isEmpty {
                            EmptyPromptCard(
                                systemImage: "key",
                                title: isSearching
                                    ? "No current or past tenant matches \"\(searchText.trimmingCharacters(in: .whitespacesAndNewlines))\"."
                                    : (subTab == "Current" ? "No active bookings in \(activeSelectedBuilding?.name ?? "")" : "No past bookings yet"),
                                message: isSearching
                                    ? "Try a different tenant name or room number."
                                    : (subTab == "Current"
                                        ? "Tap Book to assign a tenant to an available room with prorated first-month rent."
                                        : "Ended stays and move-out dates are preserved here.")
                            )
                        } else {
                            ForEach(primaryBookingsInBuilding) { bk in
                                bookingCard(bk)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Bookings")
            .toolbar {
                RentBookHeaderToolbar(onTapSync: onShowAccountSheet)
            }
            .sheet(isPresented: $showNewBooking) {
                BookingEditorSheet(booking: nil, preBuildingID: selectedBuildingID)
            }
            .sheet(item: $editingBooking) { bk in
                BookingEditorSheet(booking: bk)
            }
            .sheet(item: $vacatingRoom) { rm in
                VacantRoomSheet(room: rm)
            }
        }
    }

    private func bookingCard(_ bk: RBBooking) -> some View {
        let tenant = tenants.first { $0.id == bk.tenantId }
        let room = rooms.first { $0.id == bk.roomId }
        let isCur = bk.status == "Active"
        let activeOccupants = isCur ? RBBilling.roomTenants(bookings, roomId: bk.roomId) : []
        let roommatesCount = max(0, activeOccupants.count - 1)

        return VStack(alignment: .leading, spacing: 8) {
            if isSearching {
                StatusPill(
                    text: isCur ? "Current tenant" : "Past tenant",
                    style: isCur ? .emerald : .neutral
                )
            }
            HStack(spacing: 10) {
                TenantAvatarView(name: tenant?.fullName ?? "T", photoData: tenant?.photoData, size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        isCur
                            ? "Room \(room?.roomNumber ?? "—") booked on \(RBFormat.dateDisplay(bk.startDate)) by \(tenant?.fullName ?? "Tenant")"
                            : "Room \(room?.roomNumber ?? "—") booked on \(RBFormat.dateDisplay(bk.startDate)) by \(tenant?.fullName ?? "Tenant") and vacant on \(bk.moveOutDate.isEmpty ? "—" : RBFormat.dateDisplay(bk.moveOutDate))"
                    )
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(RentBookTheme.ink)
                    HStack(spacing: 6) {
                        Text("Paid deposit \(RBFormat.inr(bk.advanceDeposit))")
                        if roommatesCount > 0 {
                            Text("· +\(roommatesCount) roommate\(roommatesCount > 1 ? "s" : "")")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(RentBookTheme.mutedInk)
                }
                Spacer()
                StatusPill(text: isCur ? "Active" : "Ended", style: isCur ? .green : .neutral)
            }

            HStack(spacing: 8) {
                StatusPill(
                    text: bk.electricityMode == "fixed"
                        ? "Fixed light \(RBFormat.inr(bk.fixedElectricityAmount))"
                        : "Meter reading",
                    style: .emerald
                )
                if bk.prorateFirstMonth {
                    StatusPill(text: "Prorated 1st month", style: .neutral)
                }
            }

            if !isCur {
                Text("\(RBFormat.dateDisplay(bk.startDate)) → \(RBFormat.dateDisplay(bk.moveOutDate))")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(RentBookTheme.mutedInk)
            }

            if !bk.refName.isEmpty {
                Text("Ref: \(bk.refName)\(bk.refContact.isEmpty ? "" : " (\(bk.refContact))")")
                    .font(.caption)
                    .foregroundStyle(RentBookTheme.mutedInk)
            }

            if !bk.vacateNotes.isEmpty {
                Text("Settlement: \(bk.vacateNotes)")
                    .font(.caption)
                    .foregroundStyle(RentBookTheme.mutedInk)
            }

            if isCur {
                HStack(spacing: 10) {
                    Button("Edit") {
                        editingBooking = bk
                    }
                    .buttonStyle(.bordered)
                    .tint(RentBookTheme.primaryEmerald)
                    .font(.caption.weight(.semibold))

                    if let rm = room {
                        Button("Vacant room", role: .destructive) {
                            vacatingRoom = rm
                        }
                        .buttonStyle(.bordered)
                        .font(.caption.weight(.semibold))
                    }
                }
                .padding(.top, 2)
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
}

struct BookingEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let booking: RBBooking?
    var preBuildingID: String?
    var preRoomID: String?
    var addAsRoommate: Bool = false

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var allRooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var allTenants: [RBTenant]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var allBookings: [RBBooking]

    @State private var buildingId = ""
    @State private var roomId = ""
    @State private var primaryTenantId = ""
    @State private var extraRoommateIDs: [String] = []
    @State private var startDate = Date()
    @State private var advanceDeposit = "0"
    @State private var electricityMode = "meter" // meter | fixed
    @State private var fixedElectricity = "0"
    @State private var prorateFirstMonth = true
    @State private var refName = ""
    @State private var refContact = ""
    @State private var notes = ""
    @State private var showInlineAddTenant = false

    private var eligibleRooms: [RBRoom] {
        allRooms
            .filter { rm in
                guard rm.buildingId == buildingId else { return false }
                if addAsRoommate {
                    return true
                }
                return RBBilling.isRoomEmpty(roomId: rm.id, bookings: allBookings)
            }
            .sorted { $0.roomNumber.localizedStandardCompare($1.roomNumber) == .orderedAscending }
    }

    private var selectedRoom: RBRoom? {
        allRooms.first { $0.id == roomId }
    }

    private var nonStayingTenants: [RBTenant] {
        let activeTenantIds = Set(allBookings.filter { $0.status == "Active" }.map(\.tenantId))
        return allTenants
            .filter { !activeTenantIds.contains($0.id) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationStack {
            Form {
                if let bk = booking {
                    Section("Booking") {
                        let bName = buildings.first(where: { $0.id == bk.buildingId })?.name ?? ""
                        let rNum = allRooms.first(where: { $0.id == bk.roomId })?.roomNumber ?? ""
                        let tName = allTenants.first(where: { $0.id == bk.tenantId })?.fullName ?? ""
                        Text("\(bName) · Room \(rNum)")
                            .font(.headline)
                        Text("Primary tenant: \(tName)")
                            .foregroundStyle(RentBookTheme.mutedInk)
                    }
                } else {
                    Section("Room & Building") {
                        Picker("Building", selection: $buildingId) {
                            ForEach(buildings) { b in
                                Text(b.name).tag(b.id)
                            }
                        }
                        .onChange(of: buildingId) { _, _ in
                            roomId = eligibleRooms.first?.id ?? ""
                            syncDefaultsFromRoom()
                        }

                        if eligibleRooms.isEmpty {
                            Text("No available rooms in this building.")
                            .foregroundStyle(RentBookTheme.mutedInk)
                        } else {
                            Picker("Room", selection: $roomId) {
                                ForEach(eligibleRooms) { r in
                                    let occ = RBBilling.roomTenants(allBookings, roomId: r.id).count
                                    Text("Room \(r.roomNumber) — \(RBFormat.inr(r.rent))\(occ > 0 ? " (\(occ) staying)" : "")")
                                        .tag(r.id)
                                }
                            }
                            .onChange(of: roomId) { _, _ in
                                syncDefaultsFromRoom()
                            }
                        }
                    }

                    Section(addAsRoommate ? "Additional Tenant" : "Tenants") {
                        if nonStayingTenants.isEmpty {
                            Text("All registered tenants are currently staying in a room.")
                                .font(.caption)
                                .foregroundStyle(RentBookTheme.mutedInk)
                        } else {
                            Picker(addAsRoommate ? "Tenant *" : "Primary tenant *", selection: $primaryTenantId) {
                                Text("Select tenant").tag("")
                                ForEach(nonStayingTenants) { t in
                                    Text("\(t.fullName) (\(t.contactNumber))").tag(t.id)
                                }
                            }

                            if !addAsRoommate {
                                ForEach(extraRoommateIDs.indices, id: \.self) { idx in
                                    HStack {
                                        Picker("Roommate \(idx + 1)", selection: $extraRoommateIDs[idx]) {
                                            Text("Select roommate").tag("")
                                            ForEach(nonStayingTenants.filter { $0.id != primaryTenantId }) { t in
                                                Text(t.fullName).tag(t.id)
                                            }
                                        }
                                        Button(role: .destructive) {
                                            extraRoommateIDs.remove(at: idx)
                                        } label: {
                                            Image(systemName: "minus.circle")
                                        }
                                    }
                                }

                                if 1 + extraRoommateIDs.count < nonStayingTenants.count {
                                    Button {
                                        extraRoommateIDs.append("")
                                    } label: {
                                        Label("Add another tenant", systemImage: "person.badge.plus")
                                            .foregroundStyle(RentBookTheme.primaryEmerald)
                                    }
                                }
                            }
                        }

                        Button {
                            showInlineAddTenant = true
                        } label: {
                            Label("Add new tenant", systemImage: "plus.circle")
                                .foregroundStyle(RentBookTheme.primaryEmerald)
                        }
                    }
                }

                Section("Stay & Proration") {
                    DatePicker("Start date *", selection: $startDate, displayedComponents: .date)

                    if !addAsRoommate {
                        TextField("Paid deposit ₹", text: $advanceDeposit)
                            .keyboardType(.decimalPad)
                        Toggle("Prorate first month rent (/30)", isOn: $prorateFirstMonth)

                        if prorateFirstMonth, let rm = selectedRoom ?? allRooms.first(where: { $0.id == booking?.roomId }) {
                            let proration = RBBilling.firstMonthRent(
                                monthlyRent: rm.rent,
                                joiningDate: RBFormat.isoDate(startDate)
                            )
                            HStack {
                                Text(proration.map { "First-month rent (\($0.days) days)" } ?? "First-month rent (full month)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(RentBookTheme.secondaryInk)
                                Spacer()
                                Text(RBFormat.inr(proration?.rent ?? rm.rent))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(RentBookTheme.primaryEmerald)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                if !addAsRoommate {
                    Section("Electricity Billing") {
                        Picker("Mode", selection: $electricityMode) {
                            Text("Meter reading").tag("meter")
                            Text("Fixed light bill").tag("fixed")
                        }
                        .pickerStyle(.segmented)

                        if electricityMode == "fixed" {
                            TextField("Fixed monthly electricity ₹", text: $fixedElectricity)
                                .keyboardType(.decimalPad)

                            let fixedVal = Double(fixedElectricity) ?? 0
                            if fixedVal > 0 {
                                let proration = RBBilling.firstMonthRent(
                                    monthlyRent: fixedVal,
                                    joiningDate: RBFormat.isoDate(startDate)
                                )
                                let isShort = prorateFirstMonth && (proration?.days ?? 30) < 28
                                let firstFixed = isShort ? (proration?.rent ?? fixedVal) : fixedVal
                                HStack {
                                    Text(isShort ? "First-month fixed electricity (\(proration?.days ?? 0) days)" : "Monthly fixed electricity")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(RentBookTheme.secondaryInk)
                                    Spacer()
                                    Text(RBFormat.inr(firstFixed))
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(RentBookTheme.primaryEmerald)
                                }
                            }
                        }
                    }

                    Section("Reference & Notes") {
                        TextField("Reference person name", text: $refName)
                        TextField("Reference contact", text: $refContact)
                            .keyboardType(.phonePad)
                        TextField("Notes (optional)", text: $notes)
                    }
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle(booking != nil ? "Edit booking" : (addAsRoommate ? "Add roommate" : "Book room"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(booking == nil ? "Confirm" : "Save") { save() }
                        .disabled(booking == nil && (roomId.isEmpty || primaryTenantId.isEmpty || buildingId.isEmpty))
                }
            }
            .sheet(isPresented: $showInlineAddTenant) {
                TenantEditorSheet(tenant: nil) { newID in
                    if primaryTenantId.isEmpty {
                        primaryTenantId = newID
                    } else if let blankIdx = extraRoommateIDs.firstIndex(where: { $0.isEmpty }) {
                        extraRoommateIDs[blankIdx] = newID
                    }
                }
            }
            .onAppear {
                if let bk = booking {
                    let df = DateFormatter()
                    df.dateFormat = "yyyy-MM-dd"
                    buildingId = bk.buildingId
                    roomId = bk.roomId
                    startDate = df.date(from: bk.startDate) ?? Date()
                    advanceDeposit = RBFormat.inrCompact(bk.advanceDeposit)
                    electricityMode = bk.electricityMode == "fixed" ? "fixed" : "meter"
                    fixedElectricity = RBFormat.inrCompact(bk.fixedElectricityAmount)
                    prorateFirstMonth = bk.prorateFirstMonth
                    refName = bk.refName
                    refContact = bk.refContact
                    notes = bk.notes
                } else {
                    let preRm = preRoomID.flatMap { rid in allRooms.first { $0.id == rid } }
                    buildingId = preRm?.buildingId ?? preBuildingID ?? buildings.first?.id ?? ""
                    roomId = preRm?.id ?? eligibleRooms.first?.id ?? ""
                    primaryTenantId = nonStayingTenants.first?.id ?? ""
                    syncDefaultsFromRoom()
                }
            }
        }
    }

    private func syncDefaultsFromRoom() {
        guard booking == nil, let rm = selectedRoom else { return }
        advanceDeposit = RBFormat.inrCompact(rm.advanceDeposit)
    }

    private func save() {
        let now = RBFormat.nowMs()
        let startISO = RBFormat.isoDate(startDate)
        let actor = sync.activeActorLabel(context: context)

        if let bk = booking {
            bk.startDate = startISO
            bk.advanceDeposit = max(0, Double(advanceDeposit) ?? 0)
            bk.electricityMode = electricityMode
            bk.fixedElectricityAmount = electricityMode == "fixed" ? max(0, Double(fixedElectricity) ?? 0) : 0
            bk.prorateFirstMonth = prorateFirstMonth
            bk.refName = refName.trimmingCharacters(in: .whitespacesAndNewlines)
            bk.refContact = refContact.trimmingCharacters(in: .whitespacesAndNewlines)
            bk.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            bk.updatedAt = now
        } else {
            let role = addAsRoommate ? "roommate" : "primary"
            let advVal = addAsRoommate ? 0 : max(0, Double(advanceDeposit) ?? 0)
            let fixedVal = electricityMode == "fixed" ? max(0, Double(fixedElectricity) ?? 0) : 0

            context.insert(RBBooking(
                buildingId: buildingId,
                roomId: roomId,
                tenantId: primaryTenantId,
                startDate: startISO,
                advanceDeposit: advVal,
                tenantRole: role,
                electricityMode: addAsRoommate ? "meter" : electricityMode,
                fixedElectricityAmount: addAsRoommate ? 0 : fixedVal,
                prorateFirstMonth: addAsRoommate ? false : prorateFirstMonth,
                refName: refName.trimmingCharacters(in: .whitespacesAndNewlines),
                refContact: refContact.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                status: "Active",
                createdBy: actor,
                createdAt: now,
                updatedAt: now
            ))

            if let pTen = allTenants.first(where: { $0.id == primaryTenantId }) {
                pTen.buildingId = buildingId
                pTen.updatedAt = now
            }

            if !addAsRoommate {
                let uniqueRoommates = Array(Set(extraRoommateIDs.filter { !$0.isEmpty && $0 != primaryTenantId }))
                for rmTenantID in uniqueRoommates {
                    context.insert(RBBooking(
                        buildingId: buildingId,
                        roomId: roomId,
                        tenantId: rmTenantID,
                        startDate: startISO,
                        advanceDeposit: 0,
                        tenantRole: "roommate",
                        electricityMode: electricityMode,
                        fixedElectricityAmount: fixedVal,
                        prorateFirstMonth: false,
                        status: "Active",
                        createdBy: actor,
                        createdAt: now,
                        updatedAt: now
                    ))
                    if let rTen = allTenants.first(where: { $0.id == rmTenantID }) {
                        rTen.buildingId = buildingId
                        rTen.updatedAt = now
                    }
                }
            }

            try? context.save()
            RentBookStoreHelper.recalculateRoomStatus(context: context, roomId: roomId)
            RentBookStoreHelper.generateDueBills(context: context, actor: actor)
        }

        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}
