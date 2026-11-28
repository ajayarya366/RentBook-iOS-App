import PhotosUI
import SwiftData
import SwiftUI

struct TenantsView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }, sort: \RBTenant.fullName) private var allTenants: [RBTenant]
    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var bills: [RBMonthlyBill]

    let onShowAccountSheet: () -> Void

    @State private var selectedBuildingFilter = "ALL" // "ALL" | "UNASSIGNED" | building.id
    @State private var searchText = ""
    @State private var showAddTenant = false
    @State private var selectedTenantDetail: RBTenant?
    @State private var tenantToEdit: RBTenant?

    private func scopeBuildingIDs(for tenant: RBTenant) -> (active: [RBBooking], bldgIDs: [String]) {
        let active = bookings.filter { $0.tenantId == tenant.id && $0.status == "Active" }
        let ids = active.map(\.buildingId).filter { !$0.isEmpty }
        if !ids.isEmpty { return (active, ids) }
        return ([], tenant.buildingId.isEmpty ? [] : [tenant.buildingId])
    }

    private func countForFilter(_ scopeID: String) -> Int {
        allTenants.filter { t in
            let info = scopeBuildingIDs(for: t)
            if scopeID == "UNASSIGNED" {
                return info.active.isEmpty && t.buildingId.isEmpty
            }
            return info.bldgIDs.contains(scopeID)
        }.count
    }

    private var filteredTenants: [RBTenant] {
        let byBuilding = allTenants.filter { t in
            if selectedBuildingFilter == "ALL" { return true }
            let info = scopeBuildingIDs(for: t)
            if selectedBuildingFilter == "UNASSIGNED" {
                return info.active.isEmpty && t.buildingId.isEmpty
            }
            return info.bldgIDs.contains(selectedBuildingFilter)
        }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return byBuilding }
        return byBuilding.filter {
            $0.fullName.lowercased().contains(q) ||
            $0.contactNumber.lowercased().contains(q) ||
            $0.aadhaarNumber.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // Building Selection Dropdown in Tenants Section
                    if !buildings.isEmpty {
                        Picker("Select Building", selection: $selectedBuildingFilter) {
                            Text("All Buildings (\(allTenants.count))").tag("ALL")
                            ForEach(buildings) { b in
                                Text("\(b.name) (\(countForFilter(b.id)))").tag(b.id)
                            }
                            Text("Not Assigned (\(countForFilter("UNASSIGNED")))").tag("UNASSIGNED")
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(RentBookTheme.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    if filteredTenants.isEmpty {
                        VStack(spacing: 12) {
                            Text("No tenants found").font(.headline)
                            Text("Save tenant name, phone, optional building, Aadhaar number & photos.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            Button("+ Add Tenant") { showAddTenant = true }
                                .buttonStyle(.borderedProminent)
                                .tint(RentBookTheme.primaryBlue)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(RentBookTheme.cardBg)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    } else {
                        ForEach(filteredTenants) { t in
                            tenantRowCard(t)
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Tenants")
            .searchable(text: $searchText, prompt: "Search name, phone or Aadhaar")
            .toolbar {
                RentBookHeaderToolbar(onTapAccount: onShowAccountSheet)
                ToolbarItem(placement: .primaryAction) {
                    Button { showAddTenant = true } label: { Label("Add", systemImage: "plus") }
                }
            }
            .sheet(isPresented: $showAddTenant) {
                let preBldg = (selectedBuildingFilter == "ALL" || selectedBuildingFilter == "UNASSIGNED") ? "" : selectedBuildingFilter
                TenantEditorSheet(tenant: nil, preselectedBuildingID: preBldg)
            }
            .sheet(item: $tenantToEdit) { t in
                TenantEditorSheet(tenant: t, preselectedBuildingID: t.buildingId)
            }
            .sheet(item: $selectedTenantDetail) { t in
                TenantDetailSheet(tenant: t)
            }
        }
    }

    private func tenantRowCard(_ tenant: RBTenant) -> some View {
        let activeBks = bookings.filter { $0.tenantId == tenant.id && $0.status == "Active" }
        let prefBldg = buildings.first { $0.id == tenant.buildingId }
        let due = bills.filter { $0.tenantId == tenant.id }.reduce(0) { $0 + $1.balanceDue }

        return HStack(spacing: 12) {
            Button {
                selectedTenantDetail = tenant
            } label: {
                HStack(spacing: 12) {
                    TenantAvatarView(name: tenant.fullName, photoData: tenant.photoData, size: 46)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tenant.fullName)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(tenant.contactNumber.isEmpty ? "No phone" : tenant.contactNumber)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        HStack(spacing: 6) {
                            if !activeBks.isEmpty {
                                let staySummary = activeBks.map { bk in
                                    let bName = buildings.first { $0.id == bk.buildingId }?.name ?? ""
                                    let rNum = rooms.first { $0.id == bk.roomId }?.roomNumber ?? "—"
                                    return "\(bName) · Room \(rNum)"
                                }.joined(separator: ", ")
                                StatusPill(text: staySummary, style: .green)
                            } else if let b = prefBldg {
                                StatusPill(text: "\(b.name) · No room yet", style: .blue)
                            } else {
                                StatusPill(text: "Not Assigned", style: .neutral)
                            }
                            if due > 0 {
                                StatusPill(text: "Due \(RBFormat.inr(due))", style: .red)
                            }
                        }
                    }
                    Spacer()
                }
            }

            Button {
                tenantToEdit = tenant
            } label: {
                Image(systemName: "pencil")
                    .padding(8)
                    .background(Color(UIColor.tertiarySystemFill))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(14)
        .background(RentBookTheme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct TenantEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let tenant: RBTenant?
    let preselectedBuildingID: String

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }, sort: \RBBuilding.name) private var buildings: [RBBuilding]

    @State private var buildingId = ""
    @State private var fullName = ""
    @State private var contactNumber = ""
    @State private var aadhaarNumber = ""
    @State private var photoData: Data?
    @State private var aadhaarImgData: Data?
    @State private var pickedPhotoItem: PhotosPickerItem?
    @State private var pickedAadhaarItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            Form {
                Section("Photos (Stored Offline + Backed Up)") {
                    HStack(spacing: 16) {
                        VStack(spacing: 6) {
                            TenantAvatarView(name: fullName.isEmpty ? "T" : fullName, photoData: photoData, size: 60)
                            PhotosPicker(selection: $pickedPhotoItem, matching: .images) {
                                Text(photoData == nil ? "Customer Photo" : "Change Photo")
                                    .font(.caption.weight(.semibold))
                            }
                            if photoData != nil {
                                Button("Remove", role: .destructive) { photoData = nil }
                                    .font(.caption2)
                            }
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 6) {
                            Group {
                                if let d = aadhaarImgData, let img = UIImage(data: d) {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    Text("ID Card")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .frame(width: 82, height: 60)
                            .background(Color(UIColor.tertiarySystemFill))
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                            PhotosPicker(selection: $pickedAadhaarItem, matching: .images) {
                                Text(aadhaarImgData == nil ? "Aadhaar Photo" : "Replace ID")
                                    .font(.caption.weight(.semibold))
                            }
                            if aadhaarImgData != nil {
                                Button("Remove", role: .destructive) { aadhaarImgData = nil }
                                    .font(.caption2)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.vertical, 4)
                }

                Section("Tenant Details") {
                    if !buildings.isEmpty {
                        Picker("Building (optional)", selection: $buildingId) {
                            Text("Not assigned to a building yet").tag("")
                            ForEach(buildings) { b in
                                Text(b.name).tag(b.id)
                            }
                        }
                    }
                    TextField("Full Name *", text: $fullName)
                    TextField("Contact Number *", text: $contactNumber).keyboardType(.phonePad)
                    TextField("Aadhaar Number", text: $aadhaarNumber).keyboardType(.numberPad)
                }
            }
            .navigationTitle(tenant == nil ? "Add Tenant" : "Edit Tenant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(fullName.trimmingCharacters(in: .whitespaces).isEmpty || contactNumber.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onChange(of: pickedPhotoItem) { _, item in
                Task {
                    if let raw = try? await item?.loadTransferable(type: Data.self), let uiImg = UIImage(data: raw) {
                        photoData = RentBookStoreHelper.compressJPEG(uiImg, maxDimension: 360, quality: 0.55)
                    }
                }
            }
            .onChange(of: pickedAadhaarItem) { _, item in
                Task {
                    if let raw = try? await item?.loadTransferable(type: Data.self), let uiImg = UIImage(data: raw) {
                        aadhaarImgData = RentBookStoreHelper.compressJPEG(uiImg, maxDimension: 700, quality: 0.55)
                    }
                }
            }
            .onAppear {
                if let t = tenant {
                    buildingId = t.buildingId
                    fullName = t.fullName
                    contactNumber = t.contactNumber
                    aadhaarNumber = t.aadhaarNumber
                    photoData = t.photoData
                    aadhaarImgData = t.aadhaarImgData
                } else {
                    buildingId = preselectedBuildingID
                }
            }
        }
    }

    private func save() {
        let now = RBFormat.nowMs()
        if let t = tenant {
            t.buildingId = buildingId
            t.fullName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
            t.contactNumber = contactNumber.trimmingCharacters(in: .whitespacesAndNewlines)
            t.aadhaarNumber = aadhaarNumber.trimmingCharacters(in: .whitespacesAndNewlines)
            t.photoData = photoData
            t.aadhaarImgData = aadhaarImgData
            t.updatedAt = now
        } else {
            context.insert(RBTenant(
                buildingId: buildingId,
                fullName: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
                contactNumber: contactNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                aadhaarNumber: aadhaarNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                photoData: photoData,
                aadhaarImgData: aadhaarImgData,
                createdBy: sync.activeActorLabel(context: context),
                createdAt: now,
                updatedAt: now
            ))
        }
        sync.scheduleSyncAfterLocalEdit(context: context)
        dismiss()
    }
}

struct TenantDetailSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let tenant: RBTenant

    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]
    @Query(filter: #Predicate<RBMonthlyBill> { $0.deletedAt == nil }) private var bills: [RBMonthlyBill]
    @Query(filter: #Predicate<RBPayment> { $0.deletedAt == nil }) private var payments: [RBPayment]

    @State private var showEdit = false
    @State private var showBookRoom = false
    @State private var vacateBooking: RBBooking?
    @State private var confirmDelete = false
    @State private var deleteBlockedAlert = false

    var body: some View {
        let activeBks = bookings.filter { $0.tenantId == tenant.id && $0.status == "Active" }
        let pastBks = bookings.filter { $0.tenantId == tenant.id && $0.status == "Vacated" }
        let tPayments = payments.filter { $0.tenantId == tenant.id }.sorted { $0.createdAt > $1.createdAt }
        let due = bills.filter { $0.tenantId == tenant.id }.reduce(0) { $0 + $1.balanceDue }
        let prefBldg = buildings.first { $0.id == tenant.buildingId }

        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        TenantAvatarView(name: tenant.fullName, photoData: tenant.photoData, size: 60)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tenant.fullName).font(.title3.weight(.bold))
                            if !tenant.contactNumber.isEmpty {
                                Link(tenant.contactNumber, destination: URL(string: "tel:\(tenant.contactNumber.filter(\.isNumber))")!)
                                    .font(.subheadline.weight(.semibold))
                            }
                            Text("Aadhaar: \(tenant.aadhaarNumber.isEmpty ? "Not entered" : tenant.aadhaarNumber)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    HStack(spacing: 10) {
                        Button("Edit") { showEdit = true }.buttonStyle(.bordered)
                        Button("Book Room") { showBookRoom = true }
                            .buttonStyle(.borderedProminent)
                            .tint(RentBookTheme.primaryBlue)
                        Button("Delete", role: .destructive) {
                            if !activeBks.isEmpty { deleteBlockedAlert = true }
                            else { confirmDelete = true }
                        }
                        .buttonStyle(.bordered)
                    }
                }

                if let d = tenant.aadhaarImgData, let img = UIImage(data: d) {
                    Section("Aadhaar Card Image") {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }

                Section(header: HStack {
                    Text("Active Stay")
                    Spacer()
                    Text(due > 0 ? "Due \(RBFormat.inr(due))" : "No dues")
                        .foregroundStyle(due > 0 ? RentBookTheme.unpaidRedText : RentBookTheme.paidGreenText)
                }) {
                    if activeBks.isEmpty {
                        Text(prefBldg != nil ? "Building: \(prefBldg!.name) · Not assigned to a room yet." : "Not currently assigned to a room.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(activeBks) { bk in
                            let bName = buildings.first { $0.id == bk.buildingId }?.name ?? ""
                            let rNum = rooms.first { $0.id == bk.roomId }?.roomNumber ?? "—"
                            VStack(alignment: .leading, spacing: 6) {
                                Text("\(bName) · Room \(rNum)").font(.headline)
                                Text("Since \(RBFormat.dateDisplay(bk.startDate)) · Advance \(RBFormat.inr(bk.advanceDeposit))")
                                    .font(.caption).foregroundStyle(.secondary)
                                if !bk.refName.isEmpty {
                                    Text("Ref: \(bk.refName) (\(bk.refContact))").font(.caption).foregroundStyle(.secondary)
                                }
                                Button("End Stay / Vacate") { vacateBooking = bk }
                                    .font(.caption.weight(.semibold))
                                    .buttonStyle(.bordered)
                            }
                        }
                    }
                }

                Section("Payment History (\(tPayments.count))") {
                    if tPayments.isEmpty {
                        Text("No payments recorded yet.").foregroundStyle(.secondary)
                    } else {
                        ForEach(tPayments) { p in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text("\(p.receiptNo) · \(p.paymentMethod)").font(.subheadline.weight(.semibold))
                                    Text("\(RBFormat.dateDisplay(p.paymentDate)) · By \(p.recordedBy)").font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(RBFormat.inr(p.amountReceived)).font(.subheadline.weight(.bold)).foregroundStyle(RentBookTheme.paidGreenText)
                            }
                        }
                    }
                }

                if !pastBks.isEmpty {
                    Section("Past Stays (\(pastBks.count))") {
                        ForEach(pastBks) { bk in
                            let bName = buildings.first { $0.id == bk.buildingId }?.name ?? ""
                            let rNum = rooms.first { $0.id == bk.roomId }?.roomNumber ?? "—"
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(bName) · Room \(rNum)").font(.subheadline.weight(.semibold))
                                Text("\(RBFormat.dateDisplay(bk.startDate)) → \(RBFormat.dateDisplay(bk.moveOutDate)) · Advance \(RBFormat.inr(bk.advanceDeposit))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle(tenant.fullName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sheet(isPresented: $showEdit) {
                TenantEditorSheet(tenant: tenant, preselectedBuildingID: tenant.buildingId)
            }
            .sheet(isPresented: $showBookRoom) {
                BookingEditorSheet(
                    booking: nil,
                    preBuildingID: activeBks.first?.buildingId ?? (tenant.buildingId.isEmpty ? nil : tenant.buildingId),
                    preTenantID: tenant.id
                )
            }
            .sheet(item: $vacateBooking) { bk in
                VacateBookingSheet(booking: bk)
            }
            .alert("Cannot Delete Active Tenant", isPresented: $deleteBlockedAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("End this tenant's active room stay before deleting.")
            }
            .confirmationDialog("Delete \(tenant.fullName)?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete Tenant", role: .destructive) {
                    let now = RBFormat.nowMs()
                    tenant.deletedAt = now
                    tenant.updatedAt = now
                    sync.scheduleSyncAfterLocalEdit(context: context)
                    dismiss()
                }
            }
        }
    }
}
