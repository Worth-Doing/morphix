import SwiftUI
import AppKit
import AppCore
import DesignSystem
import PersistenceStores

struct HistoryView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                SectionHeader("History", subtitle: "\(state.historyItems.count) conversions") {
                    if !state.historyItems.isEmpty {
                        Button(role: .destructive) {
                            Task { await state.clearHistory() }
                        } label: {
                            Label("Clear all", systemImage: "trash")
                        }
                        .buttonStyle(.bordered)
                    }
                }

                if state.historyItems.isEmpty {
                    EmptyState(
                        symbol: "clock",
                        title: "No history yet",
                        message: "Completed conversions will appear here."
                    )
                } else {
                    VStack(spacing: Spacing.s) {
                        ForEach(state.historyItems) { item in
                            HistoryRow(item: item)
                        }
                    }
                }
            }
            .padding(Spacing.xxl)
            .frame(maxWidth: 960, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
        }
    }
}

private struct HistoryRow: View {
    @EnvironmentObject private var state: AppState
    let item: HistoryItem

    var body: some View {
        PanelCard(padding: Spacing.l, cornerRadius: Radius.medium) {
            HStack(spacing: Spacing.m) {
                Image(systemName: item.success ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(item.success ? .green : .red)
                    .font(.system(size: 16, weight: .semibold))

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.sourceDisplayName)
                        .font(Typography.bodyStrong)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    HStack(spacing: Spacing.xs) {
                        Text("\(item.sourceKindDescription) → \(item.target.displayName)")
                        Text("·")
                        Text(item.finishedAt, style: .relative)
                    }
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                if item.success, let first = item.outputs.first {
                    Button {
                        NSWorkspace.shared.activateFileViewerSelecting([first])
                    } label: {
                        Label("Reveal", systemImage: "folder")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                if let err = item.errorMessage, !item.success {
                    Text(err)
                        .font(Typography.caption)
                        .foregroundStyle(.red)
                        .lineLimit(2)
                        .frame(maxWidth: 260)
                }

                Button {
                    Task { await state.deleteHistory(id: item.id) }
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
                .controlSize(.small)
                .foregroundStyle(.secondary)
            }
        }
    }
}
