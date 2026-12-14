import SwiftUI

struct LiquidGlassCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme

    let cornerRadius: CGFloat
    let padding: CGFloat
    let tint: Color?
    @ViewBuilder let content: Content

    init(
        cornerRadius: CGFloat = LiquidGlassTheme.cornerRadiusMedium,
        padding: CGFloat = 18,
        tint: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        content
            .padding(padding)
            .background {
                ZStack {
                    shape
                        .fill(Material.ultraThinMaterial)

                    shape
                        .fill(tint ?? LiquidGlassTheme.glassTint(for: colorScheme))

                    // Subtle top specular sheen for Apple Liquid Glass depth
                    shape
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(colorScheme == .dark ? 0.12 : 0.45),
                                    Color.white.opacity(0.0)
                                ],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                }
            }
            .overlay {
                shape
                    .strokeBorder(LiquidGlassTheme.borderGradient(for: colorScheme), lineWidth: 1.0)
            }
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.34 : 0.06),
                radius: 18,
                x: 0,
                y: 8
            )
    }
}
