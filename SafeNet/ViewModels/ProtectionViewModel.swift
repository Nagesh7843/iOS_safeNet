import FamilyControls
import Foundation

@MainActor
@Observable
final class ProtectionViewModel {
    private let coordinator: AppCoordinator

    var activitySelection: FamilyActivitySelection = FamilyActivitySelection()
    var isActivityPickerPresented: Bool = false
    var showChildAuthAlert: Bool = false

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        if let data = coordinator.groupStore.familyActivitySelectionData,
           let decoded = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            self.activitySelection = decoded
        }
    }

    var isProtectionActive: Bool {
        coordinator.groupStore.isProtectionActive
    }

    var familyControlsAuth: FamilyControlsAuthState {
        coordinator.familyControls.authState
    }

    var denyAppRemoval: Bool {
        coordinator.groupStore.isDenyAppRemovalEnabled
    }

    var isStrictLockEnabled: Bool {
        coordinator.groupStore.isStrictLockEnabled
    }

    var schedulePolicy: SchedulePolicy {
        coordinator.groupStore.schedulePolicy
    }

    var networkFilterState: NetworkFilterCapabilityState {
        coordinator.networkFilter.capabilityState
    }

    var networkFilterDetail: String {
        coordinator.networkFilter.statusDetail
    }

    var selectedAppsCount: Int {
        activitySelection.applicationTokens.count
    }

    var selectedCategoriesCount: Int {
        activitySelection.categoryTokens.count
    }

    var selectedDomainsCount: Int {
        activitySelection.webDomainTokens.count
    }

    func isCategoryEnabled(_ category: BlockCategory) -> Bool {
        coordinator.groupStore.enabledCategories.contains(category)
    }

    func toggleCategory(_ category: BlockCategory, enabled: Bool) {
        var current = coordinator.groupStore.enabledCategories
        if enabled {
            current.insert(category)
        } else {
            if isStrictLockEnabled && category == .adult {
                return
            }
            current.remove(category)
        }
        coordinator.groupStore.enabledCategories = current
        if isProtectionActive {
            coordinator.applyCurrentProtectionSettings()
        }
    }

    func setDenyAppRemoval(_ enabled: Bool) {
        if !enabled && isStrictLockEnabled {
            coordinator.requestSensitiveAction(.disableStrictLock)
            return
        }
        coordinator.groupStore.isDenyAppRemovalEnabled = enabled
        if isProtectionActive {
            coordinator.applyCurrentProtectionSettings()
        }
    }

    func setStrictLock(_ enabled: Bool) {
        if enabled {
            coordinator.groupStore.isStrictLockEnabled = true
            coordinator.groupStore.isDenyAppRemovalEnabled = true
            if isProtectionActive {
                coordinator.applyCurrentProtectionSettings()
            }
            coordinator.recordActivity(
                kind: .pinChallenge,
                title: "Strict Lock Enabled",
                detail: "Deactivation requires PIN verification and 10-minute cooldown."
            )
        } else {
            coordinator.requestSensitiveAction(.disableStrictLock)
        }
    }

    func saveActivitySelection(_ newSelection: FamilyActivitySelection) {
        activitySelection = newSelection
        if let encoded = try? JSONEncoder().encode(newSelection) {
            coordinator.groupStore.familyActivitySelectionData = encoded
        }
        if isProtectionActive {
            coordinator.applyCurrentProtectionSettings()
        }
        coordinator.recordActivity(
            kind: .appShielded,
            title: "App Restrictions Updated",
            detail: "\(newSelection.applicationTokens.count) apps, \(newSelection.categoryTokens.count) categories selected."
        )
    }

    func updateSchedule(_ updated: SchedulePolicy) {
        coordinator.groupStore.schedulePolicy = updated
        let ok = coordinator.deviceActivity.applySchedule(updated)
        if updated.isEnabled && ok {
            coordinator.recordActivity(
                kind: .scheduleStarted,
                title: "Protection Schedule Saved",
                detail: String(
                    format: "Active daily %02d:%02d – %02d:%02d via DeviceActivity.",
                    updated.startHour, updated.startMinute, updated.endHour, updated.endMinute
                )
            )
        } else if !updated.isEnabled {
            coordinator.deviceActivity.stopSchedule()
        }
    }

    func requestChildParentalControl() async {
        _ = await coordinator.familyControls.requestAuthorization(for: .child)
        coordinator.recordActivity(
            kind: .authorizationChanged,
            title: "Child Parental Control Requested",
            detail: coordinator.familyControls.lastErrorMessage ?? "FamilySharing child mode updated."
        )
    }

    func togglePacketTunnel(enable: Bool) async {
        if enable {
            await coordinator.networkFilter.enablePacketTunnel(upstream: coordinator.groupStore.upstreamDnsOption)
        } else {
            await coordinator.networkFilter.disablePacketTunnel()
        }
    }
}
