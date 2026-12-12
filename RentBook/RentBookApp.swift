import GoogleSignIn
import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case home
    case buildings
    case tenants
    case bookings
    case bills
}

@main
struct RentBookApp: App {
    let modelContainer: ModelContainer
    @State private var syncCoordinator = SyncCoordinator()

    init() {
        do {
            modelContainer = try ModelContainer(
                for: RBBuilding.self,
                RBRoom.self,
                RBTenant.self,
                RBBooking.self,
                RBBookingDeposit.self,
                RBMeterReading.self,
                RBMonthlyBill.self,
                RBPayment.self,
                RBAppSettings.self
            )
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootContentView()
                .environment(syncCoordinator)
                .tint(RentBookTheme.primaryEmerald)
                .onOpenURL { url in
                    _ = syncCoordinator.auth.handleURL(url)
                }
        }
        .modelContainer(modelContainer)
    }
}

struct RootContentView: View {
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync

    @State private var selectedTab: AppTab = .home
    @State private var selectedBuildingID: String = ""
    @State private var billIDToOpen: String?
    @State private var showAccountSheet = false
    @AppStorage("rb_lovable_seed_v3") private var didSeedLovableData = false

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeDashboardView(
                selectedTab: $selectedTab,
                onShowAccountSheet: { showAccountSheet = true }
            )
            .tabItem {
                Label("Home", systemImage: "house")
            }
            .tag(AppTab.home)

            BuildingsView(
                selectedBuildingID: $selectedBuildingID,
                onNavigateToBill: { billID in
                    billIDToOpen = billID
                    selectedTab = .bills
                },
                onShowAccountSheet: { showAccountSheet = true }
            )
            .tabItem {
                Label("Buildings", systemImage: "building.2")
            }
            .tag(AppTab.buildings)

            TenantsView(onShowAccountSheet: { showAccountSheet = true })
                .tabItem {
                    Label("Tenants", systemImage: "person.2")
                }
                .tag(AppTab.tenants)

            BookingsView(
                selectedBuildingID: $selectedBuildingID,
                onShowAccountSheet: { showAccountSheet = true }
            )
            .tabItem {
                Label("Bookings", systemImage: "key")
            }
            .tag(AppTab.bookings)

            BillsView(
                selectedBuildingID: $selectedBuildingID,
                selectedBillIDToOpen: $billIDToOpen,
                onShowAccountSheet: { showAccountSheet = true }
            )
            .tabItem {
                Label("Bills", systemImage: "doc.text")
            }
            .tag(AppTab.bills)
        }
        .tint(RentBookTheme.primaryEmerald)
        .sheet(isPresented: $showAccountSheet) {
            AccountSyncSheet()
        }
        .task {
            if !didSeedLovableData {
                let bldgs = (try? context.fetch(FetchDescriptor<RBBuilding>())) ?? []
                let tens = (try? context.fetch(FetchDescriptor<RBTenant>())) ?? []
                let bks = (try? context.fetch(FetchDescriptor<RBBooking>())) ?? []
                let pays = (try? context.fetch(FetchDescriptor<RBPayment>())) ?? []
                let hasLinkedSheet = !(UserDefaults.standard.string(forKey: "rb_ios_spreadsheet_id") ?? "").isEmpty
                let isEmpty = bldgs.isEmpty && tens.isEmpty
                let isLegacyDummy = bldgs.count == 2 &&
                    bldgs.allSatisfy { $0.name == "Sunrise Residency" || $0.name == "Green View Annex" } &&
                    tens.count <= 2 &&
                    tens.allSatisfy { $0.fullName == "Rahul Sharma" || $0.fullName == "Vikram Patel" }
                let isUntouchedPriorLovable =
                    !hasLinkedSheet &&
                    bldgs.contains { $0.id == "a6ca2481-3c37-4e0f-bf55-b3d84b0a5d91" } &&
                    pays.count <= 16 &&
                    bks.count <= 71 &&
                    tens.count <= 38
                if isEmpty || isLegacyDummy || isUntouchedPriorLovable {
                    RentBookStoreHelper.loadSampleData(into: context)
                }
                didSeedLovableData = true
            }
            await sync.bootstrap(context: context)
            RentBookStoreHelper.generateDueBills(
                context: context,
                actor: sync.activeActorLabel(context: context)
            )
        }
        .onChange(of: selectedTab) { _, _ in
            RentBookStoreHelper.generateDueBills(
                context: context,
                actor: sync.activeActorLabel(context: context)
            )
        }
    }
}
