import SwiftUI

struct LiquidGlassSheet<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    let title: String
    let subtitle: String?
    @ViewBuilder let content: Content

    init(
        title: String,
        subtitle: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LiquidGlassTheme.ambientGradient(for: colorScheme, state: .protected)
                ScrollView {
                    VStack(spacing: 16) {
                        if let subtitle {
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        content
                    }
                    .padding(LiquidGlassTheme.horizontalPadding)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                            .padding(8)
                            .background(Material.ultraThinMaterial, in: Circle())
                    }
                }
            }
        }
        .presentationBackground(.ultraThinMaterial)
        .presentationCornerRadius(32)
    }
}
