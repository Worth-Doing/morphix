import SwiftUI
import AppCore
import DesignSystem

struct MainWindow: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        NavigationSplitView {
            Sidebar(tab: $state.tab)
                .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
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
    @Binding var tab: AppTab

    var body: some View {
        List(selection: $tab) {
            Section {
                ForEach(AppTab.allCases) { t in
                    Label(t.title, systemImage: t.symbol)
                        .tag(t)
                }
            } header: {
                HStack(spacing: Spacing.s) {
                    Image(systemName: "wand.and.stars.inverse")
                        .foregroundStyle(Color.accentColor)
                    Text("Morphix")
                        .font(Typography.title2)
                }
                .padding(.vertical, Spacing.s)
                .textCase(nil)
            }
        }
        .listStyle(.sidebar)
    }
}
