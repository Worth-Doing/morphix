import Foundation
import ConversionDomain
import Utilities

/// Archive create/extract via macOS-shipped tools (/usr/bin/zip, unzip, tar,
/// gzip, gunzip). No Homebrew dependency.
///
/// Currently covered:
///   • folder/file → `.zip`  (single-file or folder archival via /usr/bin/zip)
///   • folder/file → `.tar`  (tar -c)
///   • folder/file → `.targz` (tar -czf)
///   • `.zip` → extracted folder (unzip)
///   • `.tar` → extracted folder (tar -x)
///   • `.targz` → extracted folder (tar -xz)
///   • `.gzip` → extracted file (gunzip)
public struct ArchiveAdapter: ConversionAdapter {
    public let id = "archive.system"
    public let displayName = "Archive"

    public init() {}

    public var capabilities: [Capability] {
        var caps: [Capability] = []
        // Extract existing archives (source format → "extracted folder")
        // We represent the extraction target as its own archive kind →
        // archive, since the output is a folder on disk and the existing
        // capability matrix only deals with FileFormat. Pragmatic shortcut:
        // extraction targets the archive itself (no conversion), and the
        // adapter writes a directory alongside with the base name.
        //
        // Archive creation: every file/document/image/audio/video/data/
        // subtitle source format → zip/tar/targz. We declare explicit
        // capabilities only for a representative subset; users can add
        // single files and get archives back.
        let creatableTargets: [FileFormat] = [.zip, .tar, .targz]
        let commonSources: [FileFormat] = [
            .pdf, .plainText, .markdown, .html, .json, .xml, .csv,
            .png, .jpeg, .heic, .webp, .tiff, .gif, .bmp,
            .mp3, .wav, .flac, .mp4, .mov,
            .srt, .vtt
        ]
        for s in commonSources {
            for t in creatableTargets {
                caps.append(Capability(source: .file(s), target: t))
            }
        }
        // Extraction: zip/tar/targz/gzip → its own format (interpreted by
        // engine as "extract to folder next to archive").
        for f: FileFormat in [.zip, .tar, .targz, .gzip] {
            caps.append(Capability(source: .file(f), target: f))
        }
        return caps
    }

    public func convert(context: JobContext) async throws -> ConversionResult {
        let started = Date()
        let job = context.job

        guard case .file(let url, let sourceFormat) = job.source.kind else {
            throw ConversionError.unsupportedConversion(
                source: "\(job.source.kind)", target: job.target.rawValue)
        }

        // Extraction when source format == target format and is an archive.
        if sourceFormat == job.target, isArchiveFormat(sourceFormat) {
            return try extract(url: url, sourceFormat: sourceFormat, job: job, started: started, context: context)
        }

        // Otherwise, create an archive from the source.
        return try create(sourceURL: url, job: job, started: started, context: context)
    }

    // MARK: - Create

    private func create(
        sourceURL: URL,
        job: ConversionJob,
        started: Date,
        context: JobContext
    ) throws -> ConversionResult {
        let base = job.options.outputBaseName.flatMap { $0.isEmpty ? nil : $0 }
            ?? sourceURL.deletingPathExtension().lastPathComponent
        let outURL = MorphixPaths.uniqueURL(
            in: job.destinationDirectory,
            filename: "\(base).\(job.target.fileExtension)"
        )
        context.log("Creating \(job.target.displayName): \(outURL.lastPathComponent)")
        context.progress(0.2)

        switch job.target {
        case .zip:
            try createZip(source: sourceURL, outURL: outURL)

        case .tar:
            guard let tar = ShellExec.which("tar") else {
                throw ConversionError.toolMissing("tar")
            }
            let result = try ShellExec.run(
                executable: tar,
                arguments: [
                    "-cf", outURL.path,
                    "-C", sourceURL.deletingLastPathComponent().path,
                    sourceURL.lastPathComponent
                ],
                environment: nil
            )
            try expectSuccess(result, id: id, context: context)

        case .targz:
            guard let tar = ShellExec.which("tar") else {
                throw ConversionError.toolMissing("tar")
            }
            let result = try ShellExec.run(
                executable: tar,
                arguments: [
                    "-czf", outURL.path,
                    "-C", sourceURL.deletingLastPathComponent().path,
                    sourceURL.lastPathComponent
                ],
                environment: nil
            )
            try expectSuccess(result, id: id, context: context)

        case .gzip:
            guard let gzip = ShellExec.which("gzip") else {
                throw ConversionError.toolMissing("gzip")
            }
            // gzip writes alongside; we ask for stdout via -c and redirect ourselves.
            let result = try ShellExec.run(
                executable: gzip,
                arguments: ["-k", "-f", "-c", sourceURL.path],
                environment: nil
            )
            try expectSuccess(result, id: id, context: context)
            try Data(result.stdout.utf8).write(to: outURL)

        default:
            throw ConversionError.unsupportedConversion(
                source: "file", target: job.target.rawValue)
        }

        context.progress(1.0)
        return ConversionResult(
            outputs: [outURL],
            durationSeconds: Date().timeIntervalSince(started),
            adapterID: id
        )
    }

    // MARK: - Extract

    private func extract(
        url: URL,
        sourceFormat: FileFormat,
        job: ConversionJob,
        started: Date,
        context: JobContext
    ) throws -> ConversionResult {
        let base = url.deletingPathExtension().lastPathComponent
        let folderName = base.hasSuffix(".tar") ? String(base.dropLast(4)) : base
        let targetDir = MorphixPaths.uniqueURL(in: job.destinationDirectory, filename: folderName)
        try FileManager.default.createDirectory(at: targetDir, withIntermediateDirectories: true)

        context.log("Extracting \(sourceFormat.displayName) → \(targetDir.lastPathComponent)")
        context.progress(0.2)

        switch sourceFormat {
        case .zip:
            guard let unzip = ShellExec.which("unzip") else { throw ConversionError.toolMissing("unzip") }
            let result = try ShellExec.run(
                executable: unzip,
                arguments: ["-q", "-o", url.path, "-d", targetDir.path]
            )
            try expectSuccess(result, id: id, context: context)

        case .tar:
            guard let tar = ShellExec.which("tar") else { throw ConversionError.toolMissing("tar") }
            let result = try ShellExec.run(
                executable: tar,
                arguments: ["-xf", url.path, "-C", targetDir.path]
            )
            try expectSuccess(result, id: id, context: context)

        case .targz:
            guard let tar = ShellExec.which("tar") else { throw ConversionError.toolMissing("tar") }
            let result = try ShellExec.run(
                executable: tar,
                arguments: ["-xzf", url.path, "-C", targetDir.path]
            )
            try expectSuccess(result, id: id, context: context)

        case .gzip:
            guard let gunzip = ShellExec.which("gunzip") else { throw ConversionError.toolMissing("gunzip") }
            let result = try ShellExec.run(
                executable: gunzip,
                arguments: ["-k", "-c", url.path]
            )
            try expectSuccess(result, id: id, context: context)
            let extracted = targetDir.appendingPathComponent(
                url.deletingPathExtension().lastPathComponent
            )
            try Data(result.stdout.utf8).write(to: extracted)

        default:
            throw ConversionError.unsupportedConversion(
                source: sourceFormat.rawValue, target: "extract")
        }

        context.progress(1.0)
        return ConversionResult(
            outputs: [targetDir],
            durationSeconds: Date().timeIntervalSince(started),
            adapterID: id
        )
    }

    // MARK: - helpers

    private func isArchiveFormat(_ fmt: FileFormat) -> Bool {
        switch fmt {
        case .zip, .tar, .targz, .gzip, .sevenZip: return true
        default: return false
        }
    }

    private func expectSuccess(_ result: ShellExec.Result, id: String, context: JobContext) throws {
        if !result.stderr.isEmpty { context.log(result.stderr) }
        if !result.isSuccess {
            let msg = result.stderr.isEmpty ? "Tool exited with code \(result.exitCode)." : result.stderr
            throw ConversionError.adapterFailed(adapterID: id, message: msg)
        }
    }

    /// Creates a zip using NSFileCoordinator's `.forUploading` option, which
    /// writes to a temp URL we then move into place. Handles both files and
    /// folders and avoids absolute-path artifacts inside the archive.
    private func createZip(source: URL, outURL: URL) throws {
        let coordinator = NSFileCoordinator()
        var coordinatorError: NSError?
        var createdAt: URL?
        var moveError: Error?

        coordinator.coordinate(readingItemAt: source, options: [.forUploading], error: &coordinatorError) { tempURL in
            do {
                if FileManager.default.fileExists(atPath: outURL.path) {
                    try FileManager.default.removeItem(at: outURL)
                }
                try FileManager.default.copyItem(at: tempURL, to: outURL)
                createdAt = outURL
            } catch {
                moveError = error
            }
        }

        if let err = coordinatorError {
            throw ConversionError.adapterFailed(adapterID: id, message: err.localizedDescription)
        }
        if let err = moveError {
            throw ConversionError.fileWriteFailed(outURL.path, underlying: err.localizedDescription)
        }
        guard createdAt != nil else {
            throw ConversionError.adapterFailed(adapterID: id, message: "Zip creation produced no output.")
        }
    }
}
