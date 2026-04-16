import Foundation
import ImageIO
import CoreGraphics
import UniformTypeIdentifiers
import ConversionDomain
import Utilities

public struct ImageAdapter: ConversionAdapter {
    public let id = "image.imageio"
    public let displayName = "Image Converter"

    public var capabilities: [Capability] {
        // Every supported image source → every supported image target (excluding identity).
        let sources: [FileFormat] = [.png, .jpeg, .heic, .webp, .tiff, .gif, .bmp]
        let targets: [FileFormat] = [.png, .jpeg, .heic, .webp, .tiff, .bmp]
        var caps: [Capability] = []
        for s in sources {
            for t in targets where s != t {
                caps.append(Capability(source: .file(s), target: t))
            }
        }
        return caps
    }

    public init() {}

    public func convert(context: JobContext) async throws -> ConversionResult {
        let started = Date()
        let job = context.job

        guard case .file(let url, let sourceFormat) = job.source.kind else {
            throw ConversionError.unsupportedConversion(
                source: "\(job.source.kind)", target: job.target.rawValue)
        }

        context.progress(0.1)
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw ConversionError.fileReadFailed(url.path, underlying: "Could not read image source.")
        }
        guard let cgImage = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
            throw ConversionError.fileReadFailed(url.path, underlying: "Could not decode image.")
        }

        context.progress(0.45)

        let resized = Self.resizeIfNeeded(cgImage, maxDimension: job.options.resizeMaxDimension) ?? cgImage

        guard let targetUTI = Self.destinationUTI(for: job.target) else {
            throw ConversionError.unsupportedConversion(
                source: sourceFormat.rawValue, target: job.target.rawValue)
        }

        let baseName = job.options.outputBaseName
            ?? (url.lastPathComponent as NSString).deletingPathExtension
        let outputURL = MorphixPaths.uniqueURL(
            in: job.destinationDirectory,
            filename: "\(baseName).\(job.target.fileExtension)"
        )

        try FileManager.default.createDirectory(
            at: job.destinationDirectory, withIntermediateDirectories: true)

        guard let dest = CGImageDestinationCreateWithURL(
            outputURL as CFURL, targetUTI, 1, nil
        ) else {
            throw ConversionError.fileWriteFailed(
                outputURL.path, underlying: "Could not create image destination.")
        }

        var properties: [CFString: Any] = [:]

        if let q = job.options.imageQuality, Self.supportsQuality(job.target) {
            properties[kCGImageDestinationLossyCompressionQuality] = max(0, min(1, q))
        }
        if job.options.stripMetadata {
            properties[kCGImageDestinationMetadata] = CGImageMetadataCreateMutable()
        }

        context.progress(0.7)
        CGImageDestinationAddImage(dest, resized, properties as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {
            throw ConversionError.fileWriteFailed(outputURL.path, underlying: "Finalize failed.")
        }
        context.progress(1.0)

        return ConversionResult(
            outputs: [outputURL],
            durationSeconds: Date().timeIntervalSince(started),
            adapterID: id
        )
    }

    private static func destinationUTI(for format: FileFormat) -> CFString? {
        switch format {
        case .png:   return UTType.png.identifier as CFString
        case .jpeg:  return UTType.jpeg.identifier as CFString
        case .heic:  return "public.heic" as CFString
        case .tiff:  return UTType.tiff.identifier as CFString
        case .bmp:   return UTType.bmp.identifier as CFString
        case .webp:  return "org.webmproject.webp" as CFString
        default:     return nil
        }
    }

    private static func supportsQuality(_ format: FileFormat) -> Bool {
        switch format {
        case .jpeg, .heic, .webp: return true
        default:                  return false
        }
    }

    private static func resizeIfNeeded(_ image: CGImage, maxDimension: Int?) -> CGImage? {
        guard let maxDim = maxDimension, maxDim > 0 else { return nil }
        let w = image.width
        let h = image.height
        let longest = max(w, h)
        guard longest > maxDim else { return nil }
        let scale = Double(maxDim) / Double(longest)
        let newW = Int(Double(w) * scale)
        let newH = Int(Double(h) * scale)

        let colorSpace = image.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: newW,
            height: newH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: newW, height: newH))
        return ctx.makeImage()
    }
}
