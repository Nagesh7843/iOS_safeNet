import Foundation
import SwiftUI

@MainActor
@Observable
final class SettingsViewModel {
    private let coordinator: AppCoordinator

    var isDiagnosticsPresented: Bool = false
    var dnsStatusMessage: String?

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
    }

    var isPinConfigured: Bool {
        coordinator.pinService.isPinConfigured
    }

    var canUseBiometrics: Bool {
        coordinator.pinService.canUseBiometrics
    }

    var isBiometricUnlockEnabled: Bool {
        get { coordinator.groupStore.biometricUnlockEnabled }
        set { coordinator.groupStore.biometricUnlockEnabled = newValue }
    }

    var upstreamDnsOption: UpstreamDnsOption {
        get { coordinator.groupStore.upstreamDnsOption }
        set { coordinator.groupStore.upstreamDnsOption = newValue }
    }

    var appearancePreference: AppearancePreference {
        get { coordinator.groupStore.appearancePreference }
        set { coordinator.groupStore.appearancePreference = newValue }
    }

    var colorSchemeOverride: ColorScheme? {
        switch appearancePreference {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    func openPinSetup() {
        coordinator.requestSensitiveAction(.manageSecurityPin)
    }

    func installEncryptedDnsProfile() async {
        _ = await coordinator.networkFilter.configureEncryptedDnsProfile(upstream: upstreamDnsOption)
        dnsStatusMessage = coordinator.networkFilter.statusDetail
    }
}
