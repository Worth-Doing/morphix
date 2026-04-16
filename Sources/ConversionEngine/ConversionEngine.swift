import Foundation
import ConversionDomain
import ConversionAdapters
import Utilities

public final class ConversionEngine: @unchecked Sendable {
    private let adapters: [ConversionAdapter]

    public init(adapters: [ConversionAdapter]) {
        self.adapters = adapters
    }

    public static func defaultEngine() -> ConversionEngine {
        ConversionEngine(adapters: [
            MarkdownPDFAdapter(),
            MarkdownHTMLAdapter(),
            WebpagePDFAdapter(),
            PDFUtilityAdapter(),
            ImageAdapter(),
            StructuredDataAdapter(),
            SubtitleAdapter(),
            ArchiveAdapter(),
            FFmpegAudioAdapter(),
            FFmpegVideoAdapter()
        ])
    }

    public func supportedTargets(for kind: SourceKind) -> [FileFormat] {
        var seen: Set<FileFormat> = []
        var out: [FileFormat] = []
        for adapter in adapters {
            for target in adapter.supportedTargets(for: kind) where !seen.contains(target) {
                seen.insert(target)
                out.append(target)
            }
        }
        return out.sorted { $0.displayName < $1.displayName }
    }

    public func adapter(for source: SourceKind, target: FileFormat) -> ConversionAdapter? {
        adapters.first { $0.supports(source: source, target: target) }
    }

    /// Runs one job, producing a ConversionResult or throwing ConversionError.
    public func run(
        job: ConversionJob,
        workspace: URL,
        progress: @Sendable @escaping (Double) -> Void,
        log: @Sendable @escaping (String) -> Void
    ) async throws -> ConversionResult {
        guard let adapter = adapter(for: job.source.kind, target: job.target) else {
            throw ConversionError.adapterNotFound
        }
        MorphixLog.engine.info("Dispatching \(job.id, privacy: .public) to \(adapter.id, privacy: .public)")
        log("Using \(adapter.displayName)")
        let context = JobContext(job: job, workspace: workspace, progress: progress, log: log)
        return try await adapter.convert(context: context)
    }
}
