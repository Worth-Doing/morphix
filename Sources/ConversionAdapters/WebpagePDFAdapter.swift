import Foundation
import ConversionDomain
import Utilities

public struct WebpagePDFAdapter: ConversionAdapter {
    public let id = "webpage.pdf"
    public let displayName = "Webpage → PDF"

    public var capabilities: [Capability] {
        [Capability(source: .webpage, target: .pdf)]
    }

    public init() {}

    public func convert(context: JobContext) async throws -> ConversionResult {
        let started = Date()
        let job = context.job

        guard case .webpage(let url) = job.source.kind else {
            throw ConversionError.unsupportedConversion(
                source: "\(job.source.kind)", target: job.target.rawValue
            )
        }

        context.progress(0.1)
        context.log("Loading \(url.absoluteString)…")

        #if canImport(WebKit)
        let pageSize = CGSize(
            width: job.options.pageSize.pointsWidth,
            height: job.options.pageSize.pointsHeight
        )

        let data: Data
        do {
            let renderer = await MainActor.run { WebPDFRenderer(pageSize: pageSize) }
            data = try await renderer.render(url: url, settleSeconds: job.options.waitForNetworkIdleSeconds)
        } catch {
            throw ConversionError.webRenderFailed(error.localizedDescription)
        }
        context.progress(0.85)

        let baseName = job.options.outputBaseName
            ?? Self.sanitize(url.host ?? "webpage")
        let outputURL = MorphixPaths.uniqueURL(
            in: job.destinationDirectory,
            filename: "\(baseName).\(FileFormat.pdf.fileExtension)"
        )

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

    private static func sanitize(_ s: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(.init(charactersIn: "-._"))
        return String(s.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" })
    }
}
