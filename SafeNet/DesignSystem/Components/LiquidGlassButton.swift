import SwiftUI

enum LiquidGlassButtonStyleKind {
    case primary
    case secondary
    case destructive
}

struct LiquidGlassButton: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    let title: String
    let systemImage: String?
    let kind: LiquidGlassButtonStyleKind
    let isLoading: Bool
    let action: () -> Void

    init(
        _ title: String,
        systemImage: String? = nil,
        kind: LiquidGlassButtonStyleKind = .primary,
        isLoading: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.kind = kind
        self.isLoading = isLoading
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .tint(foregroundColor)
                        .scaleEffect(0.85)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.subheadline.weight(.semibold))
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(foregroundColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .background {
                Capsule(style: .continuous)
                    .fill(backgroundMaterial)
                    .overlay {
                        Capsule(style: .continuous)
                            .fill(fillOverlay)
                    }
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 1)
            }
            .shadow(
                color: shadowColor,
                radius: 12,
                x: 0,
                y: 6
            )
            .opacity(isEnabled ? 1.0 : 0.55)
        }
        .buttonStyle(LiquidScaleButtonStyle())
    }

    private var foregroundColor: Color {
        switch kind {
        case .primary:
            return .white
        case .secondary:
            return LiquidGlassTheme.primaryText(for: colorScheme)
        case .destructive:
            return LiquidGlassTheme.dangerAccent(for: colorScheme)
        }
    }

    private var backgroundMaterial: Material {
        switch kind {
        case .primary:
            return .thinMaterial
        case .secondary, .destructive:
            return .ultraThinMaterial
        }
    }

    private var fillOverlay: AnyShapeStyle {
        switch kind {
        case .primary:
            let base = LiquidGlassTheme.primaryAccent(for: colorScheme)
            return AnyShapeStyle(
                LinearGradient(
                    colors: [base.opacity(0.92), base.opacity(0.76)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        case .secondary:
            return AnyShapeStyle(LiquidGlassTheme.glassTint(for: colorScheme))
        case .destructive:
            return AnyShapeStyle(LiquidGlassTheme.dangerAccent(for: colorScheme).opacity(0.14))
        }
    }

    private var borderColor: Color {
        switch kind {
        case .primary:
            return Color.white.opacity(0.45)
        case .secondary:
            return Color.white.opacity(colorScheme == .dark ? 0.22 : 0.72)
        case .destructive:
            return LiquidGlassTheme.dangerAccent(for: colorScheme).opacity(0.35)
        }
    }

    private var shadowColor: Color {
        switch kind {
        case .primary:
            return LiquidGlassTheme.primaryAccent(for: colorScheme).opacity(0.24)
        case .secondary, .destructive:
            return Color.black.opacity(colorScheme == .dark ? 0.28 : 0.05)
        }
    }
}

private struct LiquidScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(LiquidGlassTheme.snappySpring, value: configuration.isPressed)
    }
}
