import SwiftData
import SwiftUI

struct BookingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]

    let onShowAccountSheet: () -> Void

    @State private var subTab = "Current" // Current | Past
    @State private var buildingFilter = "ALL"
    @State private var showNewBooking = false
    @State private var editingBooking: RBBooking?
    @State private var vacatingBooking: RBBooking?

    private var filteredBookings: [RBBooking] {
        bookings
            .filter { bk in
                let matchesStatus = subTab == "Current" ? bk.status == "Active" : bk.status == "Vacated"
                let matchesBldg = buildingFilter == "ALL" || bk.buildingId == buildingFilter
                return matchesStatus && matchesBldg
            }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Picker("Type", selection: $subTab) {
                            Text("Current").tag("Current")
                            Text("Past tenants").tag("Past")
                        }
                        .pickerStyle(.segmented)

                        if !buildings.isEmpty {
                            Picker("Building", selection: $buildingFilter) {
                                Text("All buildings").tag("ALL")
                                ForEach(buildings) { b in
                                    Text(b.name).tag(b.id)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }

                    if filteredBookings.isEmpty {
                        VStack(spacing: 12) {
                            Text(subTab == "Current" ? "No active bookings yet" : "No past tenants yet")
                                .font(.headline)
                            Text(subTab == "Current" ? "Assign a registered customer to any available room." : "Ended stays and move-out settlement notes are kept here.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            if subTab == "Current" {
                                Button("+ Book a Room") { showNewBooking = true }
                                    .buttonStyle(.borderedProminent)
                                    .tint(RentBookTheme.primaryBlue)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(RentBookTheme.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    } else {
                        ForEach(filteredBookings) { bk in
                            bookingCard(bk)
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Bookings")
            .toolbar {
                RentBookHeaderToolbar(onTapAccount: onShowAccountSheet)
                ToolbarItem(placement: .primaryAction) {
                    Button { showNewBooking = true } label: { Label("Book", systemImage: "plus") }
                }
            }
            .sheet(isPresented: $showNewBooking) {
                BookingEditorSheet(booking: nil, preBuildingID: buildingFilter == "ALL" ? nil : buildingFilter)
            }
            .sheet(item: $editingBooking) { bk in
                BookingEditorSheet(booking: bk)
            }
            .sheet(item: $vacatingBooking) { bk in
                VacateBookingSheet(booking: bk)
            }
        }
    }

    private func bookingCard(_ bk: RBBooking) -> some View {
        let tenant = tenants.first { $0.id == bk.tenantId }
        let room = rooms.first { $0.id == bk.roomId }
        let bldg = buildings.first { $0.id == bk.buildingId }
        let isCur = bk.status == "Active"

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                TenantAvatarView(name: tenant?.fullName ?? "T", photoData: tenant?.photoData, size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tenant?.fullName ?? "Tenant").font(.headline)
                    Text("\(bldg?.name ?? "") · Room \(room?.roomNumber ?? "—")").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                StatusPill(text: isCur ? "Active" : "Vacated", style: isCur ? .blue : .green)
            }

            Text(isCur
                 ? "From \(RBFormat.dateDisplay(bk.startDate)) · Advance \(RBFormat.inr(bk.advanceDeposit))"
                 : "\(RBFormat.dateDisplay(bk.startDate)) → \(RBFormat.dateDisplay(bk.moveOutDate)) · Advance \(RBFormat.inr(bk.advanceDeposit))")
                .font(.caption.weight(.medium))

            if !bk.refName.isEmpty {
                Text("Ref: \(bk.refName)\(bk.refContact.isEmpty ? "" : " (\(bk.refContact))")")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if !bk.vacateNotes.isEmpty {
                Text("Settlement: \(bk.vacateNotes)").font(.caption).foregroundStyle(.secondary)
            }

            if isCur {
                HStack(spacing: 10) {
                    Button("Edit") { editingBooking = bk }.buttonStyle(.bordered).font(.caption.weight(.semibold))
                    Button("End stay") { vacatingBooking = bk }.buttonStyle(.bordered).font(.caption.weight(.semibold))
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .background(RentBookTheme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct BookingEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let booking: RBBooking?
    var preBuildingID: String?
    var preRoomID: String?
    var preTenantID: String?

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var allRooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }, sort: \RBTenant.fullName) private var tenants: [RBTenant]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var allBookings: [RBBooking]

    @State private var buildingId = ""
    @State private var roomId = ""
    @State private var tenantId = ""
    @State private var startDate = Date()
    @State private var advanceDeposit = "0"
    @State private var refName = ""
    @State private var refContact = ""
    @State private var notes = ""

    private var availableRoomsInBuilding: [RBRoom] {
        allRooms.filter { r in
            guard r.buildingId == buildingId else { return false }
            let activeCount = allBookings.filter { $0.roomId == r.id && $0.status == "Active" }.count
            return r.status == "Available" || activeCount < max(1, r.capacity)
        }.sorted { $0.roomNumber.localizedStandardCompare($1.roomNumber) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            Form {
                if let bk = booking {
                    Section("Assigned Room & Customer") {
                        let bName = buildings.first { $0.id == bk.buildingId }?.name ?? ""
                        let rNum = allRooms.first { $0.id == bk.roomId }?.roomNumber ?? ""
                        let tName = tenants.first { $0.id == bk.tenantId }?.fullName ?? ""
                        Text("\(bName) · Room \(rNum)").font(.headline)
                        Text("Tenant: \(tName)").foregroundStyle(.secondary)
                    }
                } else {
                    Section("Room & Customer Selection") {
                        if buildings.isEmpty || tenants.isEmpty {
                            Text("Please add at least one Building, Room, and Tenant first.")
                                .foregroundStyle(.secondary)
                        } else {
                            Picker("Building *", selection: $buildingId) {
                                ForEach(buildings) { b in
                                    Text(b.name).tag(b.id)
                                }
                            }
                            .onChange(of: buildingId) { _, _ in
                                if !availableRoomsInBuilding.contains(where: { $0.id == roomId }) {
                                    roomId = availableRoomsInBuilding.first?.id ?? ""
                                }
                            }

                            Picker("Available Room *", selection: $roomId) {
                                if availableRoomsInBuilding.isEmpty {
                                    Text("No available rooms").tag("")
                                } else {
                                    ForEach(availableRoomsInBuilding) { r in
                                        Text("Room \(r.roomNumber) (\(r.type) · \(RBFormat.inr(r.rent))/mo)").tag(r.id)
                                    }
                                }
                            }

                            Picker("Customer / Tenant *", selection: $tenantId) {
                                ForEach(tenants) { t in
                                    Text("\(t.fullName)\(t.contactNumber.isEmpty ? "" : " · \(t.contactNumber)")").tag(t.id)
                                }
                            }
                        }
                    }
                }

                Section("Stay & Reference") {
                    DatePicker("Starting Date *", selection: $startDate, displayedComponents: .date)
                    TextField("Advance Deposit ₹", text: $advanceDeposit).keyboardType(.decimalPad)
                    TextField("Reference Person Name", text: $refName)
                    TextField("Reference Contact", text: $refContact).keyboardType(.phonePad)
                    TextField("Notes (optional)", text: $notes)
                }
            }
            .navigationTitle(booking == nil ? "Book a Room" : "Edit Booking")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm") { save() }
                        .disabled(booking == nil && (roomId.isEmpty || tenantId.isEmpty || buildingId.isEmpty))
                }
            }
            .onAppear {
                if let bk = booking {
                    let df = DateFormatter()
                    df.dateFormat = "yyyy-MM-dd"
                    startDate = df.date(from: bk.startDate) ?? Date()
                    advanceDeposit = "\(Int(bk.advanceDeposit))"
                    refName = bk.refName
                    refContact = bk.refContact
                    notes = bk.notes
                } else {
                    let preRm = preRoomID.flatMap { rid in allRooms.first { $0.id == rid } }
                    buildingId = preRm?.buildingId ?? preBuildingID ?? buildings.first?.id ?? ""
                    roomId = preRm?.id ?? availableRoomsInBuilding.first?.id ?? ""
                    tenantId = preTenantID ?? tenants.first?.id ?? ""
                }
            }
        }
    }

    private func save() {
        let now = RBFormat.nowMs()
        let startISO = RBFormat.isoDate(startDate)

        if let bk = booking {
            bk.startDate = startISO
            bk.advanceDeposit = Double(advanceDeposit) ?? 0
            bk.refName = refName.trimmingCharacters(in: .whitespacesAndNewlines)
            bk.refContact = refContact.trimmingCharacters(in: .whitespacesAndNewlines)
            bk.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            bk.updatedAt = now
        } else {
            context.insert(RBBooking(
                buildingId: buildingId,
                roomId: roomId,
                tenantId: tenantId,
                startDate: startISO,
                advanceDeposit: Double(advanceDeposit) ?? 0,
                refName: refName.trimmingCharacters(in: .whitespacesAndNewlines),
                refContact: refContact.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                status: "Active",
                createdBy: sync.activeActorLabel(context: context),
                createdAt: now,
                updatedAt: now
            ))
            if let tenant = tenants.first(where: { $0.id == tenantId }) {
                tenant.buildingId = buildingId
                tenant.updatedAt = now
            }
            try? context.save()
            RentBookStoreHelper.recalculateRoomStatus(context: context, roomId: roomId)
        }
        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}

struct VacateBookingSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let booking: RBBooking

    @State private var moveOutDate = Date()
    @State private var vacateNotes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("End Stay & Mark Room Available") {
                    DatePicker("Move-Out Date", selection: $moveOutDate, displayedComponents: .date)
                    TextField("Settlement / Deposit Notes", text: $vacateNotes)
                }
            }
            .navigationTitle("End Stay")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm Vacate") {
                        let now = RBFormat.nowMs()
                        booking.status = "Vacated"
                        booking.moveOutDate = RBFormat.isoDate(moveOutDate)
                        booking.vacateNotes = vacateNotes.trimmingCharacters(in: .whitespacesAndNewlines)
                        booking.vacatedBy = sync.activeActorLabel(context: context)
                        booking.updatedAt = now
                        try? context.save()
                        RentBookStoreHelper.recalculateRoomStatus(context: context, roomId: booking.roomId)
                        sync.scheduleSyncAfterLocalEdit(context: context)
                        dismiss()
                    }
                }
            }
        }
    }
}
