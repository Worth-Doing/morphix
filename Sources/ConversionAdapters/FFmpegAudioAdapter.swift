import Foundation
import ConversionDomain
import Utilities

/// Audio transcoder built on the system's `ffmpeg` binary. Supports the full
/// audio family matrix plus "extract audio from video" (MP4/MOV/MKV/WebM/
/// AVI/M4V → MP3/WAV/M4A/AAC/FLAC/AIFF).
///
/// Quality controls:
///   • `audioBitrateKbps` — CBR for lossy codecs (e.g. 192)
///   • `audioSampleRate` — Hz (e.g. 44100)
///   • `audioChannels`   — mono / stereo
///
/// Progress is streamed from ffmpeg's stderr, gated on ffprobe-reported
/// source duration (falls back to 0→1 without granular updates when probing
/// fails).
public struct FFmpegAudioAdapter: ConversionAdapter {
    public let id = "audio.ffmpeg"
    public let displayName = "Audio Transcoder"

    public init() {}

    public var capabilities: [Capability] {
        let audioFormats: [FileFormat] = [.mp3, .wav, .m4a, .aac, .flac, .ogg, .aiff]
        let videoFormats: [FileFormat] = [.mp4, .mov, .mkv, .webm, .m4v, .avi]
        var caps: [Capability] = []
        // Audio ↔ audio (no identity)
        for s in audioFormats {
            for t in audioFormats where s != t {
                caps.append(Capability(source: .file(s), target: t))
            }
        }
        // Extract audio from video
        for s in videoFormats {
            for t in audioFormats {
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

        var args: [String] = ["-i", url.path, "-vn"]  // -vn: drop any video track
        args.append(contentsOf: codecArguments(for: job.target, options: job.options))
        args.append(contentsOf: channelAndRateArguments(options: job.options))
        if job.options.stripMetadata {
            args.append(contentsOf: ["-map_metadata", "-1"])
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

    private func codecArguments(for target: FileFormat, options: ConversionOptions) -> [String] {
        switch target {
        case .mp3:
            var a: [String] = ["-c:a", "libmp3lame"]
            if let b = options.audioBitrateKbps {
                a.append(contentsOf: ["-b:a", "\(b)k"])
            } else {
                a.append(contentsOf: ["-qscale:a", "2"])  // VBR ~190 kbps
            }
            return a
        case .m4a, .aac:
            var a: [String] = ["-c:a", "aac"]
            a.append(contentsOf: ["-b:a", "\(options.audioBitrateKbps ?? 192)k"])
            return a
        case .flac:
            return ["-c:a", "flac", "-compression_level", "5"]
        case .wav:
            return ["-c:a", "pcm_s16le"]
        case .aiff:
            return ["-c:a", "pcm_s16be"]
        case .ogg:
            var a: [String] = ["-c:a", "libvorbis"]
            if let b = options.audioBitrateKbps {
                a.append(contentsOf: ["-b:a", "\(b)k"])
            } else {
                a.append(contentsOf: ["-qscale:a", "5"])
            }
            return a
        default:
            return []
        }
    }

    private func channelAndRateArguments(options: ConversionOptions) -> [String] {
        var a: [String] = []
        if let ch = options.audioChannels {
            a.append(contentsOf: ["-ac", ch == .mono ? "1" : "2"])
        }
        if let rate = options.audioSampleRate {
            a.append(contentsOf: ["-ar", "\(rate)"])
        }
        return a
    }
}
