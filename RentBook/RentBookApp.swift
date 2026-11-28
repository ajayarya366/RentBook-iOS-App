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
                .tint(RentBookTheme.primaryBlue)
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
    @State private var billIDToOpen: String?
    @State private var showAccountSheet = false

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(
                selectedTab: $selectedTab,
                selectedBillIDToOpen: $billIDToOpen,
                onShowAccountSheet: { showAccountSheet = true }
            )
            .tabItem {
                Label("Home", systemImage: "square.grid.2x2")
            }
            .tag(AppTab.home)

            BuildingsView(onShowAccountSheet: { showAccountSheet = true })
                .tabItem {
                    Label("Buildings", systemImage: "building.2")
                }
                .tag(AppTab.buildings)

            TenantsView(onShowAccountSheet: { showAccountSheet = true })
                .tabItem {
                    Label("Tenants", systemImage: "person.2")
                }
                .tag(AppTab.tenants)

            BookingsView(onShowAccountSheet: { showAccountSheet = true })
                .tabItem {
                    Label("Bookings", systemImage: "key")
                }
                .tag(AppTab.bookings)

            BillsView(
                selectedBillIDToOpen: $billIDToOpen,
                onShowAccountSheet: { showAccountSheet = true }
            )
            .tabItem {
                Label("Bills", systemImage: "doc.text")
            }
            .tag(AppTab.bills)
        }
        .sheet(isPresented: $showAccountSheet) {
            AccountSyncSheet()
        }
        .task {
            await sync.bootstrap(context: context)
        }
    }
}
