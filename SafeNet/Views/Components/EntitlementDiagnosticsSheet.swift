import SwiftUI

struct EntitlementDiagnosticsSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    let coordinator: AppCoordinator

    var body: some View {
        LiquidGlassSheet(
            title: "Apple Framework Capabilities",
            subtitle: "Live status reported directly by iOS frameworks and entitlements."
        ) {
            LiquidGlassCard {
                VStack(spacing: 12) {
                    GlassSettingsRow(
                        title: "FamilyControls",
                        subtitle: coordinator.familyControls.lastErrorMessage ?? "AuthorizationCenter.shared",
                        systemImage: "person.2.badge.key.fill"
                    ) {
                        badge(coordinator.familyControls.authState.displayLabel,
                              ok: coordinator.familyControls.authState == .approved)
                    }

                    Divider().opacity(0.25)

                    GlassSettingsRow(
                        title: "ManagedSettings",
                        subtitle: "Web AutoFilter & App Shield Store",
                        systemImage: "shield.lefthalf.filled"
                    ) {
                        badge(
                            coordinator.familyControls.authState == .approved
                                ? (coordinator.groupStore.isProtectionActive ? "Enforced" : "Standby")
                                : "Requires Screen Time",
                            ok: coordinator.groupStore.isProtectionActive && coordinator.familyControls.authState == .approved
                        )
                    }

                    Divider().opacity(0.25)

                    GlassSettingsRow(
                        title: "DeviceActivity Monitor",
                        subtitle: "Scheduled Risk Hours Extension",
                        systemImage: "clock.badge.checkmark.fill"
                    ) {
                        badge(coordinator.deviceActivity.isMonitoringSchedule ? "Scheduled" : "Idle",
                              ok: coordinator.deviceActivity.isMonitoringSchedule)
                    }

                    Divider().opacity(0.25)

                    GlassSettingsRow(
                        title: "NetworkExtension DNS Tunnel",
                        subtitle: coordinator.networkFilter.statusDetail,
                        systemImage: "network"
                    ) {
                        badge(coordinator.networkFilter.capabilityState.displayLabel,
                              ok: coordinator.networkFilter.capabilityState == .active)
                    }
                }
            }

            LiquidGlassCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("iOS Platform Boundaries")
                        .font(.subheadline.weight(.semibold))
                    Text("• ManagedSettings allows up to \(DomainPolicyEngine.maxManagedSettingsWebDomains) explicit WebDomain entries alongside Apple's built-in adult content AutoFilter.")
                    Text("• PacketTunnel & DNS Proxy profiles require Apple-approved NetworkExtension entitlements linked to your App ID.")
                    Text("• SafeNet never reads Safari browsing history or reports simulated protection status.")
                }
                .font(.caption)
                .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
            }
        }
    }

    private func badge(_ text: String, ok: Bool) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(
                ok ? LiquidGlassTheme.successAccent(for: colorScheme)
                   : LiquidGlassTheme.secondaryText(for: colorScheme)
            )
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill((ok ? LiquidGlassTheme.successAccent(for: colorScheme) : Color.gray).opacity(0.14))
            )
    }
}
