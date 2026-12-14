import FamilyControls
import Foundation
import ManagedSettings

public protocol ManagedSettingsApplying: Sendable {
    func applyProtection(
        policyEngine: DomainPolicyEngine,
        selectionData: Data?,
        denyAppRemoval: Bool,
        denyAppInstallation: Bool
    )
    func clearProtection()
}

/// Real `ManagedSettingsStore` bridge applying Apple web content filtering,
/// app/category shields, and parental lock restrictions.
final class ManagedSettingsService: ManagedSettingsApplying, @unchecked Sendable {
    private let store = ManagedSettingsStore()

    func applyProtection(
        policyEngine: DomainPolicyEngine,
        selectionData: Data?,
        denyAppRemoval: Bool,
        denyAppInstallation: Bool
    ) {
        let blockedDomains = policyEngine.managedSettingsWebDomainStrings().map { WebDomain(domain: $0) }
        let allowedDomains = policyEngine.managedSettingsAllowedDomainStrings().map { WebDomain(domain: $0) }

        if policyEngine.enabledCategories.contains(.adult) || !blockedDomains.isEmpty {
            store.webContent.blockedByFilter = .auto(
                Set(blockedDomains),
                except: Set(allowedDomains)
            )
        } else {
            store.webContent.blockedByFilter = nil
        }

        if let selectionData,
           let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: selectionData) {
            store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
            store.shield.applicationCategories = selection.categoryTokens.isEmpty
                ? nil
                : .specific(selection.categoryTokens)
            store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        } else {
            store.shield.applications = nil
            store.shield.applicationCategories = nil
            store.shield.webDomains = nil
        }

        store.application.denyAppRemoval = denyAppRemoval
        store.application.denyAppInstallation = denyAppInstallation
    }

    func clearProtection() {
        store.clearAllSettings()
    }
}
