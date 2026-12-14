import FamilyControls
import SwiftUI

struct ProtectionView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var viewModel: ProtectionViewModel

    @State private var scheduleStart: Date = Date()
    @State private var scheduleEnd: Date = Date()
    @State private var scheduleEnabled: Bool = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header

                categoriesCard

                appRestrictionsCard

                parentalControlsCard

                scheduleCard

                networkFilterCard

                Spacer(minLength: 92)
            }
            .padding(.horizontal, LiquidGlassTheme.horizontalPadding)
            .padding(.top, 12)
        }
        .familyActivityPicker(
            isPresented: $viewModel.isActivityPickerPresented,
            selection: $viewModel.activitySelection
        )
        .onChange(of: viewModel.isActivityPickerPresented) { _, isPresented in
            if !isPresented {
                viewModel.saveActivitySelection(viewModel.activitySelection)
            }
        }
        .onAppear {
            syncSchedulePickers()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Protection")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(LiquidGlassTheme.primaryText(for: colorScheme))
            Text("Categories, App Shields, Parental Locks & Schedules")
                .font(.subheadline)
                .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var categoriesCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Content Filtering")
                    .font(.headline)

                ForEach(BlockCategory.allCases) { category in
                    Toggle(
                        isOn: Binding(
                            get: { viewModel.isCategoryEnabled(category) },
                            set: { viewModel.toggleCategory(category, enabled: $0) }
                        )
                    ) {
                        GlassSettingsRow(
                            title: category.rawValue,
                            subtitle: category.subtitle,
                            systemImage: category.systemImage
                        )
                    }
                    .tint(LiquidGlassTheme.primaryAccent(for: colorScheme))
                }
            }
        }
    }

    private var appRestrictionsCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                GlassSettingsRow(
                    title: "App & Website Shields",
                    subtitle: "\(viewModel.selectedAppsCount) apps • \(viewModel.selectedCategoriesCount) categories • \(viewModel.selectedDomainsCount) domains",
                    systemImage: "apps.iphone"
                )

                LiquidGlassButton("Choose Apps & Categories", systemImage: "slider.horizontal.3", kind: .secondary) {
                    viewModel.isActivityPickerPresented = true
                }
            }
        }
    }

    private var parentalControlsCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Tamper & Parental Controls")
                    .font(.headline)

                Toggle(
                    isOn: Binding(
                        get: { viewModel.denyAppRemoval },
                        set: { viewModel.setDenyAppRemoval($0) }
                    )
                ) {
                    GlassSettingsRow(
                        title: "Prevent App Removal",
                        subtitle: "Uses ManagedSettings denyAppRemoval when authorized",
                        systemImage: "lock.app.dashed"
                    )
                }
                .tint(LiquidGlassTheme.primaryAccent(for: colorScheme))

                Toggle(
                    isOn: Binding(
                        get: { viewModel.isStrictLockEnabled },
                        set: { viewModel.setStrictLock($0) }
                    )
                ) {
                    GlassSettingsRow(
                        title: "Strict Lock Mode",
                        subtitle: "Locks adult guard & enforces 10-minute deactivation cooldown",
                        systemImage: "lock.shield.fill"
                    )
                }
                .tint(LiquidGlassTheme.primaryAccent(for: colorScheme))

                LiquidGlassButton("Authorize Child Device (Family Sharing)", systemImage: "figure.and.child.holdinghands", kind: .secondary) {
                    Task {
                        await viewModel.requestChildParentalControl()
                    }
                }
            }
        }
    }

    private var scheduleCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Toggle(isOn: $scheduleEnabled) {
                    GlassSettingsRow(
                        title: "Scheduled Guard",
                        subtitle: "Uses DeviceActivityCenter interval enforcement",
                        systemImage: "moon.stars.fill"
                    )
                }
                .tint(LiquidGlassTheme.primaryAccent(for: colorScheme))
                .onChange(of: scheduleEnabled) { _, _ in
                    commitSchedule()
                }

                if scheduleEnabled {
                    DatePicker("Start Time", selection: $scheduleStart, displayedComponents: .hourAndMinute)
                        .onChange(of: scheduleStart) { _, _ in commitSchedule() }

                    DatePicker("End Time", selection: $scheduleEnd, displayedComponents: .hourAndMinute)
                        .onChange(of: scheduleEnd) { _, _ in commitSchedule() }
                }
            }
        }
    }

    private var networkFilterCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                GlassSettingsRow(
                    title: "Optional DNS Tunnel",
                    subtitle: viewModel.networkFilterDetail,
                    systemImage: "network"
                )

                LiquidGlassButton(
                    viewModel.networkFilterState == .active ? "Stop DNS Tunnel" : "Enable Local DNS Tunnel",
                    systemImage: viewModel.networkFilterState == .active ? "stop.circle.fill" : "play.circle.fill",
                    kind: .secondary
                ) {
                    Task {
                        await viewModel.togglePacketTunnel(enable: viewModel.networkFilterState != .active)
                    }
                }
            }
        }
    }

    private func syncSchedulePickers() {
        let policy = viewModel.schedulePolicy
        scheduleEnabled = policy.isEnabled
        scheduleStart = Calendar.current.date(from: DateComponents(hour: policy.startHour, minute: policy.startMinute)) ?? Date()
        scheduleEnd = Calendar.current.date(from: DateComponents(hour: policy.endHour, minute: policy.endMinute)) ?? Date()
    }

    private func commitSchedule() {
        let start = Calendar.current.dateComponents([.hour, .minute], from: scheduleStart)
        let end = Calendar.current.dateComponents([.hour, .minute], from: scheduleEnd)
        let policy = SchedulePolicy(
            isEnabled: scheduleEnabled,
            startHour: start.hour ?? 22,
            startMinute: start.minute ?? 0,
            endHour: end.hour ?? 7,
            endMinute: end.minute ?? 0,
            strictLockDuringWindow: true
        )
        viewModel.updateSchedule(policy)
    }
}
