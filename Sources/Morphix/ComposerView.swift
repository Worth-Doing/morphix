import SwiftUI
import AppCore
import DesignSystem
import ConversionDomain

struct ComposerView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            HStack {
                SectionHeader("Ready to convert", subtitle: "\(state.currentSources.count) source\(state.currentSources.count == 1 ? "" : "s")")
                Spacer()
                Button(role: .destructive) {
                    state.clearSources()
                } label: {
                    Label("Clear", systemImage: "xmark.circle")
                }
                .buttonStyle(.bordered)
            }

            sourcesPanel
            targetPanel
            optionsPanel
            destinationPanel

            HStack {
                matchingPresets
                Spacer()
                startButton
            }
        }
    }

    private var sourcesPanel: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("Sources")
                    .font(Typography.captionStrong)
                    .foregroundStyle(.secondary)

                VStack(spacing: Spacing.s) {
                    ForEach(state.currentSources) { asset in
                        FileChip(
                            model: .init(
                                title: asset.displayName,
                                subtitle: asset.subtitleText,
                                symbol: asset.symbolName,
                                family: asset.familyKey
                            ),
                            onRemove: { state.removeSource(id: asset.id) }
                        )
                    }
                }

                HStack {
                    Button {
                        OpenFiles.pick { urls in state.addFiles(urls) }
                    } label: {
                        Label("Add more", systemImage: "plus")
                    }
                    .buttonStyle(.bordered)
                    Spacer()
                }
            }
        }
    }

    private var targetPanel: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("Convert to")
                    .font(Typography.captionStrong)
                    .foregroundStyle(.secondary)

                let targets = state.availableTargets
                if targets.isEmpty {
                    Text("No overlapping target formats for the selected sources.")
                        .font(Typography.body)
                        .foregroundStyle(.red)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: Spacing.s)], spacing: Spacing.s) {
                        ForEach(targets, id: \.self) { target in
                            TargetPill(
                                target: target,
                                isSelected: state.selectedTarget == target,
                                onSelect: { state.selectedTarget = target }
                            )
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var optionsPanel: some View {
        if let target = state.selectedTarget, shouldShowOptions(for: target) {
            PanelCard {
                VStack(alignment: .leading, spacing: Spacing.m) {
                    Text("Options")
                        .font(Typography.captionStrong)
                        .foregroundStyle(.secondary)

                    if target.family == .image {
                        imageOptions
                    }
                    if target == .pdf {
                        pdfOptions
                    }
                }
            }
        }
    }

    private func shouldShowOptions(for target: FileFormat) -> Bool {
        target.family == .image || target == .pdf
    }

    private var imageOptions: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Toggle("Strip metadata (EXIF, GPS)", isOn: $state.options.stripMetadata)
            if [FileFormat.jpeg, .heic, .webp].contains(state.selectedTarget ?? .png) {
                HStack(spacing: Spacing.m) {
                    Text("Quality")
                    Slider(
                        value: Binding(
                            get: { state.options.imageQuality ?? 0.85 },
                            set: { state.options.imageQuality = $0 }
                        ),
                        in: 0.1...1.0
                    )
                    Text("\(Int((state.options.imageQuality ?? 0.85) * 100))%")
                        .font(Typography.mono)
                        .frame(width: 45, alignment: .trailing)
                }
            }
            HStack(spacing: Spacing.m) {
                Text("Max dimension")
                TextField(
                    "Unlimited",
                    value: Binding(
                        get: { state.options.resizeMaxDimension ?? 0 },
                        set: { state.options.resizeMaxDimension = $0 == 0 ? nil : $0 }
                    ),
                    format: .number
                )
                .textFieldStyle(.roundedBorder)
                .frame(width: 120)
                Text("px").foregroundStyle(.secondary)
            }
        }
    }

    private var pdfOptions: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(spacing: Spacing.m) {
                Text("Page size")
                Picker("", selection: $state.options.pageSize) {
                    ForEach(PageSize.allCases, id: \.self) { size in
                        Text(size.displayName).tag(size)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 180)
                Spacer()
            }
        }
    }

    private var destinationPanel: some View {
        PanelCard {
            HStack(spacing: Spacing.m) {
                Image(systemName: "folder")
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Save to")
                        .font(Typography.captionStrong)
                        .foregroundStyle(.secondary)
                    Text(state.destinationDirectory.path)
                        .font(Typography.mono)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer()
                Button("Choose…") {
                    OpenFiles.pickDirectory { url in state.destinationDirectory = url }
                }
                .buttonStyle(.bordered)
            }
        }
    }

    @ViewBuilder
    private var matchingPresets: some View {
        let matching = state.presetList.filter { preset in
            state.currentSources.contains { preset.matcher.matches($0.kind) }
        }
        if !matching.isEmpty {
            HStack(spacing: Spacing.xs) {
                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(.secondary)
                Text("Presets:")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                Menu {
                    ForEach(matching) { preset in
                        Button {
                            state.applyPreset(preset)
                        } label: {
                            Label(preset.name, systemImage: preset.symbolName)
                        }
                    }
                } label: {
                    Label("\(matching.count) available", systemImage: "chevron.down")
                        .font(Typography.caption)
                }
                .menuStyle(.borderlessButton)
                .controlSize(.small)
                .fixedSize()
            }
        }
    }

    private var startButton: some View {
        Button {
            Task { await state.startConversion() }
        } label: {
            Label("Start Conversion", systemImage: "play.fill")
                .padding(.horizontal, Spacing.s)
        }
        .keyboardShortcut(.return, modifiers: [.command])
        .controlSize(.large)
        .buttonStyle(.borderedProminent)
        .disabled(state.selectedTarget == nil || state.currentSources.isEmpty)
    }
}

private struct TargetPill: View {
    let target: FileFormat
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: Spacing.xs) {
                Text(target.displayName)
                    .font(Typography.bodyStrong)
                    .lineLimit(1)
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.s)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.15) : Palette.panelElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .stroke(isSelected ? Color.accentColor : Palette.border, lineWidth: isSelected ? 2 : 1)
            )
            .foregroundStyle(isSelected ? Color.accentColor : .primary)
        }
        .buttonStyle(.plain)
    }
}
