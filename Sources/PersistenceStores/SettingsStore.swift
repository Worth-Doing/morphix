import Foundation
import ConversionDomain
import Utilities

public struct MorphixSettings: Hashable, Sendable, Codable {
    public enum OnConflict: String, Sendable, Codable, CaseIterable {
        case uniqueSuffix   // "file (1).pdf"
        case overwrite
        case skip

        public var displayName: String {
            switch self {
            case .uniqueSuffix: "Append suffix"
            case .overwrite:    "Overwrite"
            case .skip:         "Skip"
            }
        }
    }

    public var defaultDestinationDirectory: URL
    public var onConflict: OnConflict
    public var defaultPageSize: PageSize
    public var maxConcurrentJobs: Int
    public var stripMetadataByDefault: Bool
    public var notifyOnComplete: Bool

    public init(
        defaultDestinationDirectory: URL = MorphixPaths.defaultDownloadsDirectory(),
        onConflict: OnConflict = .uniqueSuffix,
        defaultPageSize: PageSize = .letter,
        maxConcurrentJobs: Int = 2,
        stripMetadataByDefault: Bool = false,
        notifyOnComplete: Bool = true
    ) {
        self.defaultDestinationDirectory = defaultDestinationDirectory
        self.onConflict = onConflict
        self.defaultPageSize = defaultPageSize
        self.maxConcurrentJobs = maxConcurrentJobs
        self.stripMetadataByDefault = stripMetadataByDefault
        self.notifyOnComplete = notifyOnComplete
    }

    public static let `default` = MorphixSettings()
}

public actor SettingsStore {
    private let fileURL: URL
    private var current: MorphixSettings = .default
    private var loaded = false

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let dir = (try? MorphixPaths.applicationSupport())
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.fileURL = dir.appendingPathComponent("settings.json")
        }
    }

    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            current = try JSONDecoder.morphix.decode(MorphixSettings.self, from: data)
        } catch {
            MorphixLog.store.error("SettingsStore load failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func persist() {
        do {
            let data = try JSONEncoder.morphix.encode(current)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            MorphixLog.store.error("SettingsStore save failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func snapshot() -> MorphixSettings {
        loadIfNeeded()
        return current
    }

    public func update(_ mutate: @Sendable (inout MorphixSettings) -> Void) -> MorphixSettings {
        loadIfNeeded()
        var next = current
        mutate(&next)
        current = next
        persist()
        return current
    }
}
