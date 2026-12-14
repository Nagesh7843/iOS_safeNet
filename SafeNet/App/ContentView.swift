import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @Bindable var coordinator: AppCoordinator

    @State private var dashboardVM: DashboardViewModel
    @State private var protectionVM: ProtectionViewModel
    @State private var blocklistsVM: BlocklistsViewModel
    @State private var activityVM: ActivityViewModel
    @State private var settingsVM: SettingsViewModel

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        _dashboardVM = State(initialValue: DashboardViewModel(coordinator: coordinator))
        _protectionVM = State(initialValue: ProtectionViewModel(coordinator: coordinator))
        _blocklistsVM = State(initialValue: BlocklistsViewModel(coordinator: coordinator))
        _activityVM = State(initialValue: ActivityViewModel(coordinator: coordinator))
        _settingsVM = State(initialValue: SettingsViewModel(coordinator: coordinator))
    }

    var body: some View {
        let activeScheme = settingsVM.colorSchemeOverride ?? systemColorScheme

        ZStack(alignment: .bottom) {
            LiquidGlassTheme.ambientGradient(
                for: activeScheme,
                state: coordinator.currentProtectionState()
            )

            Group {
                switch coordinator.selectedTab {
                case .home:
                    DashboardView(viewModel: dashboardVM, coordinator: coordinator)
                case .protection:
                    ProtectionView(viewModel: protectionVM)
                case .blocklists:
                    BlocklistsView(viewModel: blocklistsVM)
                case .activity:
                    ActivityView(viewModel: activityVM)
                case .settings:
                    SettingsView(viewModel: settingsVM, coordinator: coordinator)
                }
            }
            .transition(.opacity.combined(with: .scale(scale: 0.99)))

            LiquidGlassTabBar(selectedTab: $coordinator.selectedTab)
        }
        .preferredColorScheme(settingsVM.colorSchemeOverride)
        .sheet(isPresented: $coordinator.isPinSheetPresented) {
            if let action = coordinator.pendingSecurityAction {
                PinVerificationSheet(coordinator: coordinator, action: action)
            }
        }
        .task {
            coordinator.attachModelContext(modelContext)
            coordinator.handleSceneDidBecomeActive()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                coordinator.handleSceneDidBecomeActive()
            }
        }
    }
}
