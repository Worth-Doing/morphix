import Foundation
import PDFKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import ConversionDomain
import Utilities

/// PDF utilities using PDFKit.
///
///   • `.pdf` → `.png` / `.jpeg` / `.tiff` — rasterize each page at `pdfImageDPI`
///     and write one image per page (`name-1.png`, `name-2.png`, …).
///   • `.pdf` → `.plainText` — extract text across all pages.
///   • `.pdf` → `.pdf` — rewrite through PDFKit (strips editing metadata,
///     often produces smaller files for PDFs with inefficient internal
///     structure).
public struct PDFUtilityAdapter: ConversionAdapter {
    public let id = "pdf.utility"
    public let displayName = "PDF Utilities"

    public init() {}

    public var capabilities: [Capability] {
        [
            Capability(source: .file(.pdf), target: .png),
            Capability(source: .file(.pdf), target: .jpeg),
            Capability(source: .file(.pdf), target: .tiff),
            Capability(source: .file(.pdf), target: .plainText),
            Capability(source: .file(.pdf), target: .pdf)
        ]
    }

    public func convert(context: JobContext) async throws -> ConversionResult {
        let started = Date()
        let job = context.job

        guard case .file(let url, _) = job.source.kind else {
            throw ConversionError.unsupportedConversion(
                source: "\(job.source.kind)", target: job.target.rawValue)
        }

        guard let document = PDFDocument(url: url) else {
            throw ConversionError.fileReadFailed(url.path, underlying: "PDFKit could not open the document.")
        }
        let pageCount = document.pageCount
        guard pageCount > 0 else {
            throw ConversionError.fileReadFailed(url.path, underlying: "PDF has no pages.")
        }

        context.progress(0.05)

        switch job.target {
        case .plainText:
            let text = extractText(from: document)
            let outURL = uniqueOutput(jobID: job.id, source: url, format: .plainText, in: job.destinationDirectory)
            try text.write(to: outURL, atomically: true, encoding: .utf8)
            context.progress(1.0)
            return ConversionResult(
                outputs: [outURL],
                durationSeconds: Date().timeIntervalSince(started),
                adapterID: id
            )

        case .pdf:
            let outURL = uniqueOutput(jobID: job.id, source: url, format: .pdf, in: job.destinationDirectory)
            guard document.write(to: outURL) else {
                throw ConversionError.fileWriteFailed(outURL.path, underlying: "PDFKit rewrite failed.")
            }
            context.progress(1.0)
            return ConversionResult(
                outputs: [outURL],
                durationSeconds: Date().timeIntervalSince(started),
                adapterID: id
            )

        case .png, .jpeg, .tiff:
            return try await rasterizePages(
                document: document,
                job: job,
                sourceURL: url,
                started: started,
                context: context
            )

        default:
            throw ConversionError.unsupportedConversion(
                source: FileFormat.pdf.rawValue, target: job.target.rawValue)
        }
    }

    // MARK: - Text extraction

    private func extractText(from doc: PDFDocument) -> String {
        var parts: [String] = []
        for i in 0..<doc.pageCount {
            if let page = doc.page(at: i), let pageText = page.string, !pageText.isEmpty {
                parts.append(pageText)
            }
        }
        return parts.joined(separator: "\n\n")
    }

    // MARK: - Rasterization

    private func rasterizePages(
        document: PDFDocument,
        job: ConversionJob,
        sourceURL: URL,
        started: Date,
        context: JobContext
    ) async throws -> ConversionResult {
        let dpi = max(72, job.options.pdfImageDPI)
        let scale = CGFloat(dpi) / 72.0
        let pageCount = document.pageCount

        guard let utType = utTypeFor(job.target) else {
            throw ConversionError.invalidOptions("Unsupported rasterization target \(job.target.rawValue).")
        }

        var outputs: [URL] = []

        for i in 0..<pageCount {
            try Task.checkCancellation()
            guard let page = document.page(at: i) else { continue }
            let bounds = page.bounds(for: .mediaBox)
            let pixelSize = CGSize(
                width: bounds.width * scale,
                height: bounds.height * scale
            )

            guard let cgImage = renderPage(page: page, pixelSize: pixelSize, scale: scale) else {
                throw ConversionError.fileReadFailed(sourceURL.path, underlying: "Page \(i + 1) render failed.")
            }

            let pageLabel = pageCount > 1 ? "-\(i + 1)" : ""
            let filename = "\(baseName(from: sourceURL, override: job.options.outputBaseName))\(pageLabel).\(job.target.fileExtension)"
            let outURL = MorphixPaths.uniqueURL(in: job.destinationDirectory, filename: filename)

            guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, utType.identifier as CFString, 1, nil) else {
                throw ConversionError.fileWriteFailed(outURL.path, underlying: "Image destination failed.")
            }

            var properties: [CFString: Any] = [:]
            if job.target == .jpeg, let q = job.options.imageQuality {
                properties[kCGImageDestinationLossyCompressionQuality] = q
            }
            CGImageDestinationAddImage(dest, cgImage, properties as CFDictionary)
            guard CGImageDestinationFinalize(dest) else {
                throw ConversionError.fileWriteFailed(outURL.path, underlying: "Image finalize failed.")
            }

            outputs.append(outURL)
            context.progress(0.1 + 0.9 * Double(i + 1) / Double(pageCount))
        }

        return ConversionResult(
            outputs: outputs,
            durationSeconds: Date().timeIntervalSince(started),
            adapterID: id
        )
    }

    private func renderPage(page: PDFPage, pixelSize: CGSize, scale: CGFloat) -> CGImage? {
        let width = Int(pixelSize.width.rounded())
        let height = Int(pixelSize.height.rounded())
        guard width > 0, height > 0 else { return nil }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        // White background to avoid transparency when rasterizing to JPEG.
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

        ctx.scaleBy(x: scale, y: scale)
        page.draw(with: .mediaBox, to: ctx)

        return ctx.makeImage()
    }

    private func utTypeFor(_ format: FileFormat) -> UTType? {
        switch format {
        case .png:   return .png
        case .jpeg:  return .jpeg
        case .tiff:  return .tiff
        default:     return nil
        }
    }

    private func baseName(from url: URL, override: String?) -> String {
        if let override, !override.isEmpty { return override }
        return url.deletingPathExtension().lastPathComponent
    }

    private func uniqueOutput(
        jobID: String,
        source: URL,
        format: FileFormat,
        in directory: URL
    ) -> URL {
        let base = baseName(from: source, override: nil)
        let filename = "\(base).\(format.fileExtension)"
        return MorphixPaths.uniqueURL(in: directory, filename: filename)
    }
}
