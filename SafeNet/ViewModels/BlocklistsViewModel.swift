import Foundation
import SwiftData

@MainActor
@Observable
final class BlocklistsViewModel {
    private let coordinator: AppCoordinator

    var newDomainInput: String = ""
    var newDomainCategory: BlockCategory = .adult
    var newAllowlistInput: String = ""
    var newAllowlistNote: String = ""
    var validationError: String?

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
    }

    func addBlockedDomain(context: ModelContext) {
        validationError = nil
        let normalized = DomainPolicyEngine.normalizeDomain(newDomainInput)
        guard DomainPolicyEngine.isValidHost(normalized) else {
            validationError = "Enter a valid domain such as example.com."
            return
        }

        let existing = (try? context.fetch(FetchDescriptor<DomainRuleEntity>())) ?? []
        if existing.contains(where: { $0.domain == normalized }) {
            validationError = "\(normalized) is already in your blocklist."
            return
        }

        let entity = DomainRuleEntity(
            domain: normalized,
            categoryRaw: newDomainCategory.rawValue,
            isEnabled: true,
            isBuiltIn: false
        )
        context.insert(entity)
        try? context.save()
        newDomainInput = ""

        coordinator.syncRulesToAppGroup(context: context)
        if coordinator.groupStore.isProtectionActive {
            coordinator.applyCurrentProtectionSettings()
        }
        coordinator.recordActivity(
            kind: .domainBlocked,
            title: "Added Blocked Domain",
            detail: "\(normalized) (\(newDomainCategory.rawValue))"
        )
    }

    func toggleRule(_ rule: DomainRuleEntity, enabled: Bool, context: ModelContext) {
        rule.isEnabled = enabled
        try? context.save()
        coordinator.syncRulesToAppGroup(context: context)
        if coordinator.groupStore.isProtectionActive {
            coordinator.applyCurrentProtectionSettings()
        }
    }

    func deleteRule(_ rule: DomainRuleEntity, context: ModelContext) {
        guard !rule.isBuiltIn else { return }
        context.delete(rule)
        try? context.save()
        coordinator.syncRulesToAppGroup(context: context)
        if coordinator.groupStore.isProtectionActive {
            coordinator.applyCurrentProtectionSettings()
        }
    }

    func addAllowlistDomain(context: ModelContext) {
        validationError = nil
        let normalized = DomainPolicyEngine.normalizeDomain(newAllowlistInput)
        guard DomainPolicyEngine.isValidHost(normalized) else {
            validationError = "Enter a valid allowlist domain such as wikipedia.org."
            return
        }

        let existing = (try? context.fetch(FetchDescriptor<AllowlistEntryEntity>())) ?? []
        if existing.contains(where: { $0.domain == normalized }) {
            validationError = "\(normalized) is already allowlisted."
            return
        }

        let entity = AllowlistEntryEntity(
            domain: normalized,
            note: newAllowlistNote.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        context.insert(entity)
        try? context.save()
        newAllowlistInput = ""
        newAllowlistNote = ""

        coordinator.syncRulesToAppGroup(context: context)
        if coordinator.groupStore.isProtectionActive {
            coordinator.applyCurrentProtectionSettings()
        }
    }

    func deleteAllowlistEntry(_ entry: AllowlistEntryEntity, context: ModelContext) {
        context.delete(entry)
        try? context.save()
        coordinator.syncRulesToAppGroup(context: context)
        if coordinator.groupStore.isProtectionActive {
            coordinator.applyCurrentProtectionSettings()
        }
    }
}
