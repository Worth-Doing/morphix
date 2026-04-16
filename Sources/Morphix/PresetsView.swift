import SwiftUI
import AppCore
import DesignSystem
import ConversionDomain

struct PresetsView: View {
    @EnvironmentObject private var state: AppState
    @State private var query = ""
    @State private var familyFilter: FamilyFilter = .all
    @State private var showingNewPresetSheet = false

    enum FamilyFilter: String, CaseIterable, Identifiable {
        case all, document, image, audio, video, archive, subtitle, data, webpage
        var id: String { rawValue }
        var label: String {
            switch self {
            case .all:      return "All"
            case .document: return "Documents"
            case .image:    return "Images"
            case .audio:    return "Audio"
            case .video:    return "Video"
            case .archive:  return "Archives"
            case .subtitle: return "Subtitles"
            case .data:     return "Data"
            case .webpage:  return "Webpages"
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                SectionHeader("Presets", subtitle: "\(state.presetList.count) reusable conversion recipes") {
                    Button {
                        showingNewPresetSheet = true
                    } label: {
                        Label("New preset", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                }

                if !state.presetList.isEmpty {
                    searchBar
                    familyChips
                }

                let visible = filteredPresets
                let grouped = groupByTarget(visible)

                if state.presetList.isEmpty {
                    EmptyState(
                        symbol: "slider.horizontal.3",
                        title: "No presets",
                        message: "Presets let you save a target format + options and apply them in one click. Morphix ships with a broad library; add your own for recurring jobs.",
                        actionLabel: "New preset",
                        action: { showingNewPresetSheet = true }
                    )
                } else if visible.isEmpty {
                    EmptyState(
                        symbol: "magnifyingglass",
                        title: "No matches",
                        message: "Try a different search or clear the family filter."
                    )
                } else {
                    ForEach(grouped, id: \.title) { group in
                        VStack(alignment: .leading, spacing: Spacing.s) {
                            HStack {
                                Text(group.title)
                                    .font(Typography.captionStrong)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                Text("\(group.presets.count)")
                                    .font(Typography.caption)
                                    .foregroundStyle(.tertiary)
                                Spacer()
                            }

                            let cols = [GridItem(.adaptive(minimum: 280), spacing: Spacing.m)]
                            LazyVGrid(columns: cols, spacing: Spacing.m) {
                                ForEach(group.presets) { preset in
                                    PresetDetailCard(preset: preset)
                                }
                            }
                        }
                        .padding(.bottom, Spacing.s)
                    }
                }
            }
            .padding(Spacing.xxl)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .sheet(isPresented: $showingNewPresetSheet) {
            PresetEditorSheet(onSave: { preset in
                Task { await state.addPreset(preset) }
                showingNewPresetSheet = false
            }, onCancel: {
                showingNewPresetSheet = false
            })
        }
    }

    private var searchBar: some View {
        PanelCard(padding: Spacing.m, cornerRadius: Radius.medium, style: .card) {
            HStack(spacing: Spacing.s) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search presets…", text: $query)
                    .textFieldStyle(.plain)
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var familyChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.xs) {
                ForEach(FamilyFilter.allCases) { f in
                    FamilyChip(label: f.label, isSelected: familyFilter == f) {
                        familyFilter = f
                    }
                }
            }
        }
    }

    private var filteredPresets: [Preset] {
        let lower = query.lowercased().trimmingCharacters(in: .whitespaces)
        return state.presetList.filter { preset in
            // family
            if familyFilter != .all, !matchesFamily(preset, familyFilter) { return false }
            // query
            if lower.isEmpty { return true }
            return preset.name.lowercased().contains(lower)
                || preset.target.displayName.lowercased().contains(lower)
                || matcherLabel(preset).lowercased().contains(lower)
        }
    }

    private func matchesFamily(_ preset: Preset, _ filter: FamilyFilter) -> Bool {
        switch (preset.matcher, filter) {
        case (.webpage, .webpage):
            return true
        case (.anyFileFormat(let f), _):
            return f.family.rawValue == filter.rawValue
        case (.anyInFamily(let fam), _):
            return fam.rawValue == filter.rawValue
        default:
            return false
        }
    }

    private struct Group {
        let title: String
        let presets: [Preset]
    }

    private func groupByTarget(_ presets: [Preset]) -> [Group] {
        var buckets: [String: [Preset]] = [:]
        for p in presets {
            let key = p.target.family == .document && p.target != .pdf ? "Other Documents" : groupTitle(for: p.target)
            buckets[key, default: []].append(p)
        }
        return buckets
            .sorted { $0.key < $1.key }
            .map { Group(title: $0.key, presets: $0.value) }
    }

    private func groupTitle(for target: FileFormat) -> String {
        switch target.family {
        case .document:
            return target == .pdf ? "PDF" : "Documents"
        case .image:    return "Images"
        case .audio:    return "Audio"
        case .video:    return "Video"
        case .archive:  return "Archives"
        case .subtitle: return "Subtitles"
        case .data:     return "Structured Data"
        }
    }

    private func matcherLabel(_ preset: Preset) -> String {
        switch preset.matcher {
        case .anyFileFormat(let f): return f.displayName
        case .anyInFamily(let fam): return fam.rawValue
        case .webpage:              return "Webpage"
        }
    }
}

private struct FamilyChip: View {
    let label: String
    let isSelected: Bool
    let onTap: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: onTap) {
            Text(label)
                .font(Typography.bodyStrong)
                .padding(.horizontal, Spacing.m)
                .padding(.vertical, 6)
                .background(
                    Capsule().fill(background)
                )
                .overlay(
                    Capsule().strokeBorder(border, lineWidth: isSelected ? Stroke.medium : Stroke.thin)
                )
                .foregroundStyle(isSelected ? Color.accentColor : .primary)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(Motion.snap, value: isSelected)
    }

    private var background: Color {
        if isSelected { return Color.accentColor.opacity(0.14) }
        if hovering   { return Palette.panelElevated }
        return Palette.panel
    }

    private var border: Color {
        if isSelected { return Color.accentColor }
        return Palette.border
    }
}

private struct PresetDetailCard: View {
    @EnvironmentObject private var state: AppState
    let preset: ConversionDomain.Preset
    @State private var hovering = false

    var body: some View {
        PanelCard(padding: Spacing.l, cornerRadius: Radius.medium, style: .card) {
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
                        Text(preset.name)
                            .font(Typography.bodyStrong)
                            .lineLimit(2)
                        Text(matcherDescription)
                            .font(Typography.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }

                Divider()

                HStack(spacing: Spacing.xs) {
                    Text("→ \(preset.target.displayName)")
                        .font(Typography.caption)
                        .foregroundStyle(.secondary)
                    Spacer()

                    if hovering || !preset.id.hasPrefix("builtin.") {
                        Button {
                            Task { await state.deletePreset(id: preset.id) }
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                        .controlSize(.small)
                        .foregroundStyle(.secondary)
                        .help("Delete preset")
                    }

                    Button {
                        duplicate()
                    } label: {
                        Image(systemName: "square.on.square")
                    }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                    .foregroundStyle(.secondary)
                    .help("Duplicate this preset")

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
        .elevation(hovering ? .low : .none)
        .animation(Motion.snap, value: hovering)
        .onHover { hovering = $0 }
    }

    private func duplicate() {
        let copy = Preset(
            name: "\(preset.name) copy",
            symbolName: preset.symbolName,
            matcher: preset.matcher,
            target: preset.target,
            options: preset.options
        )
        Task { await state.addPreset(copy) }
        state.toasts.success("Duplicated preset", copy.name)
    }

    private var matcherDescription: String {
        switch preset.matcher {
        case .anyFileFormat(let f):   return "Applies to \(f.displayName)"
        case .anyInFamily(let fam):   return "Applies to any \(fam.rawValue)"
        case .webpage:                return "Applies to webpage URLs"
        }
    }
}

/// Minimal preset editor — create a new preset by choosing a name, matcher,
/// target format. Options default to current composer options so users can
/// "save current configuration" quickly.
private struct PresetEditorSheet: View {
    @EnvironmentObject private var state: AppState
    let onSave: (Preset) -> Void
    let onCancel: () -> Void

    @State private var name: String = ""
    @State private var symbolName: String = "wand.and.stars"
    @State private var matcherChoice: MatcherChoice = .anyImage
    @State private var target: FileFormat = .pdf

    enum MatcherChoice: String, CaseIterable, Identifiable {
        case anyImage, anyAudio, anyVideo, anyDocument, anyData, anySubtitle, webpage
        case markdown, html, plainText, pdf, png, jpeg, heic, webp, tiff, gif, bmp
        case mp3, wav, m4a, aac, flac, ogg, aiff
        case mp4, mov, mkv, webm, avi, m4v
        case srt, vtt, ass, ssa
        case json, xml, csv, yaml, toml

        var id: String { rawValue }

        var label: String {
            switch self {
            case .anyImage:     return "Any image"
            case .anyAudio:     return "Any audio"
            case .anyVideo:     return "Any video"
            case .anyDocument:  return "Any document"
            case .anyData:      return "Any data"
            case .anySubtitle:  return "Any subtitle"
            case .webpage:      return "Webpage URL"
            default:
                if let f = fileFormat { return f.displayName }
                return rawValue
            }
        }

        var fileFormat: FileFormat? {
            FileFormat(rawValue: rawValue)
        }

        func matcher() -> PresetMatcher {
            switch self {
            case .anyImage:    return .anyInFamily(.image)
            case .anyAudio:    return .anyInFamily(.audio)
            case .anyVideo:    return .anyInFamily(.video)
            case .anyDocument: return .anyInFamily(.document)
            case .anyData:     return .anyInFamily(.data)
            case .anySubtitle: return .anyInFamily(.subtitle)
            case .webpage:     return .webpage
            default:
                return .anyFileFormat(fileFormat ?? .plainText)
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            Text("New preset").font(Typography.title)

            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Name").font(Typography.captionStrong).foregroundStyle(.secondary)
                TextField("e.g. Podcast → MP3 96 kbps mono", text: $name)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Applies to").font(Typography.captionStrong).foregroundStyle(.secondary)
                Picker("", selection: $matcherChoice) {
                    ForEach(MatcherChoice.allCases) { choice in
                        Text(choice.label).tag(choice)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }

            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Target format").font(Typography.captionStrong).foregroundStyle(.secondary)
                Picker("", selection: $target) {
                    ForEach(FileFormat.allCases, id: \.self) { fmt in
                        Text("\(fmt.displayName)  ·  .\(fmt.fileExtension)").tag(fmt)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }

            Callout(.tip, "The preset captures your current Convert-tab options (quality, bitrate, page size, etc.) and re-applies them in one click.")

            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button("Save preset") {
                    let preset = Preset(
                        name: name.isEmpty ? "Untitled preset" : name,
                        symbolName: symbolName,
                        matcher: matcherChoice.matcher(),
                        target: target,
                        options: state.options
                    )
                    onSave(preset)
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(Spacing.xxl)
        .frame(minWidth: 440)
    }
}
