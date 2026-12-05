import SwiftData
import SwiftUI

struct BuildingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]

    @Binding var selectedBuildingID: String
    let onNavigateToBill: (String) -> Void
    let onShowAccountSheet: () -> Void

    @State private var showAddBuilding = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Each building's records are kept separate")
                            .font(.caption)
                            .foregroundStyle(RentBookTheme.mutedInk)
                        Spacer()
                        Button {
                            showAddBuilding = true
                        } label: {
                            Label("Add", systemImage: "plus")
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(RentBookTheme.primaryEmerald)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                    }

                    if buildings.isEmpty {
                        EmptyPromptCard(
                            systemImage: "building.2",
                            title: "No buildings added yet",
                            message: "Add your first building to manage rooms, tenants, meter readings, and monthly bills."
                        )
                        Button {
                            showAddBuilding = true
                        } label: {
                            Label("Add building", systemImage: "plus")
                                .font(.subheadline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(RentBookTheme.primaryEmerald)
                    } else {
                        ForEach(buildings) { bldg in
                            let bRooms = rooms.filter { $0.buildingId == bldg.id }
                            let occ = bRooms.filter { !RBBilling.isRoomEmpty(roomId: $0.id, bookings: bookings) }.count
                            let avail = max(0, bRooms.count - occ)

                            NavigationLink {
                                BuildingDetailView(
                                    building: bldg,
                                    selectedBuildingID: $selectedBuildingID,
                                    onNavigateToBill: onNavigateToBill,
                                    onShowAccountSheet: onShowAccountSheet
                                )
                            } label: {
                                HStack(spacing: 13) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    colors: [RentBookTheme.secondaryMint, RentBookTheme.softBlue],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                            .frame(width: 46, height: 46)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(RentBookTheme.softBlueBorder, lineWidth: 1)
                                            )
                                        Image(systemName: "building.2.fill")
                                            .foregroundStyle(RentBookTheme.primaryEmerald)
                                    }

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(bldg.name)
                                            .font(.headline.weight(.bold))
                                            .foregroundStyle(RentBookTheme.ink)
                                        if !bldg.address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                            Text(bldg.address)
                                                .font(.caption)
                                                .foregroundStyle(RentBookTheme.mutedInk)
                                                .lineLimit(1)
                                        }
                                        Text("\(bRooms.count) rooms · \(occ) occupied · \(avail) available")
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(RentBookTheme.mutedInk)
                                        if !bRooms.isEmpty {
                                            GeometryReader { geo in
                                                let ratio = Double(occ) / Double(bRooms.count)
                                                ZStack(alignment: .leading) {
                                                    Capsule().fill(RentBookTheme.mutedBg)
                                                    Capsule()
                                                        .fill(
                                                            LinearGradient(
                                                                colors: [RentBookTheme.heroEnd, RentBookTheme.primaryEmerald],
                                                                startPoint: .leading,
                                                                endPoint: .trailing
                                                            )
                                                        )
                                                        .frame(width: geo.size.width * ratio)
                                                }
                                            }
                                            .frame(height: 4)
                                            .padding(.top, 2)
                                        }
                                    }

                                    Spacer()

                                    ZStack {
                                        Circle()
                                            .fill(RentBookTheme.softBlue)
                                            .frame(width: 28, height: 28)
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(RentBookTheme.primaryEmerald)
                                    }
                                }
                                .padding(15)
                                .background(RentBookTheme.cardBg)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(RentBookTheme.borderWarm, lineWidth: 1)
                                )
                                .shadow(color: RentBookTheme.primaryEmerald.opacity(0.08), radius: 10, y: 4)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Buildings")
            .toolbar {
                RentBookHeaderToolbar(onTapSync: onShowAccountSheet)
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
    @Binding var selectedBuildingID: String
    let onNavigateToBill: (String) -> Void
    let onShowAccountSheet: () -> Void

    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var allRooms: [RBRoom]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var bills: [RBMonthlyBill]

    @State private var showEditBuilding = false
    @State private var showAddRoom = false
    @State private var showMeterReadings = false
    @State private var selectedRoomForActions: RBRoom?
    @State private var confirmDeleteBuilding = false
    @State private var deleteBlockedAlert = false

    private var buildingRooms: [RBRoom] {
        allRooms
            .filter { $0.buildingId == building.id }
            .sorted { $0.roomNumber.localizedStandardCompare($1.roomNumber) == .orderedAscending }
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Building Summary Header
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(building.name)
                                .font(.title3.weight(.bold))
                                .foregroundStyle(RentBookTheme.ink)
                            if !building.address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text(building.address)
                                    .font(.caption)
                                    .foregroundStyle(RentBookTheme.mutedInk)
                            }
                        }
                        Spacer()
                        HStack(spacing: 8) {
                            Button("Edit") {
                                showEditBuilding = true
                            }
                            .font(.caption.weight(.semibold))
                            .buttonStyle(.bordered)
                            .tint(RentBookTheme.primaryEmerald)

                            Button(role: .destructive) {
                                let hasRecords = !buildingRooms.isEmpty ||
                                    bookings.contains { $0.buildingId == building.id } ||
                                    bills.contains { $0.buildingId == building.id }
                                if hasRecords {
                                    deleteBlockedAlert = true
                                } else {
                                    confirmDeleteBuilding = true
                                }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.bordered)
                        }
                    }

                    let occ = buildingRooms.filter { !RBBilling.isRoomEmpty(roomId: $0.id, bookings: bookings) }.count
                    let avail = max(0, buildingRooms.count - occ)
                    HStack(spacing: 8) {
                        StatusPill(text: "\(buildingRooms.count) rooms", style: .neutral)
                        StatusPill(text: "\(occ) occupied", style: .blue)
                        StatusPill(text: "\(avail) available", style: .neutral)
                    }
                }
                .padding(16)
                .background(
                    LinearGradient(
                        colors: [RentBookTheme.cardBg, RentBookTheme.softBlue],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(RentBookTheme.softBlueBorder, lineWidth: 1)
                )
                .shadow(color: RentBookTheme.primaryEmerald.opacity(0.08), radius: 10, y: 4)

                // Rooms Header (Meter readings on left of Add room) & Legend
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text("Rooms")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(RentBookTheme.ink)
                        Spacer(minLength: 4)
                        Button {
                            showMeterReadings = true
                        } label: {
                            Label("Meter readings", systemImage: "gauge.with.dots.needle.33percent")
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(RentBookTheme.softBlue)
                                .foregroundStyle(RentBookTheme.primaryEmerald)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule()
                                        .stroke(RentBookTheme.softBlueBorder, lineWidth: 1)
                                )
                        }
                        Button {
                            showAddRoom = true
                        } label: {
                            Label("Add room", systemImage: "plus")
                                .font(.caption.weight(.bold))
                                .lineLimit(1)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    LinearGradient(
                                        colors: [RentBookTheme.heroEnd, RentBookTheme.primaryEmerald],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                                .shadow(color: RentBookTheme.primaryEmerald.opacity(0.28), radius: 6, y: 3)
                        }
                    }

                    HStack(spacing: 14) {
                        legendDot(color: RentBookTheme.primaryEmerald, stroke: nil, label: "Occupied")
                        legendDot(color: RentBookTheme.cardBg, stroke: RentBookTheme.borderWarm, label: "Available")
                    }
                }

                if buildingRooms.isEmpty {
                    EmptyPromptCard(
                        systemImage: "square.grid.2x2",
                        title: "No rooms in \(building.name)",
                        message: "Tap Add room to add rooms to this building."
                    )
                } else {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(buildingRooms) { room in
                            let occupied = !RBBilling.isRoomEmpty(roomId: room.id, bookings: bookings)
                            Button {
                                selectedRoomForActions = room
                            } label: {
                                VStack(spacing: 4) {
                                    Text(room.roomNumber)
                                        .font(.headline.weight(.bold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.7)
                                    Text(RBFormat.inr(room.rent))
                                        .font(.caption2.weight(.medium))
                                        .opacity(occupied ? 0.92 : 0.75)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 68)
                                .background(
                                    Group {
                                        if occupied {
                                            LinearGradient(
                                                colors: [RentBookTheme.heroEnd, RentBookTheme.primaryEmerald],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        } else {
                                            RentBookTheme.cardBg
                                        }
                                    }
                                )
                                .foregroundStyle(occupied ? .white : RentBookTheme.ink)
                                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .stroke(
                                            occupied ? RentBookTheme.primaryEmerald : RentBookTheme.borderWarm,
                                            lineWidth: 1.25
                                        )
                                )
                                .shadow(
                                    color: occupied ? RentBookTheme.primaryEmerald.opacity(0.26) : Color.black.opacity(0.03),
                                    radius: occupied ? 6 : 2,
                                    y: occupied ? 3 : 1
                                )
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(RentBookTheme.canvasBg)
        .navigationTitle(building.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Backup", action: onShowAccountSheet)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(RentBookTheme.primaryEmerald)
            }
        }
        .onAppear {
            selectedBuildingID = building.id
        }
        .sheet(isPresented: $showEditBuilding) {
            BuildingEditorSheet(building: building)
        }
        .sheet(isPresented: $showAddRoom) {
            RoomEditorSheet(room: nil, defaultBuildingID: building.id)
        }
        .sheet(isPresented: $showMeterReadings) {
            MeterReadingsSheet(building: building)
        }
        .sheet(item: $selectedRoomForActions) { rm in
            RoomActionsSheet(room: rm, building: building, onNavigateToBill: onNavigateToBill)
        }
        .alert("Cannot Delete Building", isPresented: $deleteBlockedAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Delete or move all rooms and records inside this building before deleting it.")
        }
        .confirmationDialog("Delete \(building.name)?", isPresented: $confirmDeleteBuilding, titleVisibility: .visible) {
            Button("Delete Building", role: .destructive) {
                let now = RBFormat.nowMs()
                building.deletedAt = now
                building.updatedAt = now
                if selectedBuildingID == building.id {
                    selectedBuildingID = ""
                }
                sync.scheduleSyncAfterLocalEdit(context: context)
                dismiss()
            }
        }
    }

    private func legendDot(color: Color, stroke: Color?, label: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(color)
                .frame(width: 13, height: 13)
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(stroke ?? color, lineWidth: 1)
                )
            Text(label)
                .font(.caption)
                .foregroundStyle(RentBookTheme.mutedInk)
        }
    }
}
