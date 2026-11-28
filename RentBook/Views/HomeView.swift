import SwiftData
import SwiftUI

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var tenants: [RBTenant]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBMeterReading> { $0.deletedAt == nil }) private var readings: [RBMeterReading]
    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var bills: [RBMonthlyBill]

    @Binding var selectedTab: AppTab
    @Binding var selectedBillIDToOpen: String?
    let onShowAccountSheet: () -> Void

    @State private var buildingFilterID: String = "ALL"
    @State private var meterMonthDate: Date = Date()
    @State private var meterDrafts: [String: String] = [:]

    @State private var showAddBuilding = false
    @State private var showAddTenant = false
    @State private var showNewBooking = false
    @State private var billSheetRequest: BillSheetRequest?

    private var meterMonthKey: String { RBFormat.monthKey(meterMonthDate) }

    var body: some View {
        NavigationStack {
            ScrollView {
                if buildings.isEmpty {
                    welcomeView
                        .padding()
                } else {
                    dashboardView
                        .padding(.horizontal)
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                }
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Dashboard")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                RentBookHeaderToolbar(onTapAccount: onShowAccountSheet)
            }
            .sheet(isPresented: $showAddBuilding) {
                BuildingEditorSheet(building: nil)
            }
            .sheet(isPresented: $showAddTenant) {
                TenantEditorSheet(tenant: nil, preselectedBuildingID: buildingFilterID == "ALL" ? "" : buildingFilterID)
            }
            .sheet(isPresented: $showNewBooking) {
                BookingEditorSheet(booking: nil, preBuildingID: buildingFilterID == "ALL" ? nil : buildingFilterID)
            }
            .sheet(item: $billSheetRequest) { req in
                BillEditorSheet(editBill: nil, preRoomID: req.roomID, preCurrMeter: req.currMeter, preDate: meterMonthDate)
            }
        }
    }

    // MARK: - Welcome State

    private var welcomeView: some View {
        VStack(spacing: 16) {
            VStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(RentBookTheme.softBlueTint)
                        .frame(width: 60, height: 60)
                    Text("₹")
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundStyle(RentBookTheme.primaryBlue)
                }
                Text("Start Managing Your Properties")
                    .font(.title3.weight(.bold))
                    .multilineTextAlignment(.center)
                Text("Keep each building separate, track room rents & meter readings in ₹, share PDF receipts, and back up free in your personal @gmail.com Drive & Sheet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                VStack(spacing: 10) {
                    Button {
                        showAddBuilding = true
                    } label: {
                        Label("Add First Building", systemImage: "plus")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(RentBookTheme.primaryBlue)

                    Button {
                        onShowAccountSheet()
                    } label: {
                        Label("Link Personal Gmail Backup", systemImage: "person.badge.shield.checkmark.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.bordered)
                    .tint(RentBookTheme.primaryBlue)

                    Button {
                        RentBookStoreHelper.loadSampleData(into: context)
                        sync.scheduleSyncAfterLocalEdit(context: context)
                    } label: {
                        Text("Load Demo Data")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(20)
            .background(RentBookTheme.cardBg)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            VStack(alignment: .leading, spacing: 10) {
                Text("100% Free Personal Gmail Storage")
                    .font(.headline)
                infoRow("1. Offline First:", "Saved permanently inside your iPhone via SwiftData.")
                infoRow("2. Personal Gmail Backup:", "Links directly to your own Google Drive (RentBook Data / RentBook Database Sheet) — never reads or stores inbox emails.")
                infoRow("3. Lost Phone Recovery:", "Sign in with the same @gmail.com on any new iPhone to restore all records & photos automatically.")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(RentBookTheme.cardBg)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func infoRow(_ title: String, _ desc: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline.weight(.bold))
            Text(desc).font(.caption).foregroundStyle(.secondary)
        }
    }

    // MARK: - Dashboard Content

    private var dashboardView: some View {
        let scopedBuildings = buildingFilterID == "ALL" ? buildings : buildings.filter { $0.id == buildingFilterID }
        let scopedRooms = rooms.filter { buildingFilterID == "ALL" || $0.buildingId == buildingFilterID }
        let occRooms = scopedRooms.filter { $0.status == "Occupied" }
        let activeBookings = bookings.filter { $0.status == "Active" && (buildingFilterID == "ALL" || $0.buildingId == buildingFilterID) }
        let scopedTenantsCount = buildingFilterID == "ALL" ? tenants.count : Set(activeBookings.map(\.tenantId)).count
        let pendingBills = bills
            .filter { (buildingFilterID == "ALL" || $0.buildingId == buildingFilterID) && $0.balanceDue > 0 }
            .sorted { ($0.year, $0.month, $0.createdAt) > ($1.year, $1.month, $1.createdAt) }
        let totalDues = pendingBills.reduce(0) { $0 + $1.balanceDue }

        return VStack(alignment: .leading, spacing: 14) {
            if !sync.auth.isSignedIn {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Link Personal Gmail for Auto-Backup")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(RentBookTheme.darkBlue)
                        Text("Free backup in your own Drive & Sheet — recover anytime if phone is lost.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Link Gmail") {
                        onShowAccountSheet()
                    }
                    .font(.caption.weight(.bold))
                    .buttonStyle(.borderedProminent)
                    .tint(RentBookTheme.primaryBlue)
                }
                .padding(12)
                .background(RentBookTheme.softBlueTint)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if buildings.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip(title: "All Buildings (\(buildings.count))", id: "ALL")
                        ForEach(buildings) { b in
                            filterChip(title: b.name, id: b.id)
                        }
                    }
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                KPIStatCard(icon: "building.2.fill", value: "\(scopedBuildings.count)", label: "Buildings")
                KPIStatCard(icon: "door.left.hand.open", value: "\(occRooms.count)/\(scopedRooms.count)", label: "Rooms occupied")
                KPIStatCard(icon: "person.2.fill", value: "\(scopedTenantsCount)", label: "Tenants")
                KPIStatCard(
                    icon: "indianrupeesign",
                    value: RBFormat.inr(totalDues),
                    label: "Total dues",
                    valueColor: totalDues > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.primaryBlue
                )
            }

            // Quick Actions
            HStack(spacing: 8) {
                quickAction(icon: "plus", title: "Building") { showAddBuilding = true }
                quickAction(icon: "person.badge.plus", title: "Tenant") { showAddTenant = true }
                quickAction(icon: "key.fill", title: "Book Room") { showNewBooking = true }
                quickAction(icon: "doc.text.fill", title: "New Bill") {
                    billSheetRequest = BillSheetRequest(roomID: nil, currMeter: nil)
                }
            }

            // Room-wise Meter Readings
            HStack {
                Label("Room-wise meter readings", systemImage: "gauge.with.dots.needle.33percent")
                    .font(.headline)
                Spacer()
                DatePicker("", selection: $meterMonthDate, displayedComponents: [.date])
                    .labelsHidden()
                    .datePickerStyle(.compact)
            }
            .padding(.top, 4)

            if occRooms.isEmpty {
                Text("No occupied rooms yet. Book a room to log monthly meter readings.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(RentBookTheme.cardBg)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                ForEach(occRooms.sorted { $0.roomNumber.localizedStandardCompare($1.roomNumber) == .orderedAscending }) { rm in
                    meterRoomCard(rm)
                }
            }

            // Pending Dues
            HStack {
                Text("Pending dues")
                    .font(.headline)
                Spacer()
                if !pendingBills.isEmpty {
                    Button("See all bills") {
                        selectedTab = .bills
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
            .padding(.top, 4)

            if pendingBills.isEmpty {
                Text("No pending dues. All bills settled!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(RentBookTheme.cardBg)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                ForEach(pendingBills.prefix(8)) { bill in
                    let ten = tenants.first { $0.id == bill.tenantId }
                    let rm = rooms.first { $0.id == bill.roomId }
                    let bldg = buildings.first { $0.id == bill.buildingId }

                    Button {
                        selectedBillIDToOpen = bill.id
                        selectedTab = .bills
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(ten?.fullName ?? "Tenant")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text("\(bldg?.name ?? "") · Room \(rm?.roomNumber ?? "—") · \(RBFormat.monthTitle(monthZeroBased: bill.month, year: bill.year))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text(RBFormat.inr(bill.balanceDue))
                                    .font(.subheadline.weight(.bold))
                                    .monospacedDigit()
                                    .foregroundStyle(RentBookTheme.unpaidRedText)
                                StatusPill(text: bill.status, style: bill.status == "Partial" ? .amber : .red)
                            }
                        }
                        .padding(14)
                        .background(RentBookTheme.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
        }
    }

    private func filterChip(title: String, id: String) -> some View {
        Button {
            buildingFilterID = id
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(buildingFilterID == id ? RentBookTheme.primaryBlue : RentBookTheme.cardBg)
                .foregroundStyle(buildingFilterID == id ? .white : .primary)
                .clipShape(Capsule())
        }
    }

    private func quickAction(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(RentBookTheme.softBlueTint)
                        .frame(width: 34, height: 34)
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(RentBookTheme.primaryBlue)
                }
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RentBookTheme.cardBg)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func meterRoomCard(_ rm: RBRoom) -> some View {
        let bldg = buildings.first { $0.id == rm.buildingId }
        let activeBks = bookings.filter { $0.roomId == rm.id && $0.status == "Active" }
        let tenantNames = activeBks.compactMap { bk in tenants.first { $0.id == bk.tenantId }?.fullName }.joined(separator: ", ")
        let savedMr = readings.first { $0.roomId == rm.id && $0.monthKey == meterMonthKey }
        let prevVal = savedMr?.prevReading ?? rm.lastMeterReading
        let defaultCurr = savedMr?.currReading ?? rm.lastMeterReading
        let currentStr = meterDrafts[rm.id] ?? (defaultCurr.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(defaultCurr))" : "\(defaultCurr)")
        let currVal = Double(currentStr) ?? defaultCurr
        let unitsUsed = max(0, currVal - prevVal)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(bldg?.name ?? "") · Room \(rm.roomNumber)")
                        .font(.subheadline.weight(.bold))
                    Text(tenantNames.isEmpty ? "Occupied" : tenantNames)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("Previous").font(.caption2).foregroundStyle(.secondary)
                    Text(String(format: "%.0f", prevVal)).font(.subheadline.weight(.bold)).monospacedDigit()
                }
            }

            HStack(spacing: 8) {
                TextField("Current reading", text: Binding(
                    get: { meterDrafts[rm.id] ?? currentStr },
                    set: { meterDrafts[rm.id] = $0 }
                ))
                .keyboardType(.decimalPad)
                .textFieldStyle(.roundedBorder)

                Button("Save") {
                    saveMeterReading(room: rm, prev: prevVal, curr: currVal)
                }
                .buttonStyle(.borderedProminent)
                .tint(RentBookTheme.primaryBlue)
            }

            HStack {
                Text("Units used: \(unitsUsed, specifier: "%.0f")")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Make Bill →") {
                    billSheetRequest = BillSheetRequest(roomID: rm.id, currMeter: currVal)
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(RentBookTheme.softBlueTint)
                .foregroundStyle(RentBookTheme.darkBlue)
                .clipShape(Capsule())
            }
        }
        .padding(14)
        .background(RentBookTheme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func saveMeterReading(room: RBRoom, prev: Double, curr: Double) {
        let now = RBFormat.nowMs()
        let actor = sync.activeActorLabel(context: context)
        let units = max(0, curr - prev)
        if let existing = readings.first(where: { $0.roomId == room.id && $0.monthKey == meterMonthKey }) {
            existing.prevReading = prev
            existing.currReading = curr
            existing.unitsUsed = units
            existing.savedBy = actor
            existing.updatedAt = now
        } else {
            context.insert(RBMeterReading(
                buildingId: room.buildingId,
                roomId: room.id,
                monthKey: meterMonthKey,
                prevReading: prev,
                currReading: curr,
                unitsUsed: units,
                savedBy: actor,
                createdAt: now,
                updatedAt: now
            ))
        }
        room.lastMeterReading = curr
        room.updatedAt = now
        sync.scheduleSyncAfterLocalEdit(context: context)
    }

    struct BillSheetRequest: Identifiable {
        let id = UUID()
        let roomID: String?
        let currMeter: Double?
    }
}
