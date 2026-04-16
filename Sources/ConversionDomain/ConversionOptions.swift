import Foundation

public enum AudioChannels: String, Hashable, Sendable, Codable, CaseIterable {
    case mono
    case stereo

    public var displayName: String {
        switch self {
        case .mono:   return "Mono"
        case .stereo: return "Stereo"
        }
    }
}

public enum VideoCodec: String, Hashable, Sendable, Codable, CaseIterable {
    case h264
    case hevc
    case av1
    case vp9

    public var ffmpegName: String {
        switch self {
        case .h264: return "libx264"
        case .hevc: return "libx265"
        case .av1:  return "libsvtav1"
        case .vp9:  return "libvpx-vp9"
        }
    }

    public var displayName: String {
        switch self {
        case .h264: return "H.264"
        case .hevc: return "HEVC (H.265)"
        case .av1:  return "AV1"
        case .vp9:  return "VP9"
        }
    }
}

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
    public var pdfImageDPI: Int               // for PDF → image rasterization (default 144)

    // webpage
    public var waitForNetworkIdleSeconds: Double

    // audio (ffmpeg)
    public var audioBitrateKbps: Int?         // 64, 96, 128, 192, 256, 320
    public var audioSampleRate: Int?          // 22050, 44100, 48000
    public var audioChannels: AudioChannels?  // nil = passthrough

    // video (ffmpeg)
    public var videoCRF: Int?                 // quality 18 (visually lossless) – 28 (lower) typical
    public var videoMaxHeight: Int?           // downscale cap, e.g. 720, 1080
    public var videoCodec: VideoCodec?        // nil = default per container
    public var videoMute: Bool                // strip audio track

    // subtitle
    public var subtitleShiftSeconds: Double   // positive delays, negative advances

    // structured data
    public var jsonPretty: Bool               // pretty-print vs. minify on JSON output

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
        pdfImageDPI: Int = 144,
        waitForNetworkIdleSeconds: Double = 1.5,
        audioBitrateKbps: Int? = nil,
        audioSampleRate: Int? = nil,
        audioChannels: AudioChannels? = nil,
        videoCRF: Int? = nil,
        videoMaxHeight: Int? = nil,
        videoCodec: VideoCodec? = nil,
        videoMute: Bool = false,
        subtitleShiftSeconds: Double = 0,
        jsonPretty: Bool = true,
        outputBaseName: String? = nil
    ) {
        self.imageQuality = imageQuality
        self.stripMetadata = stripMetadata
        self.preserveTransparency = preserveTransparency
        self.resizeMaxDimension = resizeMaxDimension
        self.pageSize = pageSize
        self.pageMargins = pageMargins
        self.includeBackground = includeBackground
        self.pdfImageDPI = pdfImageDPI
        self.waitForNetworkIdleSeconds = waitForNetworkIdleSeconds
        self.audioBitrateKbps = audioBitrateKbps
        self.audioSampleRate = audioSampleRate
        self.audioChannels = audioChannels
        self.videoCRF = videoCRF
        self.videoMaxHeight = videoMaxHeight
        self.videoCodec = videoCodec
        self.videoMute = videoMute
        self.subtitleShiftSeconds = subtitleShiftSeconds
        self.jsonPretty = jsonPretty
        self.outputBaseName = outputBaseName
    }

    public static let `default` = ConversionOptions()

    // Codable — custom decoder to tolerate missing keys from older seeds.
    private enum CodingKeys: String, CodingKey {
        case imageQuality, stripMetadata, preserveTransparency, resizeMaxDimension
        case pageSize, pageMargins, includeBackground, pdfImageDPI
        case waitForNetworkIdleSeconds
        case audioBitrateKbps, audioSampleRate, audioChannels
        case videoCRF, videoMaxHeight, videoCodec, videoMute
        case subtitleShiftSeconds, jsonPretty
        case outputBaseName
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.imageQuality = try c.decodeIfPresent(Double.self, forKey: .imageQuality)
        self.stripMetadata = try c.decodeIfPresent(Bool.self, forKey: .stripMetadata) ?? false
        self.preserveTransparency = try c.decodeIfPresent(Bool.self, forKey: .preserveTransparency) ?? true
        self.resizeMaxDimension = try c.decodeIfPresent(Int.self, forKey: .resizeMaxDimension)
        self.pageSize = try c.decodeIfPresent(PageSize.self, forKey: .pageSize) ?? .letter
        self.pageMargins = try c.decodeIfPresent(Double.self, forKey: .pageMargins) ?? 0.75
        self.includeBackground = try c.decodeIfPresent(Bool.self, forKey: .includeBackground) ?? true
        self.pdfImageDPI = try c.decodeIfPresent(Int.self, forKey: .pdfImageDPI) ?? 144
        self.waitForNetworkIdleSeconds = try c.decodeIfPresent(Double.self, forKey: .waitForNetworkIdleSeconds) ?? 1.5
        self.audioBitrateKbps = try c.decodeIfPresent(Int.self, forKey: .audioBitrateKbps)
        self.audioSampleRate = try c.decodeIfPresent(Int.self, forKey: .audioSampleRate)
        self.audioChannels = try c.decodeIfPresent(AudioChannels.self, forKey: .audioChannels)
        self.videoCRF = try c.decodeIfPresent(Int.self, forKey: .videoCRF)
        self.videoMaxHeight = try c.decodeIfPresent(Int.self, forKey: .videoMaxHeight)
        self.videoCodec = try c.decodeIfPresent(VideoCodec.self, forKey: .videoCodec)
        self.videoMute = try c.decodeIfPresent(Bool.self, forKey: .videoMute) ?? false
        self.subtitleShiftSeconds = try c.decodeIfPresent(Double.self, forKey: .subtitleShiftSeconds) ?? 0
        self.jsonPretty = try c.decodeIfPresent(Bool.self, forKey: .jsonPretty) ?? true
        self.outputBaseName = try c.decodeIfPresent(String.self, forKey: .outputBaseName)
    }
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
