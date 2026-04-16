import Foundation
import ConversionDomain
import Utilities

public actor PresetStore {
    private let fileURL: URL
    private var presets: [Preset] = []
    private var loaded = false

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let dir = (try? MorphixPaths.applicationSupport())
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.fileURL = dir.appendingPathComponent("presets.json")
        }
    }

    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        if FileManager.default.fileExists(atPath: fileURL.path) {
            do {
                let data = try Data(contentsOf: fileURL)
                presets = try JSONDecoder.morphix.decode([Preset].self, from: data)
                return
            } catch {
                MorphixLog.store.error("PresetStore load failed: \(error.localizedDescription, privacy: .public)")
            }
        }
        presets = Self.defaults
        persist()
    }

    private func persist() {
        do {
            let data = try JSONEncoder.morphix.encode(presets)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            MorphixLog.store.error("PresetStore save failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func snapshot() -> [Preset] {
        loadIfNeeded()
        return presets
    }

    public func add(_ preset: Preset) {
        loadIfNeeded()
        presets.append(preset)
        persist()
    }

    public func update(_ preset: Preset) {
        loadIfNeeded()
        if let i = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[i] = preset
            persist()
        }
    }

    public func delete(id: String) {
        loadIfNeeded()
        presets.removeAll { $0.id == id }
        persist()
    }

    public func matching(_ kind: SourceKind) -> [Preset] {
        snapshot().filter { $0.matcher.matches(kind) }
    }

    // MARK: - Built-in starter presets

    public static var defaults: [Preset] {
        [
            Preset(
                name: "Markdown → Print-ready PDF",
                symbolName: "doc.richtext",
                matcher: .anyFileFormat(.markdown),
                target: .pdf,
                options: ConversionOptions(pageSize: .letter, pageMargins: 0.75)
            ),
            Preset(
                name: "HEIC → JPG (high quality)",
                symbolName: "photo",
                matcher: .anyFileFormat(.heic),
                target: .jpeg,
                options: ConversionOptions(imageQuality: 0.9, stripMetadata: false)
            ),
            Preset(
                name: "PNG → WebP",
                symbolName: "photo.on.rectangle",
                matcher: .anyFileFormat(.png),
                target: .webp,
                options: ConversionOptions(imageQuality: 0.85)
            ),
            Preset(
                name: "Webpage → PDF (clean)",
                symbolName: "safari",
                matcher: .webpage,
                target: .pdf,
                options: ConversionOptions(pageSize: .letter, waitForNetworkIdleSeconds: 1.5)
            )
        ]
    }
}
