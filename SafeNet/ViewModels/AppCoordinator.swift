import FamilyControls
import Foundation
import SwiftData
import SwiftUI

@MainActor
@Observable
final class AppCoordinator {
    let groupStore: AppGroupStore
    let pinService: SecurityPinService
    let familyControls: FamilyControlsService
    let managedSettings: ManagedSettingsApplying
    let deviceActivity: DeviceActivityService
    let networkFilter: NetworkFilterService
    let streakTracker: StreakTracker

    private(set) var modelContext: ModelContext?

    var selectedTab: MainTab = .home
    var isPinSheetPresented: Bool = false
    var pendingSecurityAction: SecurityChallengeAction?
    var statusBannerMessage: String?

    enum SecurityChallengeAction: Equatable {
        case deactivateProtection
        case disableStrictLock
        case resetCleanStreak
        case manageSecurityPin
    }

    init(
        groupStore: AppGroupStore = AppGroupStore(),
        pinService: SecurityPinService = SecurityPinService(),
        familyControls: FamilyControlsService = FamilyControlsService(),
        managedSettings: ManagedSettingsApplying = ManagedSettingsService(),
        deviceActivity: DeviceActivityService = DeviceActivityService(),
        networkFilter: NetworkFilterService = NetworkFilterService(),
        streakTracker: StreakTracker? = nil
    ) {
        self.groupStore = groupStore
        self.pinService = pinService
        self.familyControls = familyControls
        self.managedSettings = managedSettings
        self.deviceActivity = deviceActivity
        self.networkFilter = networkFilter
        self.streakTracker = streakTracker ?? StreakTracker(store: groupStore)
    }

    func attachModelContext(_ context: ModelContext) {
        guard modelContext == nil else { return }
        self.modelContext = context
        seedInitialRulesIfNeeded(context: context)
        syncRulesToAppGroup(context: context)
        ingestExtensionEvents(context: context)
    }

    func handleSceneDidBecomeActive() {
        familyControls.refreshStatus()
        deviceActivity.refreshMonitoringStatus()
        Task {
            await networkFilter.refreshStatus()
        }
        if let modelContext {
            ingestExtensionEvents(context: modelContext)
        }
    }

    func currentProtectionState() -> ProtectionState {
        if familyControls.authState != .approved {
            return groupStore.isProtectionActive ? .permissionRequired : .inactive
        }
        if !groupStore.isProtectionActive {
            return .inactive
        }
        if networkFilter.capabilityState == .requiresEntitlement {
            return .degraded
        }
        return .protected
    }

    func buildPolicyEngine() -> DomainPolicyEngine {
        var rules: [DomainRule] = []
        var allowlist = Set<String>(DomainPolicyEngine.defaultAllowlistDomains)

        if let modelContext {
            let fetchedRules = (try? modelContext.fetch(FetchDescriptor<DomainRuleEntity>())) ?? []
            rules = fetchedRules.map(\.asDomainModel)

            let fetchedAllow = (try? modelContext.fetch(FetchDescriptor<AllowlistEntryEntity>())) ?? []
            if !fetchedAllow.isEmpty {
                allowlist = Set(fetchedAllow.map(\.domain))
            }
        } else {
            rules = DomainPolicyEngine.seedDefaultRules()
            allowlist = Set(groupStore.allowlistedDomains)
        }

        return DomainPolicyEngine(
            blockedRules: rules,
            allowlistDomains: allowlist,
            enabledCategories: groupStore.enabledCategories
        )
    }

    func applyCurrentProtectionSettings() {
        guard familyControls.authState == .approved else { return }
        let engine = buildPolicyEngine()
        if let modelContext {
            syncRulesToAppGroup(context: modelContext)
        }

        managedSettings.applyProtection(
            policyEngine: engine,
            selectionData: groupStore.familyActivitySelectionData,
            denyAppRemoval: groupStore.isDenyAppRemovalEnabled,
            denyAppInstallation: groupStore.isStrictLockEnabled
        )
    }

    func recordActivity(kind: ActivityEventKind, title: String, detail: String, source: String = "App") {
        guard let modelContext else { return }
        let entity = ActivityEventEntity(
            timestamp: Date(),
            kindRaw: kind.rawValue,
            title: title,
            detail: detail,
            source: source
        )
        modelContext.insert(entity)
        try? modelContext.save()
    }

    func requestSensitiveAction(_ action: SecurityChallengeAction) {
        pendingSecurityAction = action
        isPinSheetPresented = true
    }

    func executeAuthorizedAction(_ action: SecurityChallengeAction) {
        switch action {
        case .deactivateProtection:
            groupStore.isProtectionActive = false
            groupStore.isStrictLockEnabled = false
            managedSettings.clearProtection()
            deviceActivity.stopSchedule()
            try? pinService.resetCooldown()
            NotificationService.shared.cancelCooldownNotification()
            recordActivity(
                kind: .protectionDeactivated,
                title: "Protection Deactivated",
                detail: "Verified by security PIN and cooldown policy."
            )
        case .disableStrictLock:
            groupStore.isStrictLockEnabled = false
            try? pinService.resetCooldown()
            NotificationService.shared.cancelCooldownNotification()
            if groupStore.isProtectionActive {
                applyCurrentProtectionSettings()
            }
            recordActivity(
                kind: .pinChallenge,
                title: "Strict Lock Disabled",
                detail: "Strict Lock restriction unlocked after verification."
            )
        case .resetCleanStreak:
            _ = streakTracker.resetStreak()
            recordActivity(
                kind: .pinChallenge,
                title: "Clean Streak Reset",
                detail: "Clean streak counter was reset after PIN verification."
            )
        case .manageSecurityPin:
            break
        }
        pendingSecurityAction = nil
        isPinSheetPresented = false
    }

    func syncRulesToAppGroup(context: ModelContext) {
        let fetchedRules = (try? context.fetch(FetchDescriptor<DomainRuleEntity>())) ?? []
        let enabledDomains = fetchedRules
            .filter { $0.isEnabled && groupStore.enabledCategories.contains(BlockCategory(rawValue: $0.categoryRaw) ?? .adult) }
            .map(\.domain)
        groupStore.customBlockedDomains = enabledDomains

        let fetchedAllow = (try? context.fetch(FetchDescriptor<AllowlistEntryEntity>())) ?? []
        groupStore.allowlistedDomains = fetchedAllow.map(\.domain)
    }

    private func seedInitialRulesIfNeeded(context: ModelContext) {
        let existingCount = (try? context.fetchCount(FetchDescriptor<DomainRuleEntity>())) ?? 0
        if existingCount == 0 {
            for rule in DomainPolicyEngine.seedDefaultRules() {
                context.insert(
                    DomainRuleEntity(
                        id: rule.id,
                        domain: rule.domain,
                        categoryRaw: rule.category.rawValue,
                        isEnabled: rule.isEnabled,
                        isBuiltIn: rule.isBuiltIn,
                        createdAt: rule.createdAt
                    )
                )
            }
        }

        let existingAllowCount = (try? context.fetchCount(FetchDescriptor<AllowlistEntryEntity>())) ?? 0
        if existingAllowCount == 0 {
            for domain in DomainPolicyEngine.defaultAllowlistDomains {
                context.insert(
                    AllowlistEntryEntity(
                        domain: domain,
                        note: "Trusted Reference"
                    )
                )
            }
        }
        try? context.save()
    }

    private func ingestExtensionEvents(context: ModelContext) {
        let queued = groupStore.drainExtensionEvents()
        guard !queued.isEmpty else { return }
        for event in queued {
            context.insert(
                ActivityEventEntity(
                    id: event.id,
                    timestamp: event.timestamp,
                    kindRaw: event.kind.rawValue,
                    title: event.title,
                    detail: event.detail,
                    source: event.source
                )
            )
        }
        try? context.save()
    }
}
