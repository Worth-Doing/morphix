import SwiftUI
import AppCore
import DesignSystem

@main
struct MorphixApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup("Morphix") {
            MainWindow()
                .environmentObject(state)
                .frame(minWidth: 1040, minHeight: 680)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .commands {
            // Suppress File → New; we don't have documents.
            CommandGroup(replacing: .newItem) {}

            // File menu
            CommandGroup(after: .appInfo) {
                Button("Open Files…") {
                    OpenFiles.pick { urls in
                        Task { @MainActor in state.addFiles(urls) }
                    }
                }
                .keyboardShortcut("o", modifiers: [.command])

                Button("Open Folder…") {
                    OpenFiles.pickDirectory { url in
                        Task { @MainActor in state.addFolder(url) }
                    }
                }
                .keyboardShortcut("o", modifiers: [.command, .shift])

                Divider()

                Button("Clear Sources") {
                    Task { @MainActor in state.clearSources() }
                }
                .keyboardShortcut(.delete, modifiers: [.command, .shift])
                .disabled(state.currentSources.isEmpty)
            }

            // View menu — tab switching via ⌘1–⌘5
            CommandGroup(before: .sidebar) {
                ForEach(Array(AppTab.allCases.enumerated()), id: \.offset) { index, tab in
                    Button(tab.title) { state.tab = tab }
                        .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: [.command])
                }
                Divider()
            }

            // Conversion menu — contextual actions
            CommandMenu("Convert") {
                Button("Start Conversion") {
                    Task { await state.startConversion() }
                }
                .keyboardShortcut(.return, modifiers: [.command])
                .disabled(state.selectedTarget == nil || state.currentSources.isEmpty)

                Divider()

                Button("Retry Selected Job") {
                    Task { await state.retrySelected() }
                }
                .keyboardShortcut("r", modifiers: [.command])
                .disabled(!state.canRetryAny)

                Button("Remove Finished") {
                    Task { await state.clearCompleted() }
                }
                .keyboardShortcut("k", modifiers: [.command, .shift])
                .disabled(!state.hasFinishedJobs)

                Divider()

                Button("Dismiss All Notifications") {
                    state.toasts.dismissAll()
                }
                .disabled(state.toasts.toasts.isEmpty)
            }
        }

        // Expose app settings through Settings scene (reachable via ⌘,)
        Settings {
            SettingsView()
                .environmentObject(state)
                .frame(minWidth: 520, idealWidth: 620, minHeight: 480)
        }
    }
}

enum OpenFiles {
    @MainActor
    static func pick(onPick: @escaping ([URL]) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.prompt = "Add"
        panel.message = "Select files to convert"
        if panel.runModal() == .OK {
            onPick(panel.urls)
        }
    }

    @MainActor
    static func pickDirectory(onPick: @escaping (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Choose"
        if panel.runModal() == .OK, let url = panel.url {
            onPick(url)
        }
    }
}
