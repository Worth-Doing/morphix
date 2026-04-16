import Foundation
import UniformTypeIdentifiers
import ImageIO
import ConversionDomain
import Utilities

public struct InspectedFile: Hashable, Sendable {
    public let url: URL
    public let format: FileFormat?
    public let sizeBytes: Int64?
    public let imageDimensions: (width: Int, height: Int)?
    public let mimeType: String?

    public static func == (lhs: InspectedFile, rhs: InspectedFile) -> Bool {
        lhs.url == rhs.url && lhs.format == rhs.format && lhs.sizeBytes == rhs.sizeBytes
            && lhs.imageDimensions?.width == rhs.imageDimensions?.width
            && lhs.imageDimensions?.height == rhs.imageDimensions?.height
            && lhs.mimeType == rhs.mimeType
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(url)
        hasher.combine(format)
        hasher.combine(sizeBytes)
        hasher.combine(imageDimensions?.width)
        hasher.combine(imageDimensions?.height)
        hasher.combine(mimeType)
    }
}

public struct FileInspector: Sendable {
    public init() {}

    public func inspect(_ url: URL) -> InspectedFile {
        let ext = url.pathExtension
        var format = FileFormat.fromExtension(ext)

        if format == nil, let uti = try? url.resourceValues(forKeys: [.contentTypeKey]).contentType {
            format = Self.formatFromUTType(uti)
        }

        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        let size = (attrs?[.size] as? NSNumber)?.int64Value

        var dims: (Int, Int)?
        if format?.family == .image,
           let src = CGImageSourceCreateWithURL(url as CFURL, nil),
           let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
           let w = props[kCGImagePropertyPixelWidth] as? Int,
           let h = props[kCGImagePropertyPixelHeight] as? Int {
            dims = (w, h)
        }

        let mime = format?.utType?.preferredMIMEType

        MorphixLog.inspect.debug("Inspected \(url.lastPathComponent, privacy: .public) as \(format?.rawValue ?? "unknown", privacy: .public)")

        return InspectedFile(
            url: url,
            format: format,
            sizeBytes: size,
            imageDimensions: dims,
            mimeType: mime
        )
    }

    public func makeSourceAsset(from url: URL) -> SourceAsset? {
        let info = inspect(url)
        guard let fmt = info.format else { return nil }
        return SourceAsset(
            kind: .file(url: url, format: fmt),
            displayName: url.lastPathComponent,
            sizeBytes: info.sizeBytes
        )
    }

    private static func formatFromUTType(_ type: UTType) -> FileFormat? {
        for candidate in FileFormat.allCases {
            if let uti = candidate.utType, type.conforms(to: uti) {
                return candidate
            }
        }
        return nil
    }
}
