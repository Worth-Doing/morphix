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
                    Banner(
                        .warning,
                        title: "No overlapping target formats",
                        message: "Your selected sources don't share any common output. Remove incompatible sources to continue.",
                        action: (label: "Clear sources", handler: { state.clearSources() })
                    )
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: Spacing.s)], spacing: Spacing.s) {
                        ForEach(targets, id: \.self) { target in
                            TargetPill(
                                label: target.displayName,
                                symbolName: symbolFor(target),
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
                    HStack {
                        Text("Options")
                            .font(Typography.captionStrong)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Revert to defaults") {
                            state.options = .default
                        }
                        .buttonStyle(.borderless)
                        .controlSize(.small)
                        .foregroundStyle(.secondary)
                    }

                    if target.family == .image {
                        imageOptions
                    }
                    if target == .pdf {
                        pdfOptions
                    }
                    if target.family == .audio {
                        audioOptions
                    }
                    if target.family == .video {
                        videoOptions
                    }
                    if target.family == .data {
                        dataOptions
                    }
                    if target.family == .subtitle {
                        subtitleOptions
                    }
                }
            }
        }
    }

    private func shouldShowOptions(for target: FileFormat) -> Bool {
        switch target.family {
        case .image, .audio, .video, .data, .subtitle:
            return true
        case .document:
            return target == .pdf
        default:
            return false
        }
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

    private var audioOptions: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(spacing: Spacing.m) {
                Text("Bitrate")
                Picker("", selection: Binding(
                    get: { state.options.audioBitrateKbps ?? -1 },
                    set: { state.options.audioBitrateKbps = $0 == -1 ? nil : $0 }
                )) {
                    Text("Auto").tag(-1)
                    ForEach([64, 96, 128, 160, 192, 256, 320], id: \.self) { v in
                        Text("\(v) kbps").tag(v)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 160)
                Spacer()
            }

            HStack(spacing: Spacing.m) {
                Text("Sample rate")
                Picker("", selection: Binding(
                    get: { state.options.audioSampleRate ?? -1 },
                    set: { state.options.audioSampleRate = $0 == -1 ? nil : $0 }
                )) {
                    Text("Auto").tag(-1)
                    Text("22.05 kHz").tag(22050)
                    Text("44.1 kHz").tag(44100)
                    Text("48 kHz").tag(48000)
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 160)
                Spacer()
            }

            HStack(spacing: Spacing.m) {
                Text("Channels")
                Picker("", selection: Binding(
                    get: { state.options.audioChannels?.rawValue ?? "auto" },
                    set: { state.options.audioChannels = $0 == "auto" ? nil : AudioChannels(rawValue: $0) }
                )) {
                    Text("Auto").tag("auto")
                    ForEach(AudioChannels.allCases, id: \.self) { ch in
                        Text(ch.displayName).tag(ch.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 160)
                Spacer()
            }

            Toggle("Strip metadata (ID3 tags)", isOn: $state.options.stripMetadata)
        }
    }

    private var videoOptions: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(spacing: Spacing.m) {
                Text("Max height")
                Picker("", selection: Binding(
                    get: { state.options.videoMaxHeight ?? -1 },
                    set: { state.options.videoMaxHeight = $0 == -1 ? nil : $0 }
                )) {
                    Text("Original").tag(-1)
                    Text("480p").tag(480)
                    Text("720p").tag(720)
                    Text("1080p").tag(1080)
                    Text("1440p").tag(1440)
                    Text("2160p (4K)").tag(2160)
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 180)
                Spacer()
            }

            HStack(spacing: Spacing.m) {
                Text("Codec")
                Picker("", selection: Binding(
                    get: { state.options.videoCodec?.rawValue ?? "auto" },
                    set: { state.options.videoCodec = $0 == "auto" ? nil : VideoCodec(rawValue: $0) }
                )) {
                    Text("Auto (per container)").tag("auto")
                    ForEach(VideoCodec.allCases, id: \.self) { codec in
                        Text(codec.displayName).tag(codec.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 200)
                Spacer()
            }

            HStack(spacing: Spacing.m) {
                Text("Quality (CRF)")
                Slider(
                    value: Binding(
                        get: { Double(state.options.videoCRF ?? 23) },
                        set: { state.options.videoCRF = Int($0.rounded()) }
                    ),
                    in: 18...32,
                    step: 1
                )
                Text("\(state.options.videoCRF ?? 23)")
                    .font(Typography.mono)
                    .frame(width: 28, alignment: .trailing)
                Callout("Lower = higher quality & larger files")
            }

            Toggle("Mute (drop audio track)", isOn: $state.options.videoMute)
        }
    }

    private var dataOptions: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Toggle("Pretty-print (indent + sort keys)", isOn: $state.options.jsonPretty)
            Callout("Turn off to minify JSON output into a single line.")
        }
    }

    private var subtitleOptions: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(spacing: Spacing.m) {
                Text("Time shift")
                Slider(
                    value: $state.options.subtitleShiftSeconds,
                    in: -10...10,
                    step: 0.1
                )
                Text(String(format: "%+.1fs", state.options.subtitleShiftSeconds))
                    .font(Typography.mono)
                    .frame(width: 56, alignment: .trailing)
            }
            Callout(.tip, "Positive values delay subtitles; negative values advance them.")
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

private func symbolFor(_ format: FileFormat) -> String? {
    switch format.family {
    case .document:  return "doc.text"
    case .image:     return "photo"
    case .audio:     return "waveform"
    case .video:     return "film"
    case .archive:   return "archivebox"
    case .subtitle:  return "captions.bubble"
    case .data:      return "curlybraces"
    }
}
