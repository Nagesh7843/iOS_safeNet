import SwiftUI

struct SettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var viewModel: SettingsViewModel
    let coordinator: AppCoordinator

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Settings")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(LiquidGlassTheme.primaryText(for: colorScheme))
                    Text("Security credentials, DNS options & Apple entitlements")
                        .font(.subheadline)
                        .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                securityCard

                dnsCard

                appearanceCard

                diagnosticsCard

                Spacer(minLength: 92)
            }
            .padding(.horizontal, LiquidGlassTheme.horizontalPadding)
            .padding(.top, 12)
        }
        .sheet(isPresented: $viewModel.isDiagnosticsPresented) {
            EntitlementDiagnosticsSheet(coordinator: coordinator)
        }
    }

    private var securityCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Security & Access")
                    .font(.headline)

                GlassSettingsRow(
                    title: "Security PIN",
                    subtitle: viewModel.isPinConfigured ? "Configured in Keychain (SHA-256 salted)" : "Not configured",
                    systemImage: "lock.fill"
                ) {
                    Button(viewModel.isPinConfigured ? "Manage" : "Set PIN") {
                        viewModel.openPinSetup()
                    }
                    .font(.subheadline.weight(.semibold))
                }

                if viewModel.canUseBiometrics {
                    Divider().opacity(0.25)

                    Toggle(
                        isOn: Binding(
                            get: { viewModel.isBiometricUnlockEnabled },
                            set: { viewModel.isBiometricUnlockEnabled = $0 }
                        )
                    ) {
                        GlassSettingsRow(
                            title: "Face ID / Touch ID",
                            subtitle: "Use biometrics alongside PIN verification",
                            systemImage: "faceid"
                        )
                    }
                    .tint(LiquidGlassTheme.primaryAccent(for: colorScheme))
                }
            }
        }
    }

    private var dnsCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Encrypted Family DNS")
                    .font(.headline)

                Picker("Provider", selection: Binding(
                    get: { viewModel.upstreamDnsOption },
                    set: { viewModel.upstreamDnsOption = $0 }
                )) {
                    ForEach(UpstreamDnsOption.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)

                if let msg = viewModel.dnsStatusMessage {
                    Text(msg)
                        .font(.caption)
                        .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                }

                LiquidGlassButton("Save Encrypted DNS Profile", systemImage: "shield.checkerboard", kind: .secondary) {
                    Task {
                        await viewModel.installEncryptedDnsProfile()
                    }
                }
            }
        }
    }

    private var appearanceCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Appearance")
                    .font(.headline)

                Picker("Theme", selection: Binding(
                    get: { viewModel.appearancePreference },
                    set: { viewModel.appearancePreference = $0 }
                )) {
                    ForEach(AppearancePreference.allCases) { pref in
                        Text(pref.rawValue).tag(pref)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var diagnosticsCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                GlassSettingsRow(
                    title: "Apple Framework Status",
                    subtitle: "Inspect Screen Time, DeviceActivity & NetworkExtension capabilities",
                    systemImage: "checkmark.seal.fill"
                )

                LiquidGlassButton("Open Diagnostics", systemImage: "stethoscope", kind: .secondary) {
                    viewModel.isDiagnosticsPresented = true
                }
            }
        }
    }
}
