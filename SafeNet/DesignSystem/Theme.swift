import SwiftUI

enum LiquidGlassTheme {
    static let cornerRadiusLarge: CGFloat = 28
    static let cornerRadiusMedium: CGFloat = 20
    static let cornerRadiusSmall: CGFloat = 14
    static let horizontalPadding: CGFloat = 18

    static let smoothSpring: Animation = .spring(response: 0.42, dampingFraction: 0.82)
    static let snappySpring: Animation = .spring(response: 0.30, dampingFraction: 0.76)

    static func primaryAccent(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color(red: 0.38, green: 0.71, blue: 1.0)
            : Color(red: 0.04, green: 0.48, blue: 0.96)
    }

    static func successAccent(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color(red: 0.25, green: 0.86, blue: 0.56)
            : Color(red: 0.08, green: 0.66, blue: 0.40)
    }

    static func warningAccent(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color(red: 1.0, green: 0.72, blue: 0.28)
            : Color(red: 0.85, green: 0.49, blue: 0.0)
    }

    static func dangerAccent(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color(red: 1.0, green: 0.39, blue: 0.38)
            : Color(red: 0.86, green: 0.16, blue: 0.20)
    }

    static func primaryText(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color(red: 0.96, green: 0.97, blue: 0.99)
            : Color(red: 0.08, green: 0.10, blue: 0.15)
    }

    static func secondaryText(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color(red: 0.68, green: 0.73, blue: 0.82)
            : Color(red: 0.36, green: 0.41, blue: 0.50)
    }

    static func glassTint(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.08)
            : Color.white.opacity(0.56)
    }

    static func borderGradient(for colorScheme: ColorScheme) -> LinearGradient {
        if colorScheme == .dark {
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.32),
                    Color.white.opacity(0.08),
                    Color.white.opacity(0.16)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [
                    Color.white.opacity(0.95),
                    Color.white.opacity(0.38),
                    Color(red: 0.72, green: 0.84, blue: 0.98).opacity(0.45)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    static func ambientGradient(for colorScheme: ColorScheme, state: ProtectionState) -> some View {
        let accent: Color = switch state {
        case .protected: primaryAccent(for: colorScheme)
        case .authorizing: warningAccent(for: colorScheme)
        case .degraded, .permissionRequired: warningAccent(for: colorScheme)
        case .inactive: Color(red: 0.45, green: 0.56, blue: 0.72)
        }

        return ZStack {
            if colorScheme == .dark {
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.07, blue: 0.11),
                        Color(red: 0.07, green: 0.10, blue: 0.16),
                        Color(red: 0.04, green: 0.05, blue: 0.09)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.97, green: 0.985, blue: 1.0),
                        Color(red: 0.92, green: 0.955, blue: 0.995),
                        Color(red: 0.96, green: 0.975, blue: 0.995)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }

            Circle()
                .fill(accent.opacity(colorScheme == .dark ? 0.16 : 0.14))
                .frame(width: 340, height: 340)
                .blur(radius: 75)
                .offset(x: -110, y: -230)

            Circle()
                .fill(Color.cyan.opacity(colorScheme == .dark ? 0.10 : 0.12))
                .frame(width: 280, height: 280)
                .blur(radius: 70)
                .offset(x: 130, y: 80)
        }
        .ignoresSafeArea()
    }
}
