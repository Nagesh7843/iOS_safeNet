import Foundation
import ManagedSettings

@objc(SafeNetShieldActionExtension)
final class SafeNetShieldActionExtension: ShieldActionDelegate {
    private let groupStore = AppGroupStore()

    override func handle(
        action: ShieldAction,
        for application: ApplicationToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        logShieldEvent(target: "Restricted App", action: action)
        completionHandler(.close)
    }

    override func handle(
        action: ShieldAction,
        for webDomain: WebDomainToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        logShieldEvent(target: "Restricted Website", action: action)
        completionHandler(.close)
    }

    override func handle(
        action: ShieldAction,
        for category: ActivityCategoryToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        logShieldEvent(target: "Restricted Category", action: action)
        completionHandler(.close)
    }

    private func logShieldEvent(target: String, action: ShieldAction) {
        let label = action == .primaryButtonPressed ? "Returned safely" : "Dismissed shield"
        groupStore.appendExtensionEvent(
            ActivityEventRecord(
                kind: .shieldInteraction,
                title: "Shield Triggered: \(target)",
                detail: "\(label) via ManagedSettings Shield.",
                source: "ShieldActionExtension"
            )
        )
    }
}
