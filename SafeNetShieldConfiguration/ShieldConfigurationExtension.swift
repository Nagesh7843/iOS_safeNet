import ManagedSettings
import ManagedSettingsUI
import UIKit

@objc(SafeNetShieldConfigurationExtension)
final class SafeNetShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeGlassShieldConfiguration(
            targetName: application.localizedDisplayName ?? "This App",
            detail: "Access is restricted by SafeNet Screen Time rules."
        )
    }

    override func configuration(
        shielding application: Application,
        in category: ActivityCategory
    ) -> ShieldConfiguration {
        let catName = category.localizedDisplayName ?? "Restricted Category"
        return makeGlassShieldConfiguration(
            targetName: application.localizedDisplayName ?? "This App",
            detail: "Blocked under your \(catName) protection rule."
        )
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeGlassShieldConfiguration(
            targetName: webDomain.domain ?? "Restricted Website",
            detail: "This domain is blocked by SafeNet Web Filtering."
        )
    }

    override func configuration(
        shielding webDomain: WebDomain,
        in category: ActivityCategory
    ) -> ShieldConfiguration {
        let catName = category.localizedDisplayName ?? "Content Policy"
        return makeGlassShieldConfiguration(
            targetName: webDomain.domain ?? "Restricted Website",
            detail: "Blocked under SafeNet \(catName) protection."
        )
    }

    private func makeGlassShieldConfiguration(targetName: String, detail: String) -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterial,
            backgroundColor: UIColor.systemBackground.withAlphaComponent(0.55),
            icon: UIImage(systemName: "checkmark.shield.fill"),
            title: ShieldConfiguration.Label(
                text: "\(targetName) Blocked",
                color: .label
            ),
            subtitle: ShieldConfiguration.Label(
                text: detail,
                color: .secondaryLabel
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: "Return Safely",
                color: .white
            ),
            primaryButtonBackgroundColor: .systemBlue
        )
    }
}
