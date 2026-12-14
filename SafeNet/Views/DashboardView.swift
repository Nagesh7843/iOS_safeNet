import SwiftUI

struct DashboardView: View {
    @Environment(\.colorScheme) private var colorScheme
    let viewModel: DashboardViewModel
    let coordinator: AppCoordinator

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header

                ProtectionStatusView(
                    state: viewModel.protectionState,
                    familyControlsAuth: viewModel.familyControlsAuth,
                    networkFilterState: viewModel.networkFilterState,
                    scheduleActive: viewModel.isScheduleActive,
                    strictLockEnabled: viewModel.isStrictLockEnabled,
                    primaryActionTitle: viewModel.primaryActionTitle,
                    isBusy: viewModel.isBusy
                ) {
                    Task {
                        await viewModel.handlePrimaryAction()
                    }
                }

                if let errorMsg = coordinator.familyControls.lastErrorMessage,
                   viewModel.familyControlsAuth != .approved {
                    LiquidGlassCard(padding: 14) {
                        HStack(spacing: 10) {
                            Image(systemName: "info.circle.fill")
                                .foregroundStyle(LiquidGlassTheme.warningAccent(for: colorScheme))
                            Text(errorMsg)
                                .font(.caption)
                                .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                streakCard

                statsGrid

                Spacer(minLength: 92)
            }
            .padding(.horizontal, LiquidGlassTheme.horizontalPadding)
            .padding(.top, 12)
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("SafeNet")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(LiquidGlassTheme.primaryText(for: colorScheme))
                Text("iOS Privacy & Content Shield")
                    .font(.subheadline)
                    .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
            }
            Spacer()
        }
    }

    private var streakCard: some View {
        let streak = viewModel.streakMetrics
        return LiquidGlassCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("CLEAN STREAK")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(streak.currentDays)")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(LiquidGlassTheme.primaryText(for: colorScheme))
                        Text(streak.currentDays == 1 ? "day" : "days")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                        if streak.currentRemainderHours > 0 {
                            Text("+\(streak.currentRemainderHours)h")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(LiquidGlassTheme.primaryAccent(for: colorScheme))
                        }
                    }
                    Text("Longest streak: \(streak.longestStreakDays) days")
                        .font(.caption)
                        .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                }

                Spacer()

                Button {
                    viewModel.requestStreakReset()
                } label: {
                    Text("Reset")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(Color.primary.opacity(0.06)))
                }
            }
        }
    }

    private var statsGrid: some View {
        HStack(spacing: 12) {
            metricTile(
                title: "Categories",
                value: "\(viewModel.enabledCategoriesCount)/\(BlockCategory.allCases.count)",
                icon: "square.grid.2x2.fill"
            )
            metricTile(
                title: "Blocked Rules",
                value: "\(viewModel.activeRulesCount)",
                icon: "hand.raised.fill"
            )
            metricTile(
                title: "Allowlist",
                value: "\(viewModel.allowlistCount)",
                icon: "checkmark.circle.fill"
            )
        }
    }

    private func metricTile(title: String, value: String, icon: String) -> some View {
        LiquidGlassCard(cornerRadius: 18, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(LiquidGlassTheme.primaryAccent(for: colorScheme))
                Text(value)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(LiquidGlassTheme.primaryText(for: colorScheme))
                Text(title)
                    .font(.caption)
                    .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
