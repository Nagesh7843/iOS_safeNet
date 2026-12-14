import Foundation
import SwiftUI

@MainActor
@Observable
final class DashboardViewModel {
    private let coordinator: AppCoordinator

    var isBusy: Bool = false

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
    }

    var protectionState: ProtectionState {
        coordinator.currentProtectionState()
    }

    var familyControlsAuth: FamilyControlsAuthState {
        coordinator.familyControls.authState
    }

    var networkFilterState: NetworkFilterCapabilityState {
        coordinator.networkFilter.capabilityState
    }

    var isStrictLockEnabled: Bool {
        coordinator.groupStore.isStrictLockEnabled
    }

    var isScheduleActive: Bool {
        coordinator.deviceActivity.isMonitoringSchedule
    }

    var streakMetrics: StreakMetrics {
        coordinator.streakTracker.currentMetrics()
    }

    var enabledCategoriesCount: Int {
        coordinator.groupStore.enabledCategories.count
    }

    var activeRulesCount: Int {
        coordinator.groupStore.customBlockedDomains.count
    }

    var allowlistCount: Int {
        coordinator.groupStore.allowlistedDomains.count
    }

    var primaryActionTitle: String {
        if familyControlsAuth != .approved {
            return "Authorize Screen Time"
        }
        return protectionState.isActive ? "Deactivate Protection" : "Activate Protection"
    }

    func handlePrimaryAction() async {
        if familyControlsAuth != .approved {
            isBusy = true
            let result = await coordinator.familyControls.requestAuthorization(for: .individual)
            isBusy = false
            coordinator.recordActivity(
                kind: .authorizationChanged,
                title: "Screen Time Authorization: \(result.displayLabel)",
                detail: coordinator.familyControls.lastErrorMessage ?? "Authorization status updated."
            )
            if result == .approved && !coordinator.groupStore.isProtectionActive {
                activateProtectionManually()
            }
            return
        }

        if protectionState.isActive {
            coordinator.requestSensitiveAction(.deactivateProtection)
        } else {
            activateProtectionManually()
        }
    }

    func activateProtectionManually() {
        guard coordinator.familyControls.authState == .approved else { return }
        coordinator.groupStore.isProtectionActive = true
        coordinator.applyCurrentProtectionSettings()

        if coordinator.groupStore.schedulePolicy.isEnabled {
            _ = coordinator.deviceActivity.applySchedule(coordinator.groupStore.schedulePolicy)
        }

        coordinator.recordActivity(
            kind: .protectionActivated,
            title: "Protection Activated",
            detail: "ManagedSettings adult web filtering and configured shields enforced."
        )
    }

    func requestStreakReset() {
        if coordinator.pinService.isPinConfigured {
            coordinator.requestSensitiveAction(.resetCleanStreak)
        } else {
            _ = coordinator.streakTracker.resetStreak()
            coordinator.recordActivity(
                kind: .pinChallenge,
                title: "Clean Streak Reset",
                detail: "Clean streak counter was reset."
            )
        }
    }
}
