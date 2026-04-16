import Foundation

public struct ConversionOptions: Hashable, Sendable, Codable {
    // image
    public var imageQuality: Double?          // 0.0 – 1.0 (JPEG/WebP quality)
    public var stripMetadata: Bool
    public var preserveTransparency: Bool
    public var resizeMaxDimension: Int?       // longest edge in pixels

    // document / pdf
    public var pageSize: PageSize
    public var pageMargins: Double            // inches
    public var includeBackground: Bool

    // webpage
    public var waitForNetworkIdleSeconds: Double

    // generic
    public var outputBaseName: String?        // optional override

    public init(
        imageQuality: Double? = nil,
        stripMetadata: Bool = false,
        preserveTransparency: Bool = true,
        resizeMaxDimension: Int? = nil,
        pageSize: PageSize = .letter,
        pageMargins: Double = 0.75,
        includeBackground: Bool = true,
        waitForNetworkIdleSeconds: Double = 1.5,
        outputBaseName: String? = nil
    ) {
        self.imageQuality = imageQuality
        self.stripMetadata = stripMetadata
        self.preserveTransparency = preserveTransparency
        self.resizeMaxDimension = resizeMaxDimension
        self.pageSize = pageSize
        self.pageMargins = pageMargins
        self.includeBackground = includeBackground
        self.waitForNetworkIdleSeconds = waitForNetworkIdleSeconds
        self.outputBaseName = outputBaseName
    }

    public static let `default` = ConversionOptions()
}

public enum PageSize: String, Hashable, Sendable, Codable, CaseIterable {
    case letter
    case legal
    case tabloid
    case a3
    case a4
    case a5

    public var pointsWidth: Double {
        switch self {
        case .letter:  return 612
        case .legal:   return 612
        case .tabloid: return 792
        case .a3:      return 842
        case .a4:      return 595
        case .a5:      return 420
        }
    }

    public var pointsHeight: Double {
        switch self {
        case .letter:  return 792
        case .legal:   return 1008
        case .tabloid: return 1224
        case .a3:      return 1191
        case .a4:      return 842
        case .a5:      return 595
        }
    }

    public var displayName: String {
        switch self {
        case .letter:  "US Letter"
        case .legal:   "US Legal"
        case .tabloid: "Tabloid"
        case .a3:      "A3"
        case .a4:      "A4"
        case .a5:      "A5"
        }
    }
}
