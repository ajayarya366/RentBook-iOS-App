import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct AccountSyncSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncCoordinator.self) private var sync

    @State private var selectedTab = 0 // 0 Gmail Backup | 1 3 Users | 2 Export
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var confirmClear = false
    @State private var confirmRestore = false
    @State private var exportURL: IdentifiableURL?
    @State private var backupMessage: String?

    @State private var userNames = ["", "", ""]
    @State private var userRoles = ["", "", ""]
    @State private var landlordName = ""
    @State private var landlordPhone = ""
    @State private var upiId = ""
    @State private var defaultRate = "8"

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Section", selection: $selectedTab) {
                    Text("Gmail Backup").tag(0)
                    Text("3 Users").tag(1)
                    Text("iPhone & Export").tag(2)
                }
                .pickerStyle(.segmented)
                .padding()

                if selectedTab == 0 {
                    gmailBackupTab
                } else if selectedTab == 1 {
                    teamUsersTab
                } else {
                    iphoneBackupTab
                }
            }
            .background(RentBookTheme.canvasBg)
            .tint(RentBookTheme.primaryEmerald)
            .navigationTitle("Personal Gmail Backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { loadSettingsFields() }
            .sheet(item: $exportURL) { item in
                ShareSheet(items: [item.url])
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                if case .success(let url) = result {
                    let accessing = url.startAccessingSecurityScopedResource()
                    defer { if accessing { url.stopAccessingSecurityScopedResource() } }
                    if let data = try? Data(contentsOf: url),
                       let decoded = try? JSONDecoder().decode(RentBookSnapshot.self, from: data) {
                        RentBookStoreHelper.applySnapshot(decoded, to: context, clearFirst: true)
                        sync.scheduleSyncAfterLocalEdit(context: context)
                        backupMessage = "Backup restored from file!"
                    } else {
                        backupMessage = "Could not read RentBook JSON backup file."
                    }
                }
            }
            .alert("RentBook Backup", isPresented: Binding(get: { backupMessage != nil }, set: { if !$0 { backupMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(backupMessage ?? "")
            }
            .confirmationDialog("Restore everything from your Personal Gmail Drive?", isPresented: $confirmRestore, titleVisibility: .visible) {
                Button("Restore from Google Drive & Sheet") {
                    Task {
                        await sync.syncNow(context: context, restoreOnly: true, silent: false)
                        backupMessage = sync.lastToastMessage ?? sync.statusText
                    }
                }
            }
            .confirmationDialog("Clear all local iPhone data?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Clear Local Data", role: .destructive) {
                    RentBookStoreHelper.clearAllData(context: context)
                    backupMessage = "Local iPhone data cleared."
                }
            }
        }
    }

    // MARK: - Tab 1: Personal Gmail Drive & Sheets Backup

    private var gmailBackupTab: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(RentBookTheme.secondaryMint)
                            .frame(width: 44, height: 44)
                        Text("G")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(RentBookTheme.secondaryInk)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(sync.auth.isSignedIn ? sync.auth.userEmail : "Personal Gmail Not Linked")
                            .font(.subheadline.weight(.bold))
                        Text(sync.statusText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    StatusPill(text: sync.auth.isSignedIn ? "Linked" : "Offline", style: sync.auth.isSignedIn ? .green : .neutral)
                }

                if !sync.linkedSpreadsheetId.isEmpty {
                    Link(destination: URL(string: "https://docs.google.com/spreadsheets/d/\(sync.linkedSpreadsheetId)/edit")!) {
                        Label("Open RentBook Database Sheet", systemImage: "tablecells")
                    }
                }
            }

            if sync.auth.isSignedIn {
                Section("Sync & Lost Phone Recovery") {
                    Button {
                        Task {
                            await sync.syncNow(context: context, restoreOnly: false, silent: false)
                            backupMessage = sync.lastToastMessage ?? sync.statusText
                        }
                    } label: {
                        Label("Back Up Now to Google Drive & Sheet", systemImage: "arrow.triangle.2.circlepath")
                    }

                    Button {
                        confirmRestore = true
                    } label: {
                        Label("Restore All Data from Personal Gmail", systemImage: "icloud.and.arrow.down")
                    }

                    Button("Unlink Personal Gmail", role: .destructive) {
                        sync.unlinkGmail()
                    }
                }
            } else {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("100% Free with Your Personal @gmail.com")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(RentBookTheme.primaryEmerald)
                        Text("After you sign in with your Gmail, RentBook creates one app folder named RentBook Data and one Google Sheet named RentBook Database plus rentbook-backup.json inside YOUR Google Drive. It never reads or stores data inside email messages.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)

                    Button {
                        Task {
                            await sync.linkGmailAndSync(context: context)
                            if let msg = sync.lastToastMessage {
                                backupMessage = msg
                            }
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Label("Sign in with Personal Gmail", systemImage: "person.badge.shield.checkmark.fill")
                                .font(.headline)
                            Spacer()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(RentBookTheme.primaryEmerald)
                }

                if !sync.auth.isConfiguredForOAuth {
                    Section("1-Time Free iOS OAuth Setup (Before Signing In)") {
                        Text("Open console.cloud.google.com with your regular free @gmail.com → Enable Drive API & Sheets API → Choose External → Create Credentials → iOS OAuth Client ID → Paste your Client ID & reversed scheme into Config.xcconfig in Xcode.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    // MARK: - Tab 2: 3 Users

    private var teamUsersTab: some View {
        let settings = RentBookStoreHelper.ensureSettings(context: context)
        let users = RBSettingsDTO.decodeUsers(settings.usersJson)

        return Form {
            Section("Active User on This iPhone") {
                ForEach(users) { user in
                    let isActive = user.id == settings.activeUserSlotId
                    Button {
                        sync.switchActiveUserSlot(to: user.id, context: context)
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(user.name).font(.subheadline.weight(.bold)).foregroundStyle(.primary)
                                Text(user.role).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if isActive {
                                StatusPill(text: "Active", style: .green)
                            }
                        }
                    }
                }
            }

            Section("Customize 3 Users & Receipt Footer") {
                ForEach(0..<3, id: \.self) { idx in
                    TextField("User \(idx + 1) Name", text: $userNames[idx])
                    TextField("User \(idx + 1) Role", text: $userRoles[idx])
                }
                TextField("Landlord / Business Name", text: $landlordName)
                TextField("Landlord Phone", text: $landlordPhone).keyboardType(.phonePad)
                TextField("UPI ID (optional)", text: $upiId)
                TextField("Default Electricity ₹ / unit", text: $defaultRate).keyboardType(.decimalPad)

                Button("Save Team & Receipt Settings") {
                    saveTeamSettings()
                }
            }
        }
    }

    // MARK: - Tab 3: iPhone File Export & Demo Data

    private var iphoneBackupTab: some View {
        List {
            Section("Offline File Backup (.json)") {
                Button {
                    let snap = RentBookStoreHelper.exportSnapshot(context: context)
                    if let data = try? JSONEncoder().encode(snap) {
                        let url = FileManager.default.temporaryDirectory.appendingPathComponent("rentbook-backup-\(RBFormat.isoDate()).json")
                        try? data.write(to: url)
                        exportURL = IdentifiableURL(url: url)
                    }
                } label: {
                    Label("Export & Share JSON Backup (iCloud / AirDrop)", systemImage: "square.and.arrow.up")
                }

                Button {
                    showImporter = true
                } label: {
                    Label("Import JSON Backup File", systemImage: "tray.and.arrow.down")
                }
            }

            Section("Testing & Reset") {
                Button("Load Lovable Data (Yadav Palace)") {
                    RentBookStoreHelper.loadSampleData(into: context)
                    UserDefaults.standard.set(true, forKey: "rb_lovable_seed_v1")
                    sync.scheduleSyncAfterLocalEdit(context: context)
                    backupMessage = "Loaded all Yadav Palace buildings, rooms, tenants, bookings, bills & payments."
                }
                Button("Clear Local iPhone Data", role: .destructive) {
                    confirmClear = true
                }
            }
        }
    }

    private func loadSettingsFields() {
        let st = RentBookStoreHelper.ensureSettings(context: context)
        let users = RBSettingsDTO.decodeUsers(st.usersJson)
        for i in 0..<min(3, users.count) {
            userNames[i] = users[i].name
            userRoles[i] = users[i].role
        }
        landlordName = st.landlordName
        landlordPhone = st.landlordPhone
        upiId = st.upiId
        defaultRate = "\(st.defaultElecRate)"
    }

    private func saveTeamSettings() {
        let st = RentBookStoreHelper.ensureSettings(context: context)
        let existing = RBSettingsDTO.decodeUsers(st.usersJson)
        let updated = existing.enumerated().map { idx, u in
            RBUserSlot(
                id: u.id,
                name: userNames[idx].trimmingCharacters(in: .whitespaces).isEmpty ? u.name : userNames[idx],
                role: userRoles[idx].trimmingCharacters(in: .whitespaces).isEmpty ? u.role : userRoles[idx],
                colorHex: u.colorHex
            )
        }
        st.usersJson = RBSettingsDTO.encodeUsers(updated)
        st.landlordName = landlordName
        st.landlordPhone = landlordPhone
        st.upiId = upiId
        st.defaultElecRate = Double(defaultRate) ?? 8
        st.updatedAt = RBFormat.nowMs()
        sync.scheduleSyncAfterLocalEdit(context: context)
        backupMessage = "Saved team & receipt settings."
    }

    struct IdentifiableURL: Identifiable {
        let id = UUID()
        let url: URL
    }
}
