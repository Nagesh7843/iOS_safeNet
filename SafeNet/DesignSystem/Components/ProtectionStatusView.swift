import SwiftUI

struct ProtectionStatusView: View {
    @Environment(\.colorScheme) private var colorScheme

    let state: ProtectionState
    let familyControlsAuth: FamilyControlsAuthState
    let networkFilterState: NetworkFilterCapabilityState
    let scheduleActive: Bool
    let strictLockEnabled: Bool
    let primaryActionTitle: String
    let isBusy: Bool
    let onPrimaryAction: () -> Void

    var body: some View {
        LiquidGlassCard(cornerRadius: LiquidGlassTheme.cornerRadiusLarge, padding: 22) {
            VStack(spacing: 18) {
                ShieldAnimation(state: state)

                VStack(spacing: 6) {
                    Text(headline)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(LiquidGlassTheme.primaryText(for: colorScheme))
                        .multilineTextAlignment(.center)

                    Text(subheadline)
                        .font(.subheadline)
                        .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                        .multilineTextAlignment(.center)
                }

                // Compact truthful status pills reflecting real iOS subsystem states
                HStack(spacing: 8) {
                    statusPill(
                        label: "Screen Time",
                        value: familyControlsAuth == .approved ? "Ready" : familyControlsAuth.displayLabel,
                        isHealthy: familyControlsAuth == .approved
                    )
                    statusPill(
                        label: "Web Filter",
                        value: state.isActive ? "Active" : "Off",
                        isHealthy: state.isActive
                    )
                    statusPill(
                        label: "DNS",
                        value: networkBadgeText,
                        isHealthy: networkFilterState == .active
                    )
                }

                if strictLockEnabled || scheduleActive {
                    HStack(spacing: 8) {
                        if strictLockEnabled {
                            Label("Strict Lock", systemImage: "lock.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(LiquidGlassTheme.primaryAccent(for: colorScheme))
                        }
                        if scheduleActive {
                            Label("Scheduled Guard", systemImage: "moon.stars.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(LiquidGlassTheme.primaryAccent(for: colorScheme))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .fill(LiquidGlassTheme.primaryAccent(for: colorScheme).opacity(0.12))
                    )
                }

                LiquidGlassButton(
                    primaryActionTitle,
                    systemImage: state.isActive ? "lock.open.fill" : "shield.fill",
                    kind: state.isActive ? .secondary : .primary,
                    isLoading: isBusy,
                    action: onPrimaryAction
                )
                .accessibilityIdentifier("primary_protection_button")
            }
        }
    }

    private var headline: String {
        switch state {
        case .protected:
            return "SafeNet Active"
        case .authorizing:
            return "Applying Rules"
        case .inactive:
            return "Protection Off"
        case .permissionRequired:
            return "Authorization Needed"
        case .degraded:
            return "Partial Protection"
        }
    }

    private var subheadline: String {
        switch state {
        case .protected:
            return "ManagedSettings web and app restrictions are active"
        case .authorizing:
            return "Syncing Screen Time policies and schedules"
        case .inactive:
            return "Tap Activate to apply Screen Time and content filters"
        case .permissionRequired:
            return "Grant Screen Time (Family Controls) access to enforce rules"
        case .degraded:
            return "Screen Time active; optional DNS tunnel requires entitlement"
        }
    }

    private var networkBadgeText: String {
        switch networkFilterState {
        case .active: return "Active"
        case .inactive: return "Off"
        case .requiresEntitlement: return "Apple NE"
        case .permissionDenied: return "Denied"
        case .unsupported: return "N/A"
        }
    }

    private func statusPill(label: String, value: String, isHealthy: Bool) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
            Text(value)
                .font(.caption.weight(.semibold))
                .foregroundStyle(
                    isHealthy
                        ? LiquidGlassTheme.successAccent(for: colorScheme)
                        : LiquidGlassTheme.primaryText(for: colorScheme)
                )
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 6)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(colorScheme == .dark ? Color.white.opacity(0.06) : Color.white.opacity(0.55))
        )
    }
}
