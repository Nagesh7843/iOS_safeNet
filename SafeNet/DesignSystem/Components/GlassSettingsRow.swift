import SwiftUI

struct GlassSettingsRow<Trailing: View>: View {
    @Environment(\.colorScheme) private var colorScheme

    let title: String
    let subtitle: String?
    let systemImage: String?
    let accentColor: Color?
    @ViewBuilder let trailing: Trailing

    init(
        title: String,
        subtitle: String? = nil,
        systemImage: String? = nil,
        accentColor: Color? = nil,
        @ViewBuilder trailing: () -> Trailing = { EmptyView() }
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.accentColor = accentColor
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 12) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(accentColor ?? LiquidGlassTheme.primaryAccent(for: colorScheme))
                    .frame(width: 32, height: 32)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill((accentColor ?? LiquidGlassTheme.primaryAccent(for: colorScheme)).opacity(0.14))
                    )
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(LiquidGlassTheme.primaryText(for: colorScheme))
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                }
            }

            Spacer(minLength: 8)

            trailing
        }
        .padding(.vertical, 4)
    }
}
