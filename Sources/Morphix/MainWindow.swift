import SwiftUI
import AppCore
import DesignSystem

struct MainWindow: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        NavigationSplitView {
            Sidebar()
                .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 280)
        } detail: {
            Group {
                switch state.tab {
                case .home:     HomeView()
                case .queue:    QueueView()
                case .history:  HistoryView()
                case .presets:  PresetsView()
                case .settings: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.background)
            .overlay(alignment: .bottomTrailing) {
                ToastOverlay(center: state.toasts)
                    .frame(maxWidth: 460)
            }
        }
    }
}

/// Observes the ToastCenter and renders a DesignSystem.ToastStackView.
private struct ToastOverlay: View {
    @ObservedObject var center: ToastCenter

    var body: some View {
        ToastStackView(
            items: center.toasts.map { toast in
                ToastItem(
                    id: toast.id,
                    title: toast.title,
                    message: toast.message,
                    kind: map(toast.kind)
                )
            },
            onDismiss: { id in center.dismiss(id: id) }
        )
        .allowsHitTesting(!center.toasts.isEmpty)
    }

    private func map(_ kind: ToastCenter.Toast.Kind) -> ToastKind {
        switch kind {
        case .info:     return .info
        case .success:  return .success
        case .warning:  return .warning
        case .error:    return .error
        }
    }
}

struct Sidebar: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        List(selection: $state.tab) {
            Section {
                ForEach(AppTab.allCases) { t in
                    SidebarRow(
                        tab: t,
                        isSelected: state.tab == t,
                        badge: badge(for: t)
                    )
                    .tag(t)
                }
            } header: {
                brandHeader
            }

            Section("Shortcuts") {
                ShortcutRow(label: "Open files", keys: ["⌘", "O"])
                ShortcutRow(label: "Open folder", keys: ["⌘", "⇧", "O"])
                ShortcutRow(label: "Start conversion", keys: ["⌘", "↩"])
                ShortcutRow(label: "Retry failed job", keys: ["⌘", "R"])
                ShortcutRow(label: "Clear sources", keys: ["⌘", "⇧", "⌫"])
            }
        }
        .listStyle(.sidebar)
    }

    private func badge(for tab: AppTab) -> String? {
        switch tab {
        case .queue:
            let active = state.queueRecords.filter { !$0.isTerminal }.count
            return active > 0 ? "\(active)" : nil
        case .history:
            return state.historyItems.isEmpty ? nil : "\(state.historyItems.count)"
        case .presets:
            return state.presetList.isEmpty ? nil : "\(state.presetList.count)"
        default:
            return nil
        }
    }

    private var brandHeader: some View {
        HStack(spacing: Spacing.s) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.75)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "wand.and.stars.inverse")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 28, height: 28)
            .elevation(.low)

            Text("Morphix")
                .font(Typography.title2)
                .foregroundStyle(.primary)
        }
        .padding(.vertical, Spacing.s)
        .textCase(nil)
    }
}

private struct SidebarRow: View {
    let tab: AppTab
    let isSelected: Bool
    let badge: String?

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: tab.symbol)
                .frame(width: 18)
            Text(tab.title)
            Spacer(minLength: 0)
            if let badge {
                Text(badge)
                    .font(Typography.captionStrong)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(
                        Capsule().fill(Palette.panelElevated)
                    )
            }
        }
    }
}

private struct ShortcutRow: View {
    let label: String
    let keys: [String]

    var body: some View {
        HStack(spacing: Spacing.s) {
            Text(label)
                .font(Typography.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: Spacing.s)
            KeyCap(keys.first ?? "")
            ForEach(keys.dropFirst(), id: \.self) { key in
                KeyCap(key)
            }
        }
    }
}
