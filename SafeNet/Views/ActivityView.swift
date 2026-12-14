import SwiftData
import SwiftUI

struct ActivityView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ActivityEventEntity.timestamp, order: .reverse)
    private var events: [ActivityEventEntity]

    @Bindable var viewModel: ActivityViewModel

    private var filteredEvents: [ActivityEventEntity] {
        guard let filter = viewModel.selectedFilter else { return events }
        return events.filter { $0.kindRaw == filter.rawValue }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Activity")
                            .font(.largeTitle.weight(.bold))
                            .foregroundStyle(LiquidGlassTheme.primaryText(for: colorScheme))
                        Text("Recorded protection events & schedule logs")
                            .font(.subheadline)
                            .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                    }
                    Spacer()
                    Button {
                        viewModel.refreshExtensionEvents(context: modelContext)
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                            .padding(10)
                            .background(Material.ultraThinMaterial, in: Circle())
                    }
                }

                filterBar

                if filteredEvents.isEmpty {
                    LiquidGlassCard {
                        VStack(spacing: 10) {
                            Image(systemName: "waveform.path.ecg")
                                .font(.title)
                                .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                            Text("No Recorded Activity Yet")
                                .font(.headline)
                            Text("Events from activation, DeviceActivity schedules, shield actions, and optional DNS blocks appear here.")
                                .font(.caption)
                                .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                } else {
                    LiquidGlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Timeline (\(filteredEvents.count))")
                                    .font(.headline)
                                Spacer()
                                Button("Clear", role: .destructive) {
                                    viewModel.clearHistory(context: modelContext)
                                }
                                .font(.caption.weight(.semibold))
                            }

                            ForEach(filteredEvents) { event in
                                let kind = ActivityEventKind(rawValue: event.kindRaw) ?? .protectionActivated
                                GlassSettingsRow(
                                    title: event.title,
                                    subtitle: "\(event.detail) • \(event.source)",
                                    systemImage: kind.systemImage
                                ) {
                                    Text(event.timestamp, style: .time)
                                        .font(.caption2)
                                        .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                                }

                                if event.id != filteredEvents.last?.id {
                                    Divider().opacity(0.25)
                                }
                            }
                        }
                    }
                }

                Spacer(minLength: 92)
            }
            .padding(.horizontal, LiquidGlassTheme.horizontalPadding)
            .padding(.top, 12)
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "All", kind: nil)
                ForEach(ActivityEventKind.allCases, id: \.self) { kind in
                    filterChip(title: kind.rawValue, kind: kind)
                }
            }
        }
    }

    private func filterChip(title: String, kind: ActivityEventKind?) -> some View {
        let selected = viewModel.selectedFilter == kind
        return Button {
            withAnimation(LiquidGlassTheme.snappySpring) {
                viewModel.selectedFilter = kind
            }
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(
                    selected
                        ? .white
                        : LiquidGlassTheme.primaryText(for: colorScheme)
                )
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            selected
                                ? AnyShapeStyle(LiquidGlassTheme.primaryAccent(for: colorScheme))
                                : AnyShapeStyle(Material.ultraThinMaterial)
                        )
                }
        }
        .buttonStyle(.plain)
    }
}
