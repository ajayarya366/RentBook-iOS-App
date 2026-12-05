import PhotosUI
import SwiftData
import SwiftUI

struct TenantsView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    @Query(filter: #Predicate<RBTenant> { $0.deletedAt == nil }) private var allTenants: [RBTenant]
    @Query(filter: #Predicate<RBBuilding> { $0.deletedAt == nil }) private var buildings: [RBBuilding]
    @Query(filter: #Predicate<RBRoom> { $0.deletedAt == nil }) private var rooms: [RBRoom]
    @Query(filter: #Predicate<RBBooking> { $0.deletedAt == nil }) private var bookings: [RBBooking]

    let onShowAccountSheet: () -> Void

    @State private var searchText = ""
    @State private var showAddTenant = false
    @State private var selectedTenantDetail: RBTenant?
    @State private var editingTenant: RBTenant?

    private var filteredTenants: [RBTenant] {
        let sorted = allTenants.sorted { $0.createdAt > $1.createdAt }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return sorted }
        return sorted.filter {
            $0.fullName.lowercased().contains(q) ||
            $0.contactNumber.lowercased().contains(q) ||
            $0.alternatePhone.lowercased().contains(q) ||
            $0.job.lowercased().contains(q) ||
            $0.aadhaarNumber.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // Search & Add Row
                    HStack(spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(RentBookTheme.mutedInk)
                            TextField("Search name, phone, job, Aadhaar", text: $searchText)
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

                        Button {
                            showAddTenant = true
                        } label: {
                            Label("Add", systemImage: "plus")
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(RentBookTheme.primaryEmerald)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }

                    if filteredTenants.isEmpty {
                        EmptyPromptCard(
                            systemImage: "person.2",
                            title: searchText.isEmpty ? "No tenants registered yet" : "No matching tenants",
                            message: "Save tenant name, contact number, job, photograph, and front & back Aadhaar card."
                        )
                        if searchText.isEmpty {
                            Button {
                                showAddTenant = true
                            } label: {
                                Label("Add tenant", systemImage: "plus")
                                    .font(.subheadline.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(RentBookTheme.primaryEmerald)
                        }
                    } else {
                        ForEach(filteredTenants) { tenant in
                            tenantRowCard(tenant)
                        }
                    }
                }
                .padding()
            }
            .background(RentBookTheme.canvasBg)
            .navigationTitle("Tenants")
            .toolbar {
                RentBookHeaderToolbar(onTapSync: onShowAccountSheet)
            }
            .sheet(isPresented: $showAddTenant) {
                TenantEditorSheet(tenant: nil)
            }
            .sheet(item: $editingTenant) { t in
                TenantEditorSheet(tenant: t)
            }
            .sheet(item: $selectedTenantDetail) { t in
                TenantDetailSheet(tenant: t)
            }
        }
    }

    private func tenantRowCard(_ tenant: RBTenant) -> some View {
        let activeBk = bookings.first { $0.tenantId == tenant.id && $0.status == "Active" }
        let room = activeBk.flatMap { bk in rooms.first(where: { $0.id == bk.roomId }) }
        let bldg = activeBk.flatMap { bk in buildings.first(where: { $0.id == bk.buildingId }) }

        return HStack(spacing: 10) {
            Button {
                selectedTenantDetail = tenant
            } label: {
                HStack(spacing: 12) {
                    TenantAvatarView(name: tenant.fullName, photoData: tenant.photoData, size: 46)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(tenant.fullName)
                            .font(.headline)
                            .foregroundStyle(RentBookTheme.ink)
                        HStack(spacing: 6) {
                            if !tenant.contactNumber.isEmpty {
                                Text(tenant.contactNumber)
                            }
                            if !tenant.job.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text("· \(tenant.job)")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(RentBookTheme.mutedInk)
                        .lineLimit(1)
                    }

                    Spacer()

                    if let rm = room {
                        StatusPill(
                            text: "\(bldg?.name ?? "Room") \(rm.roomNumber)",
                            style: .green
                        )
                    } else {
                        StatusPill(text: "Not staying", style: .neutral)
                    }
                }
            }

            Button {
                editingTenant = tenant
            } label: {
                Image(systemName: "pencil")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(RentBookTheme.primaryEmerald)
                    .padding(8)
                    .background(RentBookTheme.secondaryMint.opacity(0.6))
                    .clipShape(Circle())
            }
            .accessibilityLabel("Edit tenant")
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

struct TenantEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    let tenant: RBTenant?
    var onCreatedTenantID: ((String) -> Void)? = nil

    @State private var fullName = ""
    @State private var contactNumber = ""
    @State private var alternatePhone = ""
    @State private var job = ""
    @State private var aadhaarNumber = ""

    @State private var photoData: Data?
    @State private var aadhaarImgData: Data?
    @State private var aadhaarBackData: Data?

    @State private var pickedPhotoItem: PhotosPickerItem?
    @State private var pickedFrontItem: PhotosPickerItem?
    @State private var pickedBackItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            Form {
                Section("Photos & Govt. ID") {
                    HStack(spacing: 14) {
                        photoPickerSlot(
                            title: "Photograph",
                            data: $photoData,
                            item: $pickedPhotoItem,
                            circle: true
                        )
                        photoPickerSlot(
                            title: "Govt. ID (Front)",
                            data: $aadhaarImgData,
                            item: $pickedFrontItem,
                            circle: false
                        )
                        photoPickerSlot(
                            title: "Govt. ID (Back)",
                            data: $aadhaarBackData,
                            item: $pickedBackItem,
                            circle: false
                        )
                    }
                    .padding(.vertical, 6)
                }

                Section("Tenant Details") {
                    TextField("Full name *", text: $fullName)
                    TextField("Contact number *", text: $contactNumber)
                        .keyboardType(.phonePad)
                    TextField("Alternate contact number", text: $alternatePhone)
                        .keyboardType(.phonePad)
                    TextField("Job / occupation", text: $job)
                    TextField("Govt. ID number", text: $aadhaarNumber)
                        .keyboardType(.numberPad)
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle(tenant == nil ? "Add tenant" : "Edit tenant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(
                            fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                            contactNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        )
                }
            }
            .onChange(of: pickedPhotoItem) { _, item in
                Task {
                    if let raw = try? await item?.loadTransferable(type: Data.self), let img = UIImage(data: raw) {
                        photoData = RentBookStoreHelper.compressJPEG(img, maxDimension: 360, quality: 0.55)
                    }
                }
            }
            .onChange(of: pickedFrontItem) { _, item in
                Task {
                    if let raw = try? await item?.loadTransferable(type: Data.self), let img = UIImage(data: raw) {
                        aadhaarImgData = RentBookStoreHelper.compressJPEG(img, maxDimension: 720, quality: 0.55)
                    }
                }
            }
            .onChange(of: pickedBackItem) { _, item in
                Task {
                    if let raw = try? await item?.loadTransferable(type: Data.self), let img = UIImage(data: raw) {
                        aadhaarBackData = RentBookStoreHelper.compressJPEG(img, maxDimension: 720, quality: 0.55)
                    }
                }
            }
            .onAppear {
                if let t = tenant {
                    fullName = t.fullName
                    contactNumber = t.contactNumber
                    alternatePhone = t.alternatePhone
                    job = t.job
                    aadhaarNumber = t.aadhaarNumber
                    photoData = t.photoData
                    aadhaarImgData = t.aadhaarImgData
                    aadhaarBackData = t.aadhaarBackData
                }
            }
        }
    }

    private func photoPickerSlot(
        title: String,
        data: Binding<Data?>,
        item: Binding<PhotosPickerItem?>,
        circle: Bool
    ) -> some View {
        VStack(spacing: 6) {
            ZStack {
                if let d = data.wrappedValue, let uiImg = UIImage(data: d) {
                    Image(uiImage: uiImg)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: circle ? "person.crop.circle" : "creditcard")
                        .font(.title3)
                        .foregroundStyle(RentBookTheme.mutedInk)
                }
            }
            .frame(width: circle ? 66 : 82, height: 66)
            .background(RentBookTheme.mutedBg)
            .clipShape(RoundedRectangle(cornerRadius: circle ? 33 : 10, style: .continuous))

            PhotosPicker(selection: item, matching: .images) {
                Text(data.wrappedValue == nil ? title : "Replace")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(RentBookTheme.primaryEmerald)
                    .multilineTextAlignment(.center)
            }

            if data.wrappedValue != nil {
                Button("Remove", role: .destructive) {
                    data.wrappedValue = nil
                }
                .font(.caption2)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func save() {
        let now = RBFormat.nowMs()
        let cleanName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPhone = contactNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAlt = alternatePhone.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanJob = job.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAadhaar = aadhaarNumber.trimmingCharacters(in: .whitespacesAndNewlines)

        if let t = tenant {
            t.fullName = cleanName
            t.contactNumber = cleanPhone
            t.alternatePhone = cleanAlt
            t.job = cleanJob
            t.aadhaarNumber = cleanAadhaar
            t.photoData = photoData
            t.aadhaarImgData = aadhaarImgData
            t.aadhaarBackData = aadhaarBackData
            t.updatedAt = now
        } else {
            let created = RBTenant(
                buildingId: "",
                fullName: cleanName,
                contactNumber: cleanPhone,
                alternatePhone: cleanAlt,
                job: cleanJob,
                aadhaarNumber: cleanAadhaar,
                photoData: photoData,
                aadhaarImgData: aadhaarImgData,
                aadhaarBackData: aadhaarBackData,
                createdBy: sync.activeActorLabel(context: context),
                createdAt: now,
                updatedAt: now
            )
            context.insert(created)
            try? context.save()
            onCreatedTenantID?(created.id)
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

    @State private var showEdit = false
    @State private var confirmDelete = false
    @State private var deleteBlockedAlert = false
    @State private var photoToZoom: PhotoViewerItem?

    private var tenantBookings: [RBBooking] {
        bookings.filter { $0.tenantId == tenant.id }.sorted { $0.createdAt > $1.createdAt }
    }

    private var activeBooking: RBBooking? {
        tenantBookings.first { $0.status == "Active" }
    }

    var body: some View {
        let totalDue = bills.filter { $0.tenantId == tenant.id }.reduce(0) { $0 + $1.balanceDue }

        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Button {
                            if let d = tenant.photoData, let img = UIImage(data: d) {
                                photoToZoom = PhotoViewerItem(image: img, title: tenant.fullName)
                            }
                        } label: {
                            TenantAvatarView(name: tenant.fullName, photoData: tenant.photoData, size: 60)
                        }
                        .disabled(tenant.photoData == nil)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(tenant.fullName)
                                .font(.title3.weight(.bold))
                            if !tenant.contactNumber.isEmpty {
                                Link(tenant.contactNumber, destination: URL(string: "tel:\(tenant.contactNumber.filter(\.isNumber))")!)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(RentBookTheme.primaryEmerald)
                            }
                            if !tenant.alternatePhone.isEmpty, let altUrl = URL(string: "tel:\(tenant.alternatePhone.filter(\.isNumber))") {
                                Link("Alternate: \(tenant.alternatePhone)", destination: altUrl)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(RentBookTheme.primaryEmerald)
                            }
                            if !tenant.job.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text("Job: \(tenant.job)")
                                    .font(.caption)
                                    .foregroundStyle(RentBookTheme.mutedInk)
                            }
                            if !tenant.aadhaarNumber.isEmpty {
                                Text("Govt. ID: \(tenant.aadhaarNumber)")
                                    .font(.caption)
                                    .foregroundStyle(RentBookTheme.mutedInk)
                            }
                        }
                    }
                    .padding(.vertical, 4)

                    HStack(spacing: 10) {
                        Button("Edit") { showEdit = true }
                            .buttonStyle(.bordered)
                            .tint(RentBookTheme.primaryEmerald)

                        Button("Delete", role: .destructive) {
                            if !tenantBookings.isEmpty {
                                deleteBlockedAlert = true
                            } else {
                                confirmDelete = true
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                }

                Section("Stay status") {
                    if let active = activeBooking {
                        let bName = buildings.first(where: { $0.id == active.buildingId })?.name ?? "Building"
                        let rNum = rooms.first(where: { $0.id == active.roomId })?.roomNumber ?? "—"
                        LabeledContent("Current room", value: "\(bName) · Room \(rNum)")
                        LabeledContent("Since", value: RBFormat.dateDisplay(active.startDate))
                        if totalDue > 0 {
                            LabeledContent("Pending due", value: RBFormat.inr(totalDue))
                                .foregroundStyle(RentBookTheme.unpaidRedText)
                        }
                    } else {
                        Text("Not staying in any room currently.")
                            .foregroundStyle(RentBookTheme.mutedInk)
                    }
                    LabeledContent("Total stay records", value: "\(tenantBookings.count)")
                }

                if let front = tenant.aadhaarImgData, let img = UIImage(data: front) {
                    Section("Govt. ID (Front)") {
                        Button {
                            photoToZoom = PhotoViewerItem(image: img, title: "Govt. ID (Front)")
                        } label: {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 210)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }

                if let back = tenant.aadhaarBackData, let img = UIImage(data: back) {
                    Section("Govt. ID (Back)") {
                        Button {
                            photoToZoom = PhotoViewerItem(image: img, title: "Govt. ID (Back)")
                        } label: {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 210)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle("Tenant Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showEdit) {
                TenantEditorSheet(tenant: tenant)
            }
            .fullScreenCover(item: $photoToZoom) { item in
                PhotoViewerSheet(item: item)
            }
            .alert("Cannot Delete Tenant", isPresented: $deleteBlockedAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("This tenant has booking records attached and cannot be deleted.")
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
