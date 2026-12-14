import SwiftUI

struct LiquidGlassTabBar: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var selectedTab: MainTab
    @Namespace private var pillNamespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(MainTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    withAnimation(LiquidGlassTheme.smoothSpring) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 16, weight: isSelected ? .semibold : .regular))
                            .symbolVariant(isSelected ? .fill : .none)
                        Text(tab.rawValue)
                            .font(.system(size: 10, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(
                        isSelected
                            ? LiquidGlassTheme.primaryAccent(for: colorScheme)
                            : LiquidGlassTheme.secondaryText(for: colorScheme)
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background {
                        if isSelected {
                            Capsule(style: .continuous)
                                .fill(LiquidGlassTheme.primaryAccent(for: colorScheme).opacity(colorScheme == .dark ? 0.22 : 0.14))
                                .overlay {
                                    Capsule(style: .continuous)
                                        .strokeBorder(Color.white.opacity(colorScheme == .dark ? 0.22 : 0.65), lineWidth: 0.75)
                                }
                                .matchedGeometryEffect(id: "liquidTabSelection", in: pillNamespace)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("tab_\(tab.rawValue.lowercased())")
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background {
            ZStack {
                Capsule(style: .continuous)
                    .fill(Material.ultraThinMaterial)
                Capsule(style: .continuous)
                    .fill(colorScheme == .dark ? Color.white.opacity(0.06) : Color.white.opacity(0.62))
            }
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(LiquidGlassTheme.borderGradient(for: colorScheme), lineWidth: 1)
        }
        .shadow(
            color: Color.black.opacity(colorScheme == .dark ? 0.42 : 0.10),
            radius: 20,
            x: 0,
            y: 10
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
}
