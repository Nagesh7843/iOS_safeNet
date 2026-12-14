import SwiftUI

struct ShieldAnimation: View {
    @Environment(\.colorScheme) private var colorScheme
    let state: ProtectionState

    @State private var isBreathing = false

    var body: some View {
        let accent = statusColor

        ZStack {
            // Outer glass halo
            Circle()
                .fill(accent.opacity(state.isActive ? (colorScheme == .dark ? 0.22 : 0.16) : 0.10))
                .frame(width: 112, height: 112)
                .scaleEffect(state.isActive && isBreathing ? 1.07 : 0.96)
                .animation(
                    state.isActive
                        ? .easeInOut(duration: 2.6).repeatForever(autoreverses: true)
                        : .default,
                    value: isBreathing
                )

            // Inner frosted capsule sphere
            Circle()
                .fill(Material.ultraThinMaterial)
                .frame(width: 84, height: 84)
                .overlay {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(colorScheme == .dark ? 0.20 : 0.65),
                                    accent.opacity(0.10)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .overlay {
                    Circle()
                        .strokeBorder(Color.white.opacity(colorScheme == .dark ? 0.28 : 0.85), lineWidth: 1.2)
                }
                .shadow(color: accent.opacity(0.24), radius: 14, x: 0, y: 6)

            Image(systemName: symbolName)
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(accent)
                .contentTransition(.symbolEffect(.replace))
        }
        .onAppear {
            isBreathing = true
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Protection status shield: \(state.title)")
    }

    private var symbolName: String {
        switch state {
        case .protected: return "checkmark.shield.fill"
        case .authorizing: return "arrow.triangle.2.circlepath.circle.fill"
        case .degraded, .permissionRequired: return "exclamationmark.shield.fill"
        case .inactive: return "shield.slash.fill"
        }
    }

    private var statusColor: Color {
        switch state {
        case .protected:
            return LiquidGlassTheme.primaryAccent(for: colorScheme)
        case .authorizing, .degraded, .permissionRequired:
            return LiquidGlassTheme.warningAccent(for: colorScheme)
        case .inactive:
            return LiquidGlassTheme.secondaryText(for: colorScheme)
        }
    }
}
