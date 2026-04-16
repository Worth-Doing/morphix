import Foundation
import ConversionDomain
import Utilities

public struct HistoryItem: Hashable, Sendable, Codable, Identifiable {
    public var id: String
    public var sourceDisplayName: String
    public var sourceKindDescription: String
    public var target: FileFormat
    public var outputs: [URL]
    public var success: Bool
    public var errorMessage: String?
    public var durationSeconds: Double
    public var finishedAt: Date
    public var presetID: String?
    public var adapterID: String

    public init(
        id: String = UUID().uuidString,
        sourceDisplayName: String,
        sourceKindDescription: String,
        target: FileFormat,
        outputs: [URL],
        success: Bool,
        errorMessage: String? = nil,
        durationSeconds: Double,
        finishedAt: Date = .init(),
        presetID: String? = nil,
        adapterID: String
    ) {
        self.id = id
        self.sourceDisplayName = sourceDisplayName
        self.sourceKindDescription = sourceKindDescription
        self.target = target
        self.outputs = outputs
        self.success = success
        self.errorMessage = errorMessage
        self.durationSeconds = durationSeconds
        self.finishedAt = finishedAt
        self.presetID = presetID
        self.adapterID = adapterID
    }
}

public actor HistoryStore {
    private let fileURL: URL
    private var items: [HistoryItem] = []
    private var loaded = false
    public let maxItems: Int

    public init(fileURL: URL? = nil, maxItems: Int = 500) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let dir = (try? MorphixPaths.applicationSupport())
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.fileURL = dir.appendingPathComponent("history.json")
        }
        self.maxItems = maxItems
    }

    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            items = try JSONDecoder.morphix.decode([HistoryItem].self, from: data)
        } catch {
            MorphixLog.store.error("HistoryStore failed to load: \(error.localizedDescription, privacy: .public)")
            items = []
        }
    }

    private func persist() {
        do {
            let data = try JSONEncoder.morphix.encode(items)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            MorphixLog.store.error("HistoryStore failed to save: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func snapshot() -> [HistoryItem] {
        loadIfNeeded()
        return items.sorted { $0.finishedAt > $1.finishedAt }
    }

    public func append(_ item: HistoryItem) {
        loadIfNeeded()
        items.append(item)
        if items.count > maxItems {
            items.removeFirst(items.count - maxItems)
        }
        persist()
    }

    public func delete(id: String) {
        loadIfNeeded()
        items.removeAll { $0.id == id }
        persist()
    }

    public func clear() {
        items.removeAll()
        persist()
    }
}

extension JSONEncoder {
    static let morphix: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()
}

extension JSONDecoder {
    static let morphix: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}
