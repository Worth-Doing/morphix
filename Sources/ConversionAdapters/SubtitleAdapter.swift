import Foundation
import ConversionDomain
import Utilities

/// Converts between the common subtitle formats using pure-Swift parsing.
///
///   • `.srt` → `.vtt`
///   • `.vtt` → `.srt`
///   • `.srt` → `.ass`
///   • `.vtt` → `.ass`
///
/// Supports `subtitleShiftSeconds` option (positive delays, negative advances).
/// ASS output uses a default style to remain readable in most players.
public struct SubtitleAdapter: ConversionAdapter {
    public let id = "subtitle.textual"
    public let displayName = "Subtitle Converter"

    public init() {}

    public var capabilities: [Capability] {
        [
            Capability(source: .file(.srt), target: .vtt),
            Capability(source: .file(.vtt), target: .srt),
            Capability(source: .file(.srt), target: .ass),
            Capability(source: .file(.vtt), target: .ass),
            Capability(source: .file(.srt), target: .srt),
            Capability(source: .file(.vtt), target: .vtt)
        ]
    }

    public func convert(context: JobContext) async throws -> ConversionResult {
        let started = Date()
        let job = context.job
        guard case .file(let url, let sourceFormat) = job.source.kind else {
            throw ConversionError.unsupportedConversion(
                source: "\(job.source.kind)", target: job.target.rawValue)
        }

        let raw: String
        do { raw = try String(contentsOf: url, encoding: .utf8) }
        catch {
            // Retry with latin1 for legacy files
            guard let fallback = try? String(contentsOf: url, encoding: .isoLatin1) else {
                throw ConversionError.fileReadFailed(url.path, underlying: error.localizedDescription)
            }
            raw = fallback
        }
        context.progress(0.25)

        var cues: [Cue]
        switch sourceFormat {
        case .srt: cues = parseSRT(raw)
        case .vtt: cues = parseVTT(raw)
        default:
            throw ConversionError.unsupportedConversion(source: sourceFormat.rawValue, target: job.target.rawValue)
        }

        let shift = job.options.subtitleShiftSeconds
        if shift != 0 {
            cues = cues.map { c in
                Cue(index: c.index, start: max(0, c.start + shift), end: max(0, c.end + shift), text: c.text)
            }
        }
        context.progress(0.55)

        let output: String
        switch job.target {
        case .srt: output = renderSRT(cues)
        case .vtt: output = renderVTT(cues)
        case .ass: output = renderASS(cues, baseName: url.deletingPathExtension().lastPathComponent)
        default:
            throw ConversionError.unsupportedConversion(source: sourceFormat.rawValue, target: job.target.rawValue)
        }

        let base = job.options.outputBaseName.flatMap { $0.isEmpty ? nil : $0 }
            ?? url.deletingPathExtension().lastPathComponent
        let outURL = MorphixPaths.uniqueURL(
            in: job.destinationDirectory,
            filename: "\(base).\(job.target.fileExtension)"
        )
        do { try output.write(to: outURL, atomically: true, encoding: .utf8) }
        catch { throw ConversionError.fileWriteFailed(outURL.path, underlying: error.localizedDescription) }

        context.progress(1.0)
        return ConversionResult(
            outputs: [outURL],
            durationSeconds: Date().timeIntervalSince(started),
            adapterID: id
        )
    }

    // MARK: - Cue model

    private struct Cue {
        var index: Int
        var start: Double   // seconds
        var end: Double     // seconds
        var text: String
    }

    // MARK: - SRT

    private func parseSRT(_ content: String) -> [Cue] {
        // Normalize line endings
        let normalized = content
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")

        // BOM strip
        let bomStripped = normalized.hasPrefix("\u{FEFF}")
            ? String(normalized.dropFirst())
            : normalized

        let blocks = bomStripped.components(separatedBy: "\n\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        var cues: [Cue] = []
        var fallbackIndex = 1

        for block in blocks {
            var lines = block.components(separatedBy: "\n")
            // Optional numeric index
            var index = fallbackIndex
            if let first = lines.first, let parsed = Int(first.trimmingCharacters(in: .whitespaces)) {
                index = parsed
                lines.removeFirst()
            }
            guard let timeLine = lines.first else { continue }
            lines.removeFirst()
            guard let (start, end) = parseTimeRange(timeLine, using: ",") else { continue }
            let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            cues.append(Cue(index: index, start: start, end: end, text: text))
            fallbackIndex = index + 1
        }
        return cues
    }

    private func renderSRT(_ cues: [Cue]) -> String {
        cues.enumerated().map { i, c in
            "\(i + 1)\n\(formatTime(c.start, sep: ",")) --> \(formatTime(c.end, sep: ","))\n\(c.text)"
        }
        .joined(separator: "\n\n") + "\n"
    }

    // MARK: - VTT

    private func parseVTT(_ content: String) -> [Cue] {
        let normalized = content
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        var lines = normalized.components(separatedBy: "\n")
        // Drop the WEBVTT header if present
        if let first = lines.first, first.trimmingCharacters(in: .whitespaces).hasPrefix("WEBVTT") {
            lines.removeFirst()
        }
        let body = lines.joined(separator: "\n")
        let blocks = body.components(separatedBy: "\n\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }

        var cues: [Cue] = []
        var idx = 1
        for block in blocks {
            var blockLines = block.components(separatedBy: "\n")
            // Ignore non-cue blocks like NOTE or STYLE
            if let first = blockLines.first, first.hasPrefix("NOTE") || first.hasPrefix("STYLE") {
                continue
            }
            // Optional cue identifier
            if let first = blockLines.first, !first.contains("-->") {
                blockLines.removeFirst()
            }
            guard let timeLine = blockLines.first else { continue }
            blockLines.removeFirst()
            guard let (start, end) = parseTimeRange(timeLine, using: ".") else { continue }
            let text = blockLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            cues.append(Cue(index: idx, start: start, end: end, text: text))
            idx += 1
        }
        return cues
    }

    private func renderVTT(_ cues: [Cue]) -> String {
        var out = "WEBVTT\n\n"
        out += cues.map { c in
            "\(formatTime(c.start, sep: ".")) --> \(formatTime(c.end, sep: "."))\n\(c.text)"
        }
        .joined(separator: "\n\n")
        out += "\n"
        return out
    }

    // MARK: - ASS

    private func renderASS(_ cues: [Cue], baseName: String) -> String {
        let header = """
        [Script Info]
        Title: \(baseName)
        ScriptType: v4.00+
        WrapStyle: 0
        PlayResX: 1280
        PlayResY: 720

        [V4+ Styles]
        Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
        Style: Default,Arial,40,&H00FFFFFF,&H000000FF,&H00000000,&H64000000,0,0,0,0,100,100,0,0,1,2,1,2,20,20,30,1

        [Events]
        Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
        """
        let events = cues.map { c -> String in
            let s = formatASSTime(c.start)
            let e = formatASSTime(c.end)
            let text = c.text
                .replacingOccurrences(of: "\n", with: "\\N")
                .replacingOccurrences(of: "{", with: "\\{")
                .replacingOccurrences(of: "}", with: "\\}")
            return "Dialogue: 0,\(s),\(e),Default,,0,0,0,,\(text)"
        }
        return header + "\n" + events.joined(separator: "\n") + "\n"
    }

    // MARK: - Time helpers

    /// Parses "HH:MM:SS,mmm --> HH:MM:SS,mmm" or ".mmm" variant.
    private func parseTimeRange(_ line: String, using ms: Character) -> (Double, Double)? {
        let parts = line.components(separatedBy: "-->")
        guard parts.count == 2 else { return nil }
        let s = parseTime(parts[0].trimmingCharacters(in: .whitespaces), using: ms)
        let e = parseTime(parts[1].trimmingCharacters(in: .whitespaces), using: ms)
        guard let s, let e else { return nil }
        return (s, e)
    }

    private func parseTime(_ raw: String, using ms: Character) -> Double? {
        // Strip optional cue settings after space (VTT)
        let str = raw.split(separator: " ").first.map(String.init) ?? raw
        let mainParts = str.split(separator: ms, maxSplits: 1, omittingEmptySubsequences: false)
        guard mainParts.count == 2, let milli = Int(mainParts[1]) else {
            // Try no-ms form
            if let hms = parseHMS(str) { return hms }
            return nil
        }
        guard let hms = parseHMS(String(mainParts[0])) else { return nil }
        return hms + Double(milli) / 1000.0
    }

    private func parseHMS(_ str: String) -> Double? {
        let comps = str.split(separator: ":").compactMap { Double($0) }
        switch comps.count {
        case 3: return comps[0] * 3600 + comps[1] * 60 + comps[2]
        case 2: return comps[0] * 60 + comps[1]
        case 1: return comps[0]
        default: return nil
        }
    }

    private func formatTime(_ seconds: Double, sep: Character) -> String {
        let total = max(0, seconds)
        let h = Int(total) / 3600
        let m = (Int(total) % 3600) / 60
        let s = Int(total) % 60
        let ms = Int(round((total - Double(Int(total))) * 1000)) % 1000
        return String(format: "%02d:%02d:%02d\(sep)%03d", h, m, s, ms)
    }

    private func formatASSTime(_ seconds: Double) -> String {
        let total = max(0, seconds)
        let h = Int(total) / 3600
        let m = (Int(total) % 3600) / 60
        let s = Int(total) % 60
        let cs = Int(round((total - Double(Int(total))) * 100)) % 100
        return String(format: "%d:%02d:%02d.%02d", h, m, s, cs)
    }
}
