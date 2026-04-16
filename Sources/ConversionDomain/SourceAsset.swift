import Foundation

public enum SourceKind: Hashable, Sendable, Codable {
    /// Local file on disk with a known format.
    case file(url: URL, format: FileFormat)
    /// An HTTP(S) webpage to be rendered (HTML document).
    case webpage(url: URL)
    /// A remote file URL that must be fetched, then treated as a file source.
    case remoteFile(url: URL, format: FileFormat?)
}

public struct SourceAsset: Hashable, Sendable, Codable, Identifiable {
    public var id: String
    public var kind: SourceKind
    public var displayName: String
    public var sizeBytes: Int64?
    public var detectedAt: Date

    public init(
        id: String = IDGenDomain.short(),
        kind: SourceKind,
        displayName: String,
        sizeBytes: Int64? = nil,
        detectedAt: Date = .init()
    ) {
        self.id = id
        self.kind = kind
        self.displayName = displayName
        self.sizeBytes = sizeBytes
        self.detectedAt = detectedAt
    }

    public var family: FormatFamily? {
        switch kind {
        case .file(_, let f):            return f.family
        case .webpage:                   return .document
        case .remoteFile(_, let f?):     return f.family
        case .remoteFile:                return nil
        }
    }

    public var localURL: URL? {
        if case .file(let url, _) = kind { return url }
        return nil
    }

    public var remoteURL: URL? {
        switch kind {
        case .webpage(let url):          return url
        case .remoteFile(let url, _):    return url
        case .file:                      return nil
        }
    }
}

/// Small helper to avoid cross-module Utilities dependency noise in pure domain types.
public enum IDGenDomain {
    public static func short() -> String {
        String(UUID().uuidString.prefix(8)).lowercased()
    }
}
