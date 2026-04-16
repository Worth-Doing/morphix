import Foundation
import Utilities

/// Lightweight async wrapper around the ffmpeg CLI with stderr streaming for
/// real-time progress. ffmpeg is expected to be available on PATH or in one
/// of the standard homebrew/system locations; discovery is lazy — callers
/// may choose to report `.toolMissing("ffmpeg")` before invoking `run`.
public enum FFmpeg {
    public static var binary: URL? { ShellExec.which("ffmpeg") }
    public static var probeBinary: URL? { ShellExec.which("ffprobe") }

    public struct RunSummary: Sendable {
        public let exitCode: Int32
        public let lastStderrTail: String
    }

    /// Runs ffmpeg with the given arguments and streams stderr line-by-line
    /// to `log`. If `durationSeconds` is provided, stderr lines matching the
    /// `time=HH:MM:SS.mm` progress pattern are parsed to call `progress`.
    public static func run(
        executable: URL,
        arguments: [String],
        durationSeconds: Double?,
        progress: @escaping @Sendable (Double) -> Void,
        log: @escaping @Sendable (String) -> Void
    ) async throws -> RunSummary {
        let tail = StderrTail(limit: 20)

        return try await withCheckedThrowingContinuation { (cont: CheckedContinuation<RunSummary, Error>) in
            let process = Process()
            process.executableURL = executable
            // -y = overwrite without prompting; -hide_banner = trim startup noise
            process.arguments = ["-y", "-hide_banner"] + arguments

            let stderrPipe = Pipe()
            let stdoutPipe = Pipe()
            process.standardError = stderrPipe
            process.standardOutput = stdoutPipe

            stderrPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                guard !data.isEmpty, let str = String(data: data, encoding: .utf8) else { return }
                // ffmpeg separates progress using \r, not \n
                let normalized = str.replacingOccurrences(of: "\r", with: "\n")
                for line in normalized.split(separator: "\n", omittingEmptySubsequences: true) {
                    let lineStr = String(line)
                    log(lineStr)
                    if let duration = durationSeconds,
                       let current = Self.parseTime(from: lineStr),
                       duration > 0 {
                        let p = max(0, min(1, current / duration))
                        progress(p)
                    }
                    tail.append(lineStr)
                }
            }

            stdoutPipe.fileHandleForReading.readabilityHandler = { _ in
                // drain — ffmpeg writes main diagnostics to stderr
            }

            process.terminationHandler = { proc in
                stderrPipe.fileHandleForReading.readabilityHandler = nil
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                cont.resume(returning: RunSummary(
                    exitCode: proc.terminationStatus,
                    lastStderrTail: tail.snapshot().joined(separator: "\n")
                ))
            }

            do {
                try process.run()
            } catch {
                cont.resume(throwing: error)
            }
        }
    }

    /// Lock-guarded rolling tail buffer shared between the stderr reader
    /// and the termination handler (each on its own background queue).
    private final class StderrTail: @unchecked Sendable {
        private var lines: [String] = []
        private let lock = NSLock()
        let limit: Int

        init(limit: Int) { self.limit = limit }

        func append(_ line: String) {
            lock.lock(); defer { lock.unlock() }
            if lines.count >= limit { lines.removeFirst() }
            lines.append(line)
        }

        func snapshot() -> [String] {
            lock.lock(); defer { lock.unlock() }
            return lines
        }
    }

    /// Parses the current transcoded time (seconds) from an ffmpeg stderr
    /// status line like `frame= 123 fps= 28 time=00:00:04.10 …`.
    static func parseTime(from line: String) -> Double? {
        guard let range = line.range(of: "time=") else { return nil }
        let rest = line[range.upperBound...]
        let token = rest.prefix { !$0.isWhitespace }
        let parts = token.split(separator: ":")
        guard parts.count == 3 else { return nil }
        guard let h = Double(parts[0]), let m = Double(parts[1]), let s = Double(parts[2]) else { return nil }
        return h * 3600 + m * 60 + s
    }

    /// Probes media duration using ffprobe; returns nil if unavailable.
    public static func probeDuration(of url: URL) -> Double? {
        guard let probe = probeBinary else { return nil }
        guard let res = try? ShellExec.run(
            executable: probe,
            arguments: [
                "-v", "error",
                "-show_entries", "format=duration",
                "-of", "default=noprint_wrappers=1:nokey=1",
                url.path
            ]
        ) else { return nil }
        return Double(res.stdout.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
