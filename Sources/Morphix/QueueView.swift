import SwiftUI
import AppKit
import AppCore
import DesignSystem
import ConversionDomain
import JobQueueEngine

struct QueueView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                SectionHeader("Queue", subtitle: "\(state.queueRecords.count) job\(state.queueRecords.count == 1 ? "" : "s")") {
                    Button {
                        Task { await state.clearCompleted() }
                    } label: {
                        Label("Clear finished", systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                }

                if state.queueRecords.isEmpty {
                    EmptyState(
                        symbol: "tray",
                        title: "No jobs yet",
                        message: "Start a conversion from the Convert tab to populate the queue."
                    )
                } else {
                    VStack(spacing: Spacing.m) {
                        ForEach(state.queueRecords) { record in
                            JobRow(record: record)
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

private struct JobRow: View {
    @EnvironmentObject private var state: AppState
    let record: JobRecord

    var body: some View {
        PanelCard(padding: Spacing.l, cornerRadius: Radius.medium) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                HStack(spacing: Spacing.m) {
                    Image(systemName: record.job.source.symbolName)
                        .frame(width: 22)
                        .foregroundStyle(Palette.familyTint(record.job.source.familyKey))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(record.job.source.displayName)
                            .font(Typography.bodyStrong)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text("→ \(record.job.target.displayName)")
                            .font(Typography.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    ProgressPill(status: statusPillStatus(record), detail: detailText(record))
                }

                if case .failed(let err) = record.state {
                    Text(err.message)
                        .font(Typography.caption)
                        .foregroundStyle(.red)
                        .lineLimit(3)
                }

                HStack(spacing: Spacing.s) {
                    Spacer()
                    actionButtons
                }
            }
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        switch record.state {
        case .queued, .running:
            Button("Cancel") { Task { await state.cancel(id: record.id) } }
                .buttonStyle(.bordered)
                .controlSize(.small)
        case .completed(let result):
            if let first = result.outputs.first {
                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([first])
                } label: {
                    Label("Reveal in Finder", systemImage: "folder")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            Button {
                Task { await state.remove(id: record.id) }
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        case .failed, .cancelled:
            Button {
                Task { await state.retry(id: record.id) }
            } label: {
                Label("Retry", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button {
                Task { await state.remove(id: record.id) }
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    private func statusPillStatus(_ record: JobRecord) -> ProgressPill.Status {
        switch record.state {
        case .queued:                return .queued
        case .running(let p):        return .running(p)
        case .completed:             return .completed
        case .failed:                return .failed
        case .cancelled:             return .cancelled
        }
    }

    private func detailText(_ record: JobRecord) -> String? {
        switch record.state {
        case .running:
            if let e = record.elapsed { return String(format: "%.1fs", e) }
            return nil
        case .completed(let result):
            return String(format: "%.2fs", result.durationSeconds)
        default:
            return nil
        }
    }
}
