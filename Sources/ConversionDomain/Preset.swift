import Foundation

public struct Preset: Hashable, Sendable, Codable, Identifiable {
    public var id: String
    public var name: String
    public var symbolName: String          // SF Symbol suggestion
    public var matcher: PresetMatcher
    public var target: FileFormat
    public var options: ConversionOptions
    public var createdAt: Date

    public init(
        id: String = IDGenDomain.short(),
        name: String,
        symbolName: String = "wand.and.stars",
        matcher: PresetMatcher,
        target: FileFormat,
        options: ConversionOptions = .default,
        createdAt: Date = .init()
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.matcher = matcher
        self.target = target
        self.options = options
        self.createdAt = createdAt
    }
}

public enum PresetMatcher: Hashable, Sendable, Codable {
    case anyFileFormat(FileFormat)
    case anyInFamily(FormatFamily)
    case webpage

    public func matches(_ kind: SourceKind) -> Bool {
        switch (self, kind) {
        case (.anyFileFormat(let f), .file(_, let g)):       return f == g
        case (.anyFileFormat(let f), .remoteFile(_, let g?)): return f == g
        case (.anyInFamily(let fam), .file(_, let g)):       return g.family == fam
        case (.anyInFamily(let fam), .remoteFile(_, let g?)): return g.family == fam
        case (.anyInFamily(let fam), .webpage):              return fam == .document
        case (.webpage, .webpage):                           return true
        default: return false
        }
    }
}
