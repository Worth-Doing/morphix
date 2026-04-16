import SwiftUI
import AppCore
import DesignSystem
import ConversionDomain
import URLImportEngine

struct HomeView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                header

                if state.currentSources.isEmpty {
                    DropZone(
                        title: "Drop files to convert",
                        subtitle: "Photos, documents, or a URL",
                        symbol: "arrow.down.circle.fill",
                        onBrowse: {
                            OpenFiles.pick { urls in state.addFiles(urls) }
                        },
                        onDrop: { urls in state.addFiles(urls) }
                    )

                    URLInputPanel()
                    PresetsRow()
                } else {
                    ComposerView()
                }
            }
            .padding(Spacing.xxl)
            .frame(maxWidth: 960, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Convert anything")
                .font(Typography.display)
            Text("Drop files, paste a URL, or pick a preset to get started.")
                .font(Typography.body)
                .foregroundStyle(.secondary)
        }
    }
}

private struct URLInputPanel: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: Spacing.m) {
                Label("Paste a URL", systemImage: "link")
                    .font(Typography.bodyStrong)
                    .foregroundStyle(.secondary)

                HStack(spacing: Spacing.s) {
                    TextField("https://example.com/article or direct media URL", text: $state.urlInput)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { Task { await state.importURL() } }

                    Button {
                        Task { await state.importURL() }
                    } label: {
                        Label("Import", systemImage: "arrow.down.to.line")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(state.urlInput.isEmpty || isBusy)
                }

                if let footnote = footnote {
                    Text(footnote)
                        .font(Typography.caption)
                        .foregroundStyle(footnoteColor)
                }
            }
        }
    }

    private var isBusy: Bool {
        switch state.urlState {
        case .validating, .inspecting, .fetching: return true
        default: return false
        }
    }

    private var footnote: String? {
        switch state.urlState {
        case .idle:                         return nil
        case .validating:                   return "Validating URL…"
        case .inspecting:                   return "Inspecting content type…"
        case .fetching(let p):              return "Fetching… \(Int(p * 100))%"
        case .completed:                    return "Added to composer."
        case .failed(let message):          return "Failed: \(message)"
        }
    }

    private var footnoteColor: Color {
        if case .failed = state.urlState { return .red }
        if case .completed = state.urlState { return .green }
        return .secondary
    }
}

private struct PresetsRow: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader("Starter presets", subtitle: "Apply once files are loaded")

            let cols = [GridItem(.adaptive(minimum: 220), spacing: Spacing.m)]
            LazyVGrid(columns: cols, spacing: Spacing.m) {
                ForEach(state.presetList) { preset in
                    PresetCard(preset: preset)
                }
            }
        }
    }
}

private struct PresetCard: View {
    let preset: ConversionDomain.Preset

    var body: some View {
        PanelCard(padding: Spacing.l, cornerRadius: Radius.medium) {
            HStack(spacing: Spacing.m) {
                ZStack {
                    RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                        .fill(Color.accentColor.opacity(0.12))
                    Image(systemName: preset.symbolName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
                .frame(width: 34, height: 34)

                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.name)
                        .font(Typography.bodyStrong)
                        .lineLimit(1)
                    Text(targetDescription)
                        .font(Typography.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var targetDescription: String {
        "→ \(preset.target.displayName)"
    }
}
