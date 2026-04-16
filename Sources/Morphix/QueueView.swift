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
                SectionHeader("Queue", subtitle: queueSubtitle) {
                    HStack(spacing: Spacing.s) {
                        if state.queueRecords.contains(where: { !$0.isTerminal }) {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Button {
                            Task { await state.clearCompleted() }
                        } label: {
                            Label("Clear finished", systemImage: "trash")
                        }
                        .buttonStyle(.bordered)
                        .disabled(!state.hasFinishedJobs)
                    }
                }

                if state.queueRecords.isEmpty {
                    EmptyState(
                        symbol: "tray",
                        title: "No jobs yet",
                        message: "Start a conversion from the Convert tab. Running jobs show live progress; finished ones land here until you clear them."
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
            .frame(maxWidth: 980, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
        }
    }

    private var queueSubtitle: String {
        let running = state.queueRecords.filter {
            if case .running = $0.state { return true }
            return false
        }.count
        let queued = state.queueRecords.filter {
            if case .queued = $0.state { return true }
            return false
        }.count
        let total = state.queueRecords.count
        if running > 0 { return "\(running) running · \(queued) queued · \(total) total" }
        return "\(total) job\(total == 1 ? "" : "s")"
    }
}

private struct JobRow: View {
    @EnvironmentObject private var state: AppState
    let record: JobRecord
    @State private var logExpanded = false

    var body: some View {
        PanelCard(padding: Spacing.l, cornerRadius: Radius.medium, style: .card) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                HStack(spacing: Spacing.m) {
                    ZStack {
                        RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                            .fill(Palette.familyTint(record.job.source.familyKey).opacity(0.15))
                        Image(systemName: record.job.source.symbolName)
                            .foregroundStyle(Palette.familyTint(record.job.source.familyKey))
                    }
                    .frame(width: 32, height: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(record.job.source.displayName)
                            .font(Typography.bodyStrong)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        HStack(spacing: Spacing.xs) {
                            Text("→ \(record.job.target.displayName)")
                                .font(Typography.caption)
                                .foregroundStyle(.secondary)
                            if let eta = etaText {
                                Text("·")
                                    .font(Typography.caption)
                                    .foregroundStyle(.tertiary)
                                Text(eta)
                                    .font(Typography.caption)
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                        }
                    }

                    Spacer()

                    ProgressPill(status: statusPillStatus(record), detail: detailText(record))
                }

                if case .failed(let err) = record.state {
                    Banner(
                        .error,
                        title: "Conversion failed",
                        message: err.message,
                        action: (label: "Copy", handler: { copyToPasteboard(err.message) })
                    )
                }

                if record.logLines.count > 0 {
                    Button {
                        withAnimation(Motion.gentle) { logExpanded.toggle() }
                    } label: {
                        HStack(spacing: Spacing.xs) {
                            Image(systemName: logExpanded ? "chevron.down" : "chevron.right")
                                .font(.system(size: 9, weight: .bold))
                            Text("\(record.logLines.count) log line\(record.logLines.count == 1 ? "" : "s")")
                                .font(Typography.caption)
                        }
                        .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)

                    if logExpanded {
                        logDrawer
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }

                HStack(spacing: Spacing.s) {
                    Spacer()
                    actionButtons
                }
            }
        }
        .animation(Motion.snap, value: logExpanded)
    }

    private var logDrawer: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(record.logLines.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(Typography.mono)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(Spacing.s)
        }
        .frame(maxHeight: 180)
        .surface(.chip, cornerRadius: Radius.small)
    }

    @ViewBuilder
    private var actionButtons: some View {
        switch record.state {
        case .queued:
            Button("Cancel") { Task { await state.cancel(id: record.id) } }
                .buttonStyle(.bordered)
                .controlSize(.small)

        case .running:
            Button("Cancel") { Task { await state.cancel(id: record.id) } }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .keyboardShortcut(".", modifiers: [.command])

        case .completed(let result):
            if let first = result.outputs.first {
                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([first])
                } label: {
                    Label("Reveal", systemImage: "folder")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    NSWorkspace.shared.open(first)
                } label: {
                    Label("Open", systemImage: "arrow.up.right.square")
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
            .buttonStyle(.borderedProminent)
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

    // MARK: - formatters

    private func statusPillStatus(_ record: JobRecord) -> ProgressPill.Status {
        switch record.state {
        case .queued:           return .queued
        case .running(let p):   return .running(p)
        case .completed:        return .completed
        case .failed:           return .failed
        case .cancelled:        return .cancelled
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

    /// Rough linear extrapolation of remaining time based on progress-to-elapsed.
    private var etaText: String? {
        guard case .running(let progress) = record.state,
              progress > 0.01,
              let elapsed = record.elapsed,
              elapsed > 0.5 else { return nil }
        let total = elapsed / progress
        let remaining = max(0, total - elapsed)
        if remaining < 1 { return "< 1s left" }
        if remaining < 60 { return String(format: "%.0fs left", remaining) }
        let minutes = remaining / 60
        if minutes < 60 { return String(format: "%.1fm left", minutes) }
        return String(format: "%.1fh left", minutes / 60)
    }

    private func copyToPasteboard(_ str: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(str, forType: .string)
        state.toasts.info("Copied to clipboard")
    }
}
