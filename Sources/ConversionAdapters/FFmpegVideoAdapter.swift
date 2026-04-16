import Foundation
import ConversionDomain
import Utilities

/// Video transcoder built on the system's `ffmpeg` binary. Covers:
///
///   • MP4/MOV/MKV/WebM/AVI/M4V matrix (no identity)
///   • `videoMaxHeight` scales proportionally (keeps aspect ratio, honors
///     even dimensions required by x264/x265)
///   • `videoCodec` overrides codec selection (default per container)
///   • `videoCRF` sets quality (18 visually lossless → 28 low quality)
///   • `videoMute` drops the audio track
///
/// Frame extraction (video → PNG/JPEG) is handled separately by the
/// forthcoming `VideoFramesAdapter`; to keep this adapter focused on
/// transcodes, it does not claim image-family targets.
public struct FFmpegVideoAdapter: ConversionAdapter {
    public let id = "video.ffmpeg"
    public let displayName = "Video Transcoder"

    public init() {}

    public var capabilities: [Capability] {
        let videoFormats: [FileFormat] = [.mp4, .mov, .mkv, .webm, .m4v, .avi]
        var caps: [Capability] = []
        for s in videoFormats {
            for t in videoFormats where s != t {
                caps.append(Capability(source: .file(s), target: t))
            }
        }
        return caps
    }

    public func convert(context: JobContext) async throws -> ConversionResult {
        let started = Date()
        let job = context.job
        guard let ffmpeg = FFmpeg.binary else {
            throw ConversionError.toolMissing("ffmpeg — install with `brew install ffmpeg`.")
        }
        guard case .file(let url, _) = job.source.kind else {
            throw ConversionError.unsupportedConversion(
                source: "\(job.source.kind)", target: job.target.rawValue)
        }

        let base = job.options.outputBaseName.flatMap { $0.isEmpty ? nil : $0 }
            ?? url.deletingPathExtension().lastPathComponent
        let outURL = MorphixPaths.uniqueURL(
            in: job.destinationDirectory,
            filename: "\(base).\(job.target.fileExtension)"
        )

        var args: [String] = ["-i", url.path]

        if let filter = scaleFilter(options: job.options) {
            args.append(contentsOf: ["-vf", filter])
        }

        args.append(contentsOf: videoCodecArguments(target: job.target, options: job.options))
        args.append(contentsOf: audioArguments(target: job.target, options: job.options))

        if job.options.stripMetadata {
            args.append(contentsOf: ["-map_metadata", "-1"])
        }

        // Allow MKV/MP4 containers for streaming-friendly playback.
        switch job.target {
        case .mp4, .mov, .m4v:
            args.append(contentsOf: ["-movflags", "+faststart"])
        default:
            break
        }

        args.append(outURL.path)

        context.log("ffmpeg " + args.map { $0.contains(" ") ? "\"\($0)\"" : $0 }.joined(separator: " "))
        context.progress(0.02)

        let duration = FFmpeg.probeDuration(of: url)
        let summary = try await FFmpeg.run(
            executable: ffmpeg,
            arguments: args,
            durationSeconds: duration,
            progress: { context.progress(max(0.02, $0)) },
            log: context.log
        )

        if summary.exitCode != 0 {
            throw ConversionError.adapterFailed(
                adapterID: id,
                message: "ffmpeg exited with code \(summary.exitCode). \(summary.lastStderrTail)"
            )
        }

        context.progress(1.0)
        return ConversionResult(
            outputs: [outURL],
            durationSeconds: Date().timeIntervalSince(started),
            adapterID: id
        )
    }

    // MARK: - argument composition

    private func scaleFilter(options: ConversionOptions) -> String? {
        guard let max = options.videoMaxHeight, max > 0 else { return nil }
        // Use iw and ih, pick min(1, target/ih) to avoid upscaling; keep
        // dimensions divisible by 2 (x264/x265 requirement) with trunc(.../2)*2.
        return "scale='trunc(iw*min(1,\(max)/ih)/2)*2':'trunc(ih*min(1,\(max)/ih)/2)*2'"
    }

    private func videoCodecArguments(target: FileFormat, options: ConversionOptions) -> [String] {
        let codec: VideoCodec = options.videoCodec ?? defaultCodec(for: target)
        var a: [String] = ["-c:v", codec.ffmpegName]
        if let crf = options.videoCRF {
            a.append(contentsOf: ["-crf", "\(crf)"])
        } else if codec == .av1 {
            a.append(contentsOf: ["-crf", "30"])
        } else {
            a.append(contentsOf: ["-crf", "23"])
        }
        // Smooth playback preset
        if codec == .h264 || codec == .hevc {
            a.append(contentsOf: ["-preset", "medium"])
        }
        return a
    }

    private func audioArguments(target: FileFormat, options: ConversionOptions) -> [String] {
        if options.videoMute {
            return ["-an"]
        }
        // Reuse sensible defaults; MP4/M4V want AAC, WebM wants Opus, MKV is flexible.
        switch target {
        case .webm:
            return ["-c:a", "libopus", "-b:a", "\(options.audioBitrateKbps ?? 128)k"]
        case .mp4, .mov, .m4v:
            return ["-c:a", "aac", "-b:a", "\(options.audioBitrateKbps ?? 160)k"]
        case .mkv:
            return ["-c:a", "copy"]
        case .avi:
            return ["-c:a", "libmp3lame", "-b:a", "\(options.audioBitrateKbps ?? 192)k"]
        default:
            return ["-c:a", "copy"]
        }
    }

    private func defaultCodec(for target: FileFormat) -> VideoCodec {
        switch target {
        case .webm: return .vp9
        case .mp4, .mov, .m4v, .mkv, .avi: return .h264
        default: return .h264
        }
    }
}
