import GoogleSignIn
import SwiftData
import SwiftUI

enum AppTab: Hashable {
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

    @State private var selectedTab: AppTab = .buildings
    @State private var selectedBuildingID: String = ""
    @State private var billIDToOpen: String?
    @State private var showAccountSheet = false

    var body: some View {
        TabView(selection: $selectedTab) {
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
