import SwiftUI
import AppCore
import DesignSystem
import ConversionDomain

struct PresetsView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                SectionHeader("Presets", subtitle: "Reusable conversion recipes")

                if state.presetList.isEmpty {
                    EmptyState(
                        symbol: "slider.horizontal.3",
                        title: "No presets",
                        message: "Presets let you save a target format + options and apply them in one click."
                    )
                } else {
                    let cols = [GridItem(.adaptive(minimum: 260), spacing: Spacing.m)]
                    LazyVGrid(columns: cols, spacing: Spacing.m) {
                        ForEach(state.presetList) { preset in
                            PresetDetailCard(preset: preset)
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

private struct PresetDetailCard: View {
    @EnvironmentObject private var state: AppState
    let preset: ConversionDomain.Preset

    var body: some View {
        PanelCard(padding: Spacing.l, cornerRadius: Radius.medium) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                HStack(spacing: Spacing.m) {
                    ZStack {
                        RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                            .fill(Color.accentColor.opacity(0.12))
                        Image(systemName: preset.symbolName)
                            .foregroundStyle(Color.accentColor)
                    }
                    .frame(width: 36, height: 36)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(preset.name).font(Typography.bodyStrong)
                        Text(matcherDescription).font(Typography.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        Task { await state.deletePreset(id: preset.id) }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                    .foregroundStyle(.secondary)
                }

                Divider()

                HStack {
                    Text("Target: \(preset.target.displayName)")
                        .font(Typography.caption)
                    Spacer()
                    Button {
                        state.applyPreset(preset)
                    } label: {
                        Label("Apply", systemImage: "wand.and.stars")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }
        }
    }

    private var matcherDescription: String {
        switch preset.matcher {
        case .anyFileFormat(let f):   return "Applies to \(f.displayName)"
        case .anyInFamily(let fam):   return "Applies to \(fam.rawValue) files"
        case .webpage:                return "Applies to webpage URLs"
        }
    }
}
