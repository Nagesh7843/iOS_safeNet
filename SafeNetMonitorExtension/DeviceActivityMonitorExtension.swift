import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

@objc(SafeNetMonitorExtension)
final class SafeNetMonitorExtension: DeviceActivityMonitor {
    private let groupStore = AppGroupStore()
    private let managedStore = ManagedSettingsStore()

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)

        let blocked = groupStore.customBlockedDomains.prefix(DomainPolicyEngine.maxManagedSettingsWebDomains)
            .map { WebDomain(domain: $0) }
        let allowed = groupStore.allowlistedDomains.prefix(DomainPolicyEngine.maxManagedSettingsWebDomains)
            .map { WebDomain(domain: $0) }

        managedStore.webContent.blockedByFilter = .auto(Set(blocked), except: Set(allowed))
        managedStore.application.denyAppRemoval = groupStore.isDenyAppRemovalEnabled

        if let selectionData = groupStore.familyActivitySelectionData,
           let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: selectionData) {
            managedStore.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
            managedStore.shield.applicationCategories = selection.categoryTokens.isEmpty
                ? nil
                : .specific(selection.categoryTokens)
            managedStore.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        }

        groupStore.appendExtensionEvent(
            ActivityEventRecord(
                kind: .scheduleStarted,
                title: "Scheduled Guard Enforced",
                detail: "DeviceActivity interval started and ManagedSettings rules applied.",
                source: "DeviceActivityMonitor"
            )
        )
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)

        if !groupStore.isProtectionActive && !groupStore.isStrictLockEnabled {
            managedStore.clearAllSettings()
        }

        groupStore.appendExtensionEvent(
            ActivityEventRecord(
                kind: .scheduleEnded,
                title: "Scheduled Guard Ended",
                detail: groupStore.isProtectionActive
                    ? "Schedule ended; continuous SafeNet protection remains active."
                    : "DeviceActivity interval ended and scheduled restrictions cleared.",
                source: "DeviceActivityMonitor"
            )
        )
    }
}
