import SwiftData
import SwiftUI

struct BlocklistsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\DomainRuleEntity.isBuiltIn), SortDescriptor(\DomainRuleEntity.domain)])
    private var rules: [DomainRuleEntity]

    @Query(sort: \AllowlistEntryEntity.domain)
    private var allowlist: [AllowlistEntryEntity]

    @Bindable var viewModel: BlocklistsViewModel
    @State private var segment: Segment = .blocklist

    enum Segment: String, CaseIterable, Identifiable {
        case blocklist = "Blocklist"
        case allowlist = "Allowlist"
        var id: String { rawValue }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Blocklists")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(LiquidGlassTheme.primaryText(for: colorScheme))
                    Text("Explicit domains & allowlist exceptions (Apple enforces up to \(DomainPolicyEngine.maxManagedSettingsWebDomains) WebDomains)")
                        .font(.caption)
                        .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Picker("List Mode", selection: $segment) {
                    ForEach(Segment.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                if let error = viewModel.validationError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(LiquidGlassTheme.dangerAccent(for: colorScheme))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if segment == .blocklist {
                    addBlockRuleCard
                    blockRulesListCard
                } else {
                    addAllowlistCard
                    allowlistListCard
                }

                Spacer(minLength: 92)
            }
            .padding(.horizontal, LiquidGlassTheme.horizontalPadding)
            .padding(.top, 12)
        }
    }

    private var addBlockRuleCard: some View {
        LiquidGlassCard {
            VStack(spacing: 12) {
                TextField("Domain to block (e.g. example.com)", text: $viewModel.newDomainInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.06)))

                Picker("Category", selection: $viewModel.newDomainCategory) {
                    ForEach(BlockCategory.allCases) { category in
                        Text(category.rawValue).tag(category)
                    }
                }
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity, alignment: .leading)

                LiquidGlassButton("Add to Blocklist", systemImage: "plus.circle.fill") {
                    viewModel.addBlockedDomain(context: modelContext)
                }
            }
        }
    }

    private var blockRulesListCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Configured Domains (\(rules.count))")
                    .font(.headline)

                ForEach(rules) { rule in
                    HStack {
                        Toggle(
                            isOn: Binding(
                                get: { rule.isEnabled },
                                set: { viewModel.toggleRule(rule, enabled: $0, context: modelContext) }
                            )
                        ) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(rule.domain)
                                    .font(.subheadline.weight(.medium))
                                Text("\(rule.categoryRaw)\(rule.isBuiltIn ? " • Baseline" : " • Custom")")
                                    .font(.caption2)
                                    .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                            }
                        }
                        .tint(LiquidGlassTheme.primaryAccent(for: colorScheme))

                        if !rule.isBuiltIn {
                            Button(role: .destructive) {
                                viewModel.deleteRule(rule, context: modelContext)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(LiquidGlassTheme.dangerAccent(for: colorScheme))
                            }
                            .padding(.leading, 6)
                        }
                    }
                    if rule.id != rules.last?.id {
                        Divider().opacity(0.25)
                    }
                }
            }
        }
    }

    private var addAllowlistCard: some View {
        LiquidGlassCard {
            VStack(spacing: 12) {
                TextField("Trusted domain (e.g. wikipedia.org)", text: $viewModel.newAllowlistInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.06)))

                TextField("Optional note", text: $viewModel.newAllowlistNote)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.06)))

                LiquidGlassButton("Add to Allowlist", systemImage: "checkmark.circle.fill") {
                    viewModel.addAllowlistDomain(context: modelContext)
                }
            }
        }
    }

    private var allowlistListCard: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Allowed Domains (\(allowlist.count))")
                    .font(.headline)

                ForEach(allowlist) { entry in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.domain)
                                .font(.subheadline.weight(.medium))
                            if !entry.note.isEmpty {
                                Text(entry.note)
                                    .font(.caption2)
                                    .foregroundStyle(LiquidGlassTheme.secondaryText(for: colorScheme))
                            }
                        }
                        Spacer()
                        Button(role: .destructive) {
                            viewModel.deleteAllowlistEntry(entry, context: modelContext)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(LiquidGlassTheme.dangerAccent(for: colorScheme))
                        }
                    }
                    if entry.id != allowlist.last?.id {
                        Divider().opacity(0.25)
                    }
                }
            }
        }
    }
}
