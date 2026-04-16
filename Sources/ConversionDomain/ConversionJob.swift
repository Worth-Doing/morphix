import Foundation

public struct ConversionJob: Hashable, Sendable, Codable, Identifiable {
    public var id: String
    public var source: SourceAsset
    public var target: FileFormat
    public var options: ConversionOptions
    public var destinationDirectory: URL
    public var createdAt: Date
    public var presetID: String?

    public init(
        id: String = IDGenDomain.short(),
        source: SourceAsset,
        target: FileFormat,
        options: ConversionOptions = .default,
        destinationDirectory: URL,
        createdAt: Date = .init(),
        presetID: String? = nil
    ) {
        self.id = id
        self.source = source
        self.target = target
        self.options = options
        self.destinationDirectory = destinationDirectory
        self.createdAt = createdAt
        self.presetID = presetID
    }
}

public enum JobState: Hashable, Sendable {
    case queued
    case running(progress: Double)      // 0.0 – 1.0
    case completed(ConversionResult)
    case failed(ConversionError)
    case cancelled
}

public struct ConversionResult: Hashable, Sendable, Codable {
    public var outputs: [URL]
    public var durationSeconds: Double
    public var adapterID: String
    public var finishedAt: Date

    public init(outputs: [URL], durationSeconds: Double, adapterID: String, finishedAt: Date = .init()) {
        self.outputs = outputs
        self.durationSeconds = durationSeconds
        self.adapterID = adapterID
        self.finishedAt = finishedAt
    }
}

public enum ConversionError: Error, Hashable, Sendable, Codable {
    case unsupportedConversion(source: String, target: String)
    case fileMissing(String)
    case fileReadFailed(String, underlying: String)
    case fileWriteFailed(String, underlying: String)
    case adapterNotFound
    case adapterFailed(adapterID: String, message: String)
    case networkFailed(String)
    case webRenderFailed(String)
    case cancelled
    case invalidOptions(String)
    case toolMissing(String)
    case unknown(String)

    public var message: String {
        switch self {
        case .unsupportedConversion(let s, let t):
            return "Can't convert \(s) to \(t)."
        case .fileMissing(let p):
            return "File not found: \(p)"
        case .fileReadFailed(let p, let u):
            return "Failed to read \(p): \(u)"
        case .fileWriteFailed(let p, let u):
            return "Failed to write \(p): \(u)"
        case .adapterNotFound:
            return "No converter available for this source and target."
        case .adapterFailed(let id, let m):
            return "\(id) failed: \(m)"
        case .networkFailed(let m):
            return "Network error: \(m)"
        case .webRenderFailed(let m):
            return "Webpage rendering failed: \(m)"
        case .cancelled:
            return "Cancelled."
        case .invalidOptions(let m):
            return "Invalid options: \(m)"
        case .toolMissing(let t):
            return "Required tool not installed: \(t)"
        case .unknown(let m):
            return m
        }
    }
}
