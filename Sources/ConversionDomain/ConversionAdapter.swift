import Foundation

/// Context passed to an adapter for a single job execution.
public struct JobContext: Sendable {
    public let job: ConversionJob
    public let workspace: URL
    public let progress: @Sendable (Double) -> Void
    public let log: @Sendable (String) -> Void

    public init(
        job: ConversionJob,
        workspace: URL,
        progress: @Sendable @escaping (Double) -> Void,
        log: @Sendable @escaping (String) -> Void
    ) {
        self.job = job
        self.workspace = workspace
        self.progress = progress
        self.log = log
    }
}

/// A single (source pattern → target format) capability declared by an adapter.
public struct Capability: Hashable, Sendable {
    public enum SourceMatcher: Hashable, Sendable {
        case file(FileFormat)
        case webpage
        case remoteFile(FileFormat?)  // nil = unknown/any

        public func matches(_ kind: SourceKind) -> Bool {
            switch (self, kind) {
            case (.file(let f), .file(_, let g)):                 return f == g
            case (.webpage, .webpage):                            return true
            case (.remoteFile(nil), .remoteFile):                 return true
            case (.remoteFile(let f?), .remoteFile(_, let g?)):   return f == g
            default: return false
            }
        }
    }

    public let source: SourceMatcher
    public let target: FileFormat

    public init(source: SourceMatcher, target: FileFormat) {
        self.source = source
        self.target = target
    }
}

public protocol ConversionAdapter: Sendable {
    var id: String { get }
    var displayName: String { get }
    var capabilities: [Capability] { get }

    func convert(context: JobContext) async throws -> ConversionResult
}

public extension ConversionAdapter {
    func supports(source: SourceKind, target: FileFormat) -> Bool {
        capabilities.contains { $0.target == target && $0.source.matches(source) }
    }

    func supportedTargets(for source: SourceKind) -> [FileFormat] {
        capabilities
            .filter { $0.source.matches(source) }
            .map(\.target)
    }
}
