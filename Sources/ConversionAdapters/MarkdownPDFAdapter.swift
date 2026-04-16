import Foundation
import ConversionDomain
import Utilities

public struct MarkdownPDFAdapter: ConversionAdapter {
    public let id = "markdown.pdf"
    public let displayName = "Markdown → PDF"

    public var capabilities: [Capability] {
        [Capability(source: .file(.markdown), target: .pdf),
         Capability(source: .file(.plainText), target: .pdf),
         Capability(source: .file(.html), target: .pdf)]
    }

    public init() {}

    public func convert(context: JobContext) async throws -> ConversionResult {
        let started = Date()
        let job = context.job

        guard case .file(let url, let format) = job.source.kind else {
            throw ConversionError.unsupportedConversion(
                source: "\(job.source.kind)", target: job.target.rawValue
            )
        }

        context.progress(0.05)
        let raw: String
        do {
            raw = try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw ConversionError.fileReadFailed(url.path, underlying: error.localizedDescription)
        }

        let html: String
        switch format {
        case .markdown, .plainText:
            let title = (url.lastPathComponent as NSString).deletingPathExtension
            html = MarkdownHTML.render(markdown: raw, title: title)
        case .html:
            // If already a full HTML document, use as-is; otherwise wrap with styling.
            if raw.lowercased().contains("<html") {
                html = raw
            } else {
                html = MarkdownHTML.wrap(body: raw, title: (url.lastPathComponent as NSString).deletingPathExtension)
            }
        default:
            throw ConversionError.unsupportedConversion(
                source: format.rawValue, target: job.target.rawValue
            )
        }

        context.progress(0.35)
        context.log("Rendering HTML to PDF…")

        let baseName = job.options.outputBaseName
            ?? (url.lastPathComponent as NSString).deletingPathExtension
        let outputURL = MorphixPaths.uniqueURL(
            in: job.destinationDirectory,
            filename: "\(baseName).\(FileFormat.pdf.fileExtension)"
        )

        #if canImport(WebKit)
        let pageSize = CGSize(
            width: job.options.pageSize.pointsWidth,
            height: job.options.pageSize.pointsHeight
        )

        let data = try await MainActor.run {
            WebPDFRenderer(pageSize: pageSize)
        }.render(html: html, baseURL: url.deletingLastPathComponent(), settleSeconds: 0.3)

        context.progress(0.9)

        do {
            try FileManager.default.createDirectory(
                at: job.destinationDirectory, withIntermediateDirectories: true)
            try data.write(to: outputURL)
        } catch {
            throw ConversionError.fileWriteFailed(outputURL.path, underlying: error.localizedDescription)
        }
        context.progress(1.0)

        return ConversionResult(
            outputs: [outputURL],
            durationSeconds: Date().timeIntervalSince(started),
            adapterID: id
        )
        #else
        throw ConversionError.unknown("WebKit not available on this platform.")
        #endif
    }
}
