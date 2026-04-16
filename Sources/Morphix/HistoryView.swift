import SwiftUI
import AppKit
import AppCore
import DesignSystem
import PersistenceStores
import ConversionDomain

struct HistoryView: View {
    @EnvironmentObject private var state: AppState
    @State private var query = ""
    @State private var outcomeFilter: OutcomeFilter = .all
    @State private var familyFilter: FamilyFilter = .all

    private enum OutcomeFilter: String, CaseIterable, Identifiable {
        case all, succeeded, failed
        var id: String { rawValue }
        var label: String {
            switch self {
            case .all:        return "All outcomes"
            case .succeeded:  return "Succeeded"
            case .failed:     return "Failed"
            }
        }
    }

    private enum FamilyFilter: String, CaseIterable, Identifiable {
        case all, document, image, audio, video, archive, subtitle, data
        var id: String { rawValue }
        var label: String {
            rawValue.prefix(1).uppercased() + rawValue.dropFirst()
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                SectionHeader("History", subtitle: "\(state.historyItems.count) conversion\(state.historyItems.count == 1 ? "" : "s")") {
                    if !state.historyItems.isEmpty {
                        Button(role: .destructive) {
                            Task { await state.clearHistory() }
                        } label: {
                            Label("Clear all", systemImage: "trash")
                        }
                        .buttonStyle(.bordered)
                    }
                }

                if !state.historyItems.isEmpty {
                    filterBar
                }

                let visible = filteredItems

                if state.historyItems.isEmpty {
                    EmptyState(
                        symbol: "clock",
                        title: "No history yet",
                        message: "Completed conversions will appear here with their output, duration, and status."
                    )
                } else if visible.isEmpty {
                    EmptyState(
                        symbol: "magnifyingglass",
                        title: "No matches",
                        message: "No history items match your filters."
                    )
                } else {
                    VStack(spacing: Spacing.s) {
                        ForEach(visible) { item in
                            HistoryRow(item: item)
                        }
                    }
                }
            }
            .padding(Spacing.xxl)
            .frame(maxWidth: 980, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
        }
    }

    private var filterBar: some View {
        PanelCard(padding: Spacing.m, cornerRadius: Radius.medium, style: .card) {
            HStack(spacing: Spacing.m) {
                HStack(spacing: Spacing.xs) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search file name or format…", text: $query)
                        .textFieldStyle(.plain)
                }
                .frame(maxWidth: .infinity)

                Divider().frame(height: 18)

                Picker("", selection: $outcomeFilter) {
                    ForEach(OutcomeFilter.allCases) { o in
                        Text(o.label).tag(o)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 150)

                Picker("", selection: $familyFilter) {
                    ForEach(FamilyFilter.allCases) { f in
                        Text(f.label).tag(f)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 130)
            }
        }
    }

    private var filteredItems: [HistoryItem] {
        let lowerQuery = query.lowercased().trimmingCharacters(in: .whitespaces)
        return state.historyItems.filter { item in
            if outcomeFilter == .succeeded && !item.success { return false }
            if outcomeFilter == .failed && item.success { return false }
            if familyFilter != .all, item.target.family.rawValue != familyFilter.rawValue { return false }
            if lowerQuery.isEmpty { return true }
            return item.sourceDisplayName.lowercased().contains(lowerQuery)
                || item.target.displayName.lowercased().contains(lowerQuery)
                || item.sourceKindDescription.lowercased().contains(lowerQuery)
        }
    }
}

private struct HistoryRow: View {
    @EnvironmentObject private var state: AppState
    let item: HistoryItem
    @State private var hovering = false

    var body: some View {
        PanelCard(padding: Spacing.l, cornerRadius: Radius.medium, style: .card) {
            HStack(spacing: Spacing.m) {
                ZStack {
                    Circle()
                        .fill((item.success ? Palette.success : Palette.danger).opacity(0.15))
                        .frame(width: 28, height: 28)
                    Image(systemName: item.success ? "checkmark" : "exclamationmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(item.success ? Palette.success : Palette.danger)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.sourceDisplayName)
                        .font(Typography.bodyStrong)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    HStack(spacing: Spacing.xs) {
                        Text("\(item.sourceKindDescription) → \(item.target.displayName)")
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text(item.finishedAt, style: .relative)
                        if item.durationSeconds > 0 {
                            Text("·").foregroundStyle(.tertiary)
                            Text(String(format: "%.1fs", item.durationSeconds))
                                .monospacedDigit()
                        }
                    }
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                if !item.success, let err = item.errorMessage {
                    Text(err)
                        .font(Typography.caption)
                        .foregroundStyle(Palette.danger)
                        .lineLimit(2)
                        .frame(maxWidth: 260)
                }

                if item.success, let first = item.outputs.first {
                    Button {
                        NSWorkspace.shared.activateFileViewerSelecting([first])
                    } label: {
                        Label("Reveal", systemImage: "folder")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Button {
                    Task { await state.deleteHistory(id: item.id) }
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
                .controlSize(.small)
                .foregroundStyle(.secondary)
                .opacity(hovering ? 1 : 0.5)
            }
        }
        .onHover { hovering = $0 }
    }
}
