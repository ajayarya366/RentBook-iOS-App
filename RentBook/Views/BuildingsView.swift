import SwiftData
import SwiftUI

struct BuildingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var bills: [RBMonthlyBill]

    let onShowAccountSheet: () -> Void
    @State private var showAddBuilding = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if buildings.isEmpty {
                        VStack(spacing: 12) {
                            Text("No buildings added yet")
                                .font(.headline)
                            Text("Add a building first so you can keep each building's rooms, tenants, and billing records separate.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            Button("+ Add Building") { showAddBuilding = true }
                                .buttonStyle(.borderedProminent)
                                .tint(RentBookTheme.primaryBlue)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(RentBookTheme.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    } else {
                        ForEach(buildings) { bldg in
                            let bRooms = rooms.filter { $0.buildingId == bldg.id }
                            let occ = bRooms.filter { $0.status == "Occupied" }.count
                            let avail = bRooms.count - occ
                            let bDue = bills.filter { $0.buildingId == bldg.id }.reduce(0) { $0 + $1.balanceDue }

                            NavigationLink(destination: BuildingDetailView(building: bldg)) {
                                HStack(spacing: 13) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(RentBookTheme.softBlueTint)
                                            .frame(width: 44, height: 44)
                                        Image(systemName: "building.2.fill")
                                            .foregroundStyle(RentBookTheme.primaryBlue)
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(bldg.name)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        Text("\(bRooms.count) rooms · \(occ) occupied · \(avail) available")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        if bDue > 0 {
                                            Text("Due \(RBFormat.inr(bDue))")
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(RentBookTheme.unpaidRedText)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.tertiary)
                                }
                                .padding(15)
                                .background(RentBookTheme.cardBg)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Buildings")
            .toolbar {
                RentBookHeaderToolbar(onTapAccount: onShowAccountSheet)
                ToolbarItem(placement: .primaryAction) {
                    Button { showAddBuilding = true } label: {
                        Label("Add", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddBuilding) {
                BuildingEditorSheet(building: nil)
            }
        }
    }
}

struct BuildingDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let building: RBBuilding

    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var allRooms: [RBRoom]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var allBookings: [RBBooking]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var allTenants: [RBTenant]

    @State private var searchText = ""
    @State private var statusFilter = "ALL"
    @State private var editingBuilding = false
    @State private var roomToEdit: RBRoom?
    @State private var showAddRoom = false
    @State private var bookingForRoom: RBRoom?
    @State private var billingForRoom: RBRoom?
    @State private var alertMessage: String?
    @State private var confirmDeleteBuilding = false

    private var buildingRooms: [RBRoom] {
        allRooms
            .filter { $0.buildingId == building.id }
            .sorted { $0.roomNumber.localizedStandardCompare($1.roomNumber) == .orderedAscending }
    }

    var body: some View {
        let occCount = buildingRooms.filter { $0.status == "Occupied" }.count
        let availCount = buildingRooms.count - occCount
        let filtered = buildingRooms.filter { rm in
            if statusFilter != "ALL" && rm.status != statusFilter { return false }
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !q.isEmpty else { return true }
            let activeBks = allBookings.filter { $0.roomId == rm.id && $0.status == "Active" }
            let names = activeBks.compactMap { bk in allTenants.first { $0.id == bk.tenantId }?.fullName }.joined(separator: " ").lowercased()
            return rm.roomNumber.lowercased().contains(q) || rm.type.lowercased().contains(q) || names.contains(q)
        }

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(building.address.isEmpty ? "Building" : building.address) · Electricity ₹\(Int(building.defaultElecRate))/unit · Maint \(RBFormat.inr(building.defaultMaintenance))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(occCount) occupied · \(availCount) available")
                        .font(.subheadline.weight(.semibold))
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        statusChip("ALL", "All (\(buildingRooms.count))")
                        statusChip("Available", "Available (\(availCount))")
                        statusChip("Occupied", "Occupied (\(occCount))")
                    }
                }

                if filtered.isEmpty {
                    VStack(spacing: 12) {
                        Text("No matching rooms").font(.headline)
                        Text("Add rooms manually with room number, monthly rent, and room type.")
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        Button("+ Add Room") { showAddRoom = true }
                            .buttonStyle(.borderedProminent)
                            .tint(RentBookTheme.primaryBlue)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .background(RentBookTheme.cardBg)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else {
                    ForEach(filtered) { rm in
                        roomCard(rm)
                    }
                }
            }
            .padding()
        }
        .background(RentBookTheme.canvasBg)
        .navigationTitle(building.name)
        .searchable(text: $searchText, prompt: "Search room number, type or tenant")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button { showAddRoom = true } label: { Image(systemName: "plus") }
                Menu {
                    Button { editingBuilding = true } label: { Label("Edit Building", systemImage: "pencil") }
                    Button(role: .destructive) {
                        if occCount > 0 {
                            alertMessage = "End stay in \(occCount) occupied room(s) before deleting this building."
                        } else {
                            confirmDeleteBuilding = true
                        }
                    } label: {
                        Label("Delete Building", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $editingBuilding) {
            BuildingEditorSheet(building: building)
        }
        .sheet(isPresented: $showAddRoom) {
            RoomEditorSheet(room: nil, defaultBuildingID: building.id)
        }
        .sheet(item: $roomToEdit) { rm in
            RoomEditorSheet(room: rm, defaultBuildingID: building.id)
        }
        .sheet(item: $bookingForRoom) { rm in
            BookingEditorSheet(booking: nil, preBuildingID: building.id, preRoomID: rm.id)
        }
        .sheet(item: $billingForRoom) { rm in
            BillEditorSheet(editBill: nil, preRoomID: rm.id)
        }
        .alert("Notice", isPresented: Binding(get: { alertMessage != nil }, set: { if !$0 { alertMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
        .confirmationDialog("Delete \(building.name)?", isPresented: $confirmDeleteBuilding, titleVisibility: .visible) {
            Button("Delete Building & Rooms", role: .destructive) {
                let now = RBFormat.nowMs()
                for rm in buildingRooms {
                    rm.deletedAt = now
                    rm.updatedAt = now
                }
                for t in allTenants where t.buildingId == building.id {
                    t.buildingId = ""
                    t.updatedAt = now
                }
                building.deletedAt = now
                building.updatedAt = now
                sync.scheduleSyncAfterLocalEdit(context: context)
                dismiss()
            }
        } message: {
            Text("Removes this building and its \(buildingRooms.count) room(s). Past bills and receipts remain archived.")
        }
    }

    private func statusChip(_ id: String, _ title: String) -> some View {
        Button { statusFilter = id } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(statusFilter == id ? RentBookTheme.primaryBlue : RentBookTheme.cardBg)
                .foregroundStyle(statusFilter == id ? .white : .primary)
                .clipShape(Capsule())
        }
    }

    private func roomCard(_ rm: RBRoom) -> some View {
        let activeBks = allBookings.filter { $0.roomId == rm.id && $0.status == "Active" }
        let cap = max(1, rm.capacity)
        let hasFreeSpace = activeBks.count < cap
        let isOcc = rm.status == "Occupied"
        let tenantNames = activeBks.compactMap { bk in allTenants.first { $0.id == bk.tenantId }?.fullName }.joined(separator: ", ")

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Room").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    Text(rm.roomNumber).font(.title3.weight(.bold))
                }
                Spacer()
                StatusPill(text: rm.status, style: isOcc ? .red : .green)
            }

            Text("\(rm.type)\(cap > 1 ? " (\(activeBks.count)/\(cap))" : "") · \(RBFormat.inr(rm.rent))/mo")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if !tenantNames.isEmpty {
                Text("Tenant: \(tenantNames)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(RentBookTheme.darkBlue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RentBookTheme.softBlueTint)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Divider()

            HStack {
                Button { roomToEdit = rm } label: {
                    Label("Edit", systemImage: "pencil")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)

                Button(role: .destructive) {
                    if isOcc || !activeBks.isEmpty {
                        alertMessage = "Vacate active tenant(s) before deleting Room \(rm.roomNumber)."
                    } else {
                        let now = RBFormat.nowMs()
                        rm.deletedAt = now
                        rm.updatedAt = now
                        sync.scheduleSyncAfterLocalEdit(context: context)
                    }
                } label: {
                    Image(systemName: "trash")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)

                Spacer()

                if !isOcc || hasFreeSpace {
                    Button("Book") { bookingForRoom = rm }
                        .font(.caption.weight(.bold))
                        .buttonStyle(.borderedProminent)
                        .tint(RentBookTheme.primaryBlue)
                }
                if !activeBks.isEmpty {
                    Button("Bill") { billingForRoom = rm }
                        .font(.caption.weight(.bold))
                        .buttonStyle(.bordered)
                        .tint(RentBookTheme.primaryBlue)
                }
            }
        }
        .padding(14)
        .background(RentBookTheme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct BuildingEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let building: RBBuilding?

    @State private var name = ""
    @State private var address = ""
    @State private var elecRate = "8"
    @State private var maint = "0"

    var body: some View {
        NavigationStack {
            Form {
                Section("Building Details") {
                    TextField("Building Name *", text: $name)
                    TextField("Address (optional)", text: $address)
                }
                Section("Monthly Billing Defaults") {
                    TextField("Electricity ₹ / Unit", text: $elecRate).keyboardType(.decimalPad)
                    TextField("Default Maintenance ₹", text: $maint).keyboardType(.decimalPad)
                }
            }
            .navigationTitle(building == nil ? "Add Building" : "Edit Building")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let b = building {
                    name = b.name
                    address = b.address
                    elecRate = "\(Int(b.defaultElecRate))"
                    maint = "\(Int(b.defaultMaintenance))"
                }
            }
        }
    }

    private func save() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        let now = RBFormat.nowMs()
        if let b = building {
            b.name = cleanName
            b.address = address.trimmingCharacters(in: .whitespacesAndNewlines)
            b.defaultElecRate = Double(elecRate) ?? 8
            b.defaultMaintenance = Double(maint) ?? 0
            b.updatedAt = now
        } else {
            context.insert(RBBuilding(
                name: cleanName,
                address: address.trimmingCharacters(in: .whitespacesAndNewlines),
                defaultElecRate: Double(elecRate) ?? 8,
                defaultMaintenance: Double(maint) ?? 0,
                createdBy: sync.activeActorLabel(context: context),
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
    @State private var type = "Single"
    @State private var capacity = "1"
    @State private var status = "Available"
    @State private var meterReading = "0"

    var body: some View {
        NavigationStack {
            Form {
                Section("Room Location & Rent") {
                    Picker("Building *", selection: $buildingId) {
                        ForEach(buildings) { b in
                            Text(b.name).tag(b.id)
                        }
                    }
                    TextField("Room Number *", text: $roomNumber)
                    TextField("Monthly Rent ₹ *", text: $rent).keyboardType(.decimalPad)
                }
                Section("Type & Meter") {
                    Picker("Room Type", selection: $type) {
                        ForEach(RentBookConstants.roomTypes, id: \.self) { t in
                            Text(t).tag(t)
                        }
                    }
                    .onChange(of: type) { _, newType in
                        if room == nil {
                            capacity = "\(RentBookConstants.defaultCapacity(for: newType))"
                        }
                    }
                    TextField("Bed / Tenant Capacity", text: $capacity).keyboardType(.numberPad)
                    Picker("Status", selection: $status) {
                        Text("Available").tag("Available")
                        Text("Occupied").tag("Occupied")
                    }
                    if room == nil {
                        TextField("Initial Meter Reading", text: $meterReading).keyboardType(.decimalPad)
                    }
                }
            }
            .navigationTitle(room == nil ? "Add Room" : "Edit Room \(room?.roomNumber ?? "")")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(roomNumber.trimmingCharacters(in: .whitespaces).isEmpty || (Double(rent) ?? 0) <= 0 || buildingId.isEmpty)
                }
            }
            .onAppear {
                if let r = room {
                    buildingId = r.buildingId
                    roomNumber = r.roomNumber
                    rent = "\(Int(r.rent))"
                    type = r.type
                    capacity = "\(r.capacity)"
                    status = r.status
                } else {
                    buildingId = defaultBuildingID.isEmpty ? (buildings.first?.id ?? "") : defaultBuildingID
                }
            }
        }
    }

    private func save() {
        let now = RBFormat.nowMs()
        if let r = room {
            r.buildingId = buildingId
            r.roomNumber = roomNumber.trimmingCharacters(in: .whitespacesAndNewlines)
            r.rent = Double(rent) ?? 0
            r.type = type
            r.capacity = max(1, Int(capacity) ?? 1)
            r.status = status
            r.updatedAt = now
        } else {
            context.insert(RBRoom(
                buildingId: buildingId,
                roomNumber: roomNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                rent: Double(rent) ?? 0,
                type: type,
                capacity: max(1, Int(capacity) ?? 1),
                status: status,
                lastMeterReading: Double(meterReading) ?? 0,
                createdAt: now,
                updatedAt: now
            ))
        }
        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}
