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
                .frame(minWidth: 980, minHeight: 640)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandGroup(after: .appInfo) {
                Button("Open Files…") {
                    OpenFiles.pick { urls in
                        Task { @MainActor in state.addFiles(urls) }
                    }
                }
                .keyboardShortcut("o", modifiers: [.command])
            }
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
