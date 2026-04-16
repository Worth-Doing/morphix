import Foundation
import ConversionDomain
import Utilities

public actor PresetStore {
    private let fileURL: URL
    private var presets: [Preset] = []
    private var loaded = false

    /// Seed presets all use this ID prefix so we can refresh them on launch
    /// without clobbering user-created custom presets.
    private static let builtinPrefix = "builtin."

    /// Names used by the original 4 seed presets (pre-expansion).
    /// We clear these once so users who already have presets.json pick up
    /// the expanded library on next launch.
    private static let legacyBuiltinNames: Set<String> = [
        "Markdown → Print-ready PDF",
        "HEIC → JPG (high quality)",
        "PNG → WebP",
        "Webpage → PDF (clean)"
    ]

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let dir = (try? MorphixPaths.applicationSupport())
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.fileURL = dir.appendingPathComponent("presets.json")
        }
    }

    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true

        var existing: [Preset] = []
        if FileManager.default.fileExists(atPath: fileURL.path) {
            do {
                let data = try Data(contentsOf: fileURL)
                existing = try JSONDecoder.morphix.decode([Preset].self, from: data)
            } catch {
                MorphixLog.store.error("PresetStore load failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        // Preserve user-created presets. Drop all previous builtins and
        // any lingering legacy-named seeds so the new library takes over.
        let userPresets = existing.filter { preset in
            !preset.id.hasPrefix(Self.builtinPrefix)
                && !Self.legacyBuiltinNames.contains(preset.name)
        }

        presets = Self.defaults + userPresets
        persist()
    }

    private func persist() {
        do {
            let data = try JSONEncoder.morphix.encode(presets)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            MorphixLog.store.error("PresetStore save failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func snapshot() -> [Preset] {
        loadIfNeeded()
        return presets
    }

    public func add(_ preset: Preset) {
        loadIfNeeded()
        presets.append(preset)
        persist()
    }

    public func update(_ preset: Preset) {
        loadIfNeeded()
        if let i = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[i] = preset
            persist()
        }
    }

    public func delete(id: String) {
        loadIfNeeded()
        presets.removeAll { $0.id == id }
        persist()
    }

    public func matching(_ kind: SourceKind) -> [Preset] {
        snapshot().filter { $0.matcher.matches(kind) }
    }

    // MARK: - Built-in preset library
    //
    // All built-ins share the `builtin.` ID prefix. Any preset without that
    // prefix is treated as a user preset and preserved across upgrades.
    // To make seeding idempotent we also pin `createdAt` to a fixed epoch.

    public static var defaults: [Preset] {
        documentPresets
            + webpagePresets
            + pdfUtilityPresets
            + dataPresets
            + subtitlePresets
            + archivePresets
            + audioPresets
            + videoPresets
            + imageFamilyPresets
            + imagePairPresets
    }

    // MARK: PDF utilities

    private static var pdfUtilityPresets: [Preset] {
        [
            seed("pdf-to-png", "PDF → PNG (144 DPI, one image per page)",
                 symbol: "doc.on.doc",
                 matcher: .anyFileFormat(.pdf), target: .png,
                 options: .init(pdfImageDPI: 144)),

            seed("pdf-to-png-hi", "PDF → PNG (300 DPI, print quality)",
                 symbol: "doc.on.doc.fill",
                 matcher: .anyFileFormat(.pdf), target: .png,
                 options: .init(pdfImageDPI: 300)),

            seed("pdf-to-jpg", "PDF → JPG (144 DPI, share friendly)",
                 symbol: "photo",
                 matcher: .anyFileFormat(.pdf), target: .jpeg,
                 options: .init(imageQuality: 0.88, pdfImageDPI: 144)),

            seed("pdf-to-tiff", "PDF → TIFF (300 DPI, archival)",
                 symbol: "photo.stack",
                 matcher: .anyFileFormat(.pdf), target: .tiff,
                 options: .init(pdfImageDPI: 300)),

            seed("pdf-extract-text", "PDF → Plain Text (extract)",
                 symbol: "text.alignleft",
                 matcher: .anyFileFormat(.pdf), target: .plainText,
                 options: .default),

            seed("pdf-rewrite", "PDF → PDF (rewrite / slim)",
                 symbol: "doc.text.magnifyingglass",
                 matcher: .anyFileFormat(.pdf), target: .pdf,
                 options: .default)
        ]
    }

    // MARK: Structured data

    private static var dataPresets: [Preset] {
        [
            seed("json-pretty", "JSON → JSON (pretty-print, sorted keys)",
                 symbol: "curlybraces",
                 matcher: .anyFileFormat(.json), target: .json,
                 options: .init(jsonPretty: true)),
            seed("json-minify", "JSON → JSON (minify)",
                 symbol: "text.justify",
                 matcher: .anyFileFormat(.json), target: .json,
                 options: .init(jsonPretty: false)),
            seed("json-to-xml", "JSON → XML",
                 symbol: "chevron.left.forwardslash.chevron.right",
                 matcher: .anyFileFormat(.json), target: .xml,
                 options: .default),
            seed("xml-to-json", "XML → JSON",
                 symbol: "curlybraces",
                 matcher: .anyFileFormat(.xml), target: .json,
                 options: .init(jsonPretty: true)),
            seed("json-to-csv", "JSON array → CSV",
                 symbol: "tablecells",
                 matcher: .anyFileFormat(.json), target: .csv,
                 options: .default),
            seed("csv-to-json", "CSV → JSON array",
                 symbol: "curlybraces",
                 matcher: .anyFileFormat(.csv), target: .json,
                 options: .init(jsonPretty: true)),
            seed("md-to-html", "Markdown → HTML (styled)",
                 symbol: "curlybraces.square",
                 matcher: .anyFileFormat(.markdown), target: .html,
                 options: .default)
        ]
    }

    // MARK: Subtitles

    private static var subtitlePresets: [Preset] {
        [
            seed("srt-to-vtt", "SRT → WebVTT",
                 symbol: "captions.bubble",
                 matcher: .anyFileFormat(.srt), target: .vtt,
                 options: .default),
            seed("vtt-to-srt", "WebVTT → SRT",
                 symbol: "captions.bubble",
                 matcher: .anyFileFormat(.vtt), target: .srt,
                 options: .default),
            seed("srt-to-ass", "SRT → ASS (styled)",
                 symbol: "captions.bubble.fill",
                 matcher: .anyFileFormat(.srt), target: .ass,
                 options: .default),
            seed("vtt-to-ass", "WebVTT → ASS (styled)",
                 symbol: "captions.bubble.fill",
                 matcher: .anyFileFormat(.vtt), target: .ass,
                 options: .default),
            seed("srt-shift-plus-1", "SRT timing +1s (delay)",
                 symbol: "clock.arrow.circlepath",
                 matcher: .anyFileFormat(.srt), target: .srt,
                 options: .init(subtitleShiftSeconds: 1.0)),
            seed("srt-shift-minus-1", "SRT timing −1s (advance)",
                 symbol: "clock.arrow.circlepath",
                 matcher: .anyFileFormat(.srt), target: .srt,
                 options: .init(subtitleShiftSeconds: -1.0))
        ]
    }

    // MARK: Archives

    private static var archivePresets: [Preset] {
        [
            seed("zip-folder", "Any file → ZIP (one archive)",
                 symbol: "archivebox",
                 matcher: .anyInFamily(.document), target: .zip,
                 options: .default),
            seed("tar-gz-folder", "Any file → tar.gz",
                 symbol: "archivebox",
                 matcher: .anyInFamily(.document), target: .targz,
                 options: .default),
            seed("unzip", "ZIP → Extract folder",
                 symbol: "archivebox.circle",
                 matcher: .anyFileFormat(.zip), target: .zip,
                 options: .default),
            seed("untar", "tar → Extract folder",
                 symbol: "archivebox.circle",
                 matcher: .anyFileFormat(.tar), target: .tar,
                 options: .default),
            seed("untargz", "tar.gz → Extract folder",
                 symbol: "archivebox.circle",
                 matcher: .anyFileFormat(.targz), target: .targz,
                 options: .default)
        ]
    }

    // MARK: Audio

    private static var audioPresets: [Preset] {
        [
            seed("audio-mp3-192", "Any audio → MP3 (192 kbps stereo)",
                 symbol: "waveform",
                 matcher: .anyInFamily(.audio), target: .mp3,
                 options: .init(audioBitrateKbps: 192, audioSampleRate: 44100, audioChannels: .stereo)),

            seed("audio-mp3-320", "Any audio → MP3 (320 kbps high quality)",
                 symbol: "waveform",
                 matcher: .anyInFamily(.audio), target: .mp3,
                 options: .init(audioBitrateKbps: 320, audioSampleRate: 44100, audioChannels: .stereo)),

            seed("audio-m4a-192", "Any audio → M4A/AAC (192 kbps)",
                 symbol: "waveform.circle",
                 matcher: .anyInFamily(.audio), target: .m4a,
                 options: .init(audioBitrateKbps: 192, audioSampleRate: 44100, audioChannels: .stereo)),

            seed("audio-flac", "Any audio → FLAC (lossless)",
                 symbol: "waveform.path.ecg",
                 matcher: .anyInFamily(.audio), target: .flac,
                 options: .init(audioSampleRate: 44100, audioChannels: .stereo)),

            seed("audio-wav-16", "Any audio → WAV (16-bit PCM)",
                 symbol: "waveform",
                 matcher: .anyInFamily(.audio), target: .wav,
                 options: .init(audioSampleRate: 44100, audioChannels: .stereo)),

            seed("audio-mono-podcast", "Any audio → MP3 mono podcast (96 kbps)",
                 symbol: "mic",
                 matcher: .anyInFamily(.audio), target: .mp3,
                 options: .init(audioBitrateKbps: 96, audioSampleRate: 44100, audioChannels: .mono)),

            seed("video-extract-mp3", "Any video → MP3 (extract audio, 192 kbps)",
                 symbol: "music.note",
                 matcher: .anyInFamily(.video), target: .mp3,
                 options: .init(audioBitrateKbps: 192, audioSampleRate: 44100, audioChannels: .stereo)),

            seed("video-extract-m4a", "Any video → M4A (extract audio, 192 kbps)",
                 symbol: "music.note",
                 matcher: .anyInFamily(.video), target: .m4a,
                 options: .init(audioBitrateKbps: 192, audioSampleRate: 44100, audioChannels: .stereo)),

            seed("video-extract-flac", "Any video → FLAC (extract audio, lossless)",
                 symbol: "music.note.house",
                 matcher: .anyInFamily(.video), target: .flac,
                 options: .init(audioSampleRate: 48000, audioChannels: .stereo))
        ]
    }

    // MARK: Video

    private static var videoPresets: [Preset] {
        [
            seed("video-mp4-web", "Any video → MP4 (web, 1080p, H.264)",
                 symbol: "film",
                 matcher: .anyInFamily(.video), target: .mp4,
                 options: .init(videoCRF: 23, videoMaxHeight: 1080, videoCodec: .h264)),

            seed("video-mp4-720", "Any video → MP4 (720p, H.264 small)",
                 symbol: "film",
                 matcher: .anyInFamily(.video), target: .mp4,
                 options: .init(videoCRF: 24, videoMaxHeight: 720, videoCodec: .h264)),

            seed("video-mp4-hevc", "Any video → MP4 (1080p, HEVC)",
                 symbol: "film.stack",
                 matcher: .anyInFamily(.video), target: .mp4,
                 options: .init(videoCRF: 26, videoMaxHeight: 1080, videoCodec: .hevc)),

            seed("video-mov-apple", "Any video → MOV (for Apple devices, 1080p H.264)",
                 symbol: "appletv",
                 matcher: .anyInFamily(.video), target: .mov,
                 options: .init(audioBitrateKbps: 192, videoCRF: 22, videoMaxHeight: 1080, videoCodec: .h264)),

            seed("video-webm-vp9", "Any video → WebM (VP9, 1080p)",
                 symbol: "globe",
                 matcher: .anyInFamily(.video), target: .webm,
                 options: .init(audioBitrateKbps: 128, videoCRF: 32, videoMaxHeight: 1080, videoCodec: .vp9)),

            seed("video-mute", "Any video → MP4 (mute, keep video)",
                 symbol: "speaker.slash.fill",
                 matcher: .anyInFamily(.video), target: .mp4,
                 options: .init(videoCRF: 23, videoMaxHeight: 1080, videoCodec: .h264, videoMute: true))
        ]
    }

    // MARK: Documents → PDF

    private static var documentPresets: [Preset] {
        [
            seed("md-pdf-letter-std", "Markdown → PDF (US Letter)",
                 symbol: "doc.richtext",
                 matcher: .anyFileFormat(.markdown), target: .pdf,
                 options: .init(pageSize: .letter, pageMargins: 0.75)),

            seed("md-pdf-letter-narrow", "Markdown → PDF (US Letter, narrow margins)",
                 symbol: "doc.richtext",
                 matcher: .anyFileFormat(.markdown), target: .pdf,
                 options: .init(pageSize: .letter, pageMargins: 0.5)),

            seed("md-pdf-letter-wide", "Markdown → PDF (US Letter, wide margins)",
                 symbol: "doc.richtext",
                 matcher: .anyFileFormat(.markdown), target: .pdf,
                 options: .init(pageSize: .letter, pageMargins: 1.25)),

            seed("md-pdf-a4-std", "Markdown → PDF (A4)",
                 symbol: "doc.richtext",
                 matcher: .anyFileFormat(.markdown), target: .pdf,
                 options: .init(pageSize: .a4, pageMargins: 0.75)),

            seed("md-pdf-a4-narrow", "Markdown → PDF (A4, narrow margins)",
                 symbol: "doc.richtext",
                 matcher: .anyFileFormat(.markdown), target: .pdf,
                 options: .init(pageSize: .a4, pageMargins: 0.5)),

            seed("md-pdf-a5-booklet", "Markdown → PDF (A5 booklet)",
                 symbol: "book",
                 matcher: .anyFileFormat(.markdown), target: .pdf,
                 options: .init(pageSize: .a5, pageMargins: 0.5)),

            seed("md-pdf-legal", "Markdown → PDF (US Legal)",
                 symbol: "doc.richtext",
                 matcher: .anyFileFormat(.markdown), target: .pdf,
                 options: .init(pageSize: .legal, pageMargins: 1.0)),

            seed("txt-pdf-letter", "Plain Text → PDF (US Letter)",
                 symbol: "text.alignleft",
                 matcher: .anyFileFormat(.plainText), target: .pdf,
                 options: .init(pageSize: .letter, pageMargins: 0.75)),

            seed("txt-pdf-a4", "Plain Text → PDF (A4)",
                 symbol: "text.alignleft",
                 matcher: .anyFileFormat(.plainText), target: .pdf,
                 options: .init(pageSize: .a4, pageMargins: 0.75)),

            seed("txt-pdf-legal", "Plain Text → PDF (US Legal)",
                 symbol: "text.alignleft",
                 matcher: .anyFileFormat(.plainText), target: .pdf,
                 options: .init(pageSize: .legal, pageMargins: 1.0)),

            seed("html-pdf-letter", "HTML → PDF (US Letter)",
                 symbol: "curlybraces.square",
                 matcher: .anyFileFormat(.html), target: .pdf,
                 options: .init(pageSize: .letter, pageMargins: 0.75)),

            seed("html-pdf-a4", "HTML → PDF (A4)",
                 symbol: "curlybraces.square",
                 matcher: .anyFileFormat(.html), target: .pdf,
                 options: .init(pageSize: .a4, pageMargins: 0.75)),

            seed("html-pdf-tabloid", "HTML → PDF (Tabloid wide)",
                 symbol: "curlybraces.square",
                 matcher: .anyFileFormat(.html), target: .pdf,
                 options: .init(pageSize: .tabloid, pageMargins: 0.75))
        ]
    }

    // MARK: Webpage URL → PDF

    private static var webpagePresets: [Preset] {
        [
            seed("web-pdf-letter-std", "Webpage → PDF (US Letter, clean)",
                 symbol: "safari",
                 matcher: .webpage, target: .pdf,
                 options: .init(pageSize: .letter, waitForNetworkIdleSeconds: 1.5)),

            seed("web-pdf-a4-std", "Webpage → PDF (A4, clean)",
                 symbol: "safari",
                 matcher: .webpage, target: .pdf,
                 options: .init(pageSize: .a4, waitForNetworkIdleSeconds: 1.5)),

            seed("web-pdf-letter-slow", "Webpage → PDF (US Letter, slow JS 4s wait)",
                 symbol: "safari",
                 matcher: .webpage, target: .pdf,
                 options: .init(pageSize: .letter, waitForNetworkIdleSeconds: 4.0)),

            seed("web-pdf-a4-slow", "Webpage → PDF (A4, slow JS 4s wait)",
                 symbol: "safari",
                 matcher: .webpage, target: .pdf,
                 options: .init(pageSize: .a4, waitForNetworkIdleSeconds: 4.0)),

            seed("web-pdf-tabloid", "Webpage → PDF (Tabloid, wide layout)",
                 symbol: "globe",
                 matcher: .webpage, target: .pdf,
                 options: .init(pageSize: .tabloid, waitForNetworkIdleSeconds: 2.0)),

            seed("web-pdf-a3-archive", "Webpage → PDF (A3 archival)",
                 symbol: "archivebox",
                 matcher: .webpage, target: .pdf,
                 options: .init(pageSize: .a3, waitForNetworkIdleSeconds: 3.0))
        ]
    }

    // MARK: Image family presets (apply to any image)

    private static var imageFamilyPresets: [Preset] {
        [
            seed("img-jpg-web", "Any image → JPG (Web 1920px, 80%, no EXIF)",
                 symbol: "photo.on.rectangle.angled",
                 matcher: .anyInFamily(.image), target: .jpeg,
                 options: .init(imageQuality: 0.8, stripMetadata: true, resizeMaxDimension: 1920)),

            seed("img-jpg-email", "Any image → JPG (Email 1280px, 70%)",
                 symbol: "envelope",
                 matcher: .anyInFamily(.image), target: .jpeg,
                 options: .init(imageQuality: 0.7, stripMetadata: true, resizeMaxDimension: 1280)),

            seed("img-jpg-max", "Any image → JPG (Max quality 95%)",
                 symbol: "star.fill",
                 matcher: .anyInFamily(.image), target: .jpeg,
                 options: .init(imageQuality: 0.95)),

            seed("img-webp-tiny", "Any image → WebP (Web 1920px, 70%)",
                 symbol: "arrow.down.right.and.arrow.up.left",
                 matcher: .anyInFamily(.image), target: .webp,
                 options: .init(imageQuality: 0.7, stripMetadata: true, resizeMaxDimension: 1920)),

            seed("img-webp-quality", "Any image → WebP (Web 1920px, 85%)",
                 symbol: "photo.on.rectangle",
                 matcher: .anyInFamily(.image), target: .webp,
                 options: .init(imageQuality: 0.85, resizeMaxDimension: 1920)),

            seed("img-png-lossless", "Any image → PNG (Lossless)",
                 symbol: "photo",
                 matcher: .anyInFamily(.image), target: .png,
                 options: .default),

            seed("img-heic-compact", "Any image → HEIC (85% compact)",
                 symbol: "camera",
                 matcher: .anyInFamily(.image), target: .heic,
                 options: .init(imageQuality: 0.85)),

            seed("img-tiff-archive", "Any image → TIFF (Archive)",
                 symbol: "photo.stack",
                 matcher: .anyInFamily(.image), target: .tiff,
                 options: .default)
        ]
    }

    // MARK: Specific image pair presets

    private static var imagePairPresets: [Preset] {
        heicPairs + pngPairs + jpgPairs + webpPairs + tiffPairs + gifPairs + bmpPairs
    }

    private static var heicPairs: [Preset] {
        [
            seed("heic-jpg-hq", "HEIC → JPG (High quality 90%)",
                 symbol: "camera",
                 matcher: .anyFileFormat(.heic), target: .jpeg,
                 options: .init(imageQuality: 0.9)),
            seed("heic-jpg-max", "HEIC → JPG (Archival 100%)",
                 symbol: "camera.fill",
                 matcher: .anyFileFormat(.heic), target: .jpeg,
                 options: .init(imageQuality: 1.0)),
            seed("heic-jpg-share", "HEIC → JPG (Share 2000px, 85%)",
                 symbol: "square.and.arrow.up",
                 matcher: .anyFileFormat(.heic), target: .jpeg,
                 options: .init(imageQuality: 0.85, stripMetadata: true, resizeMaxDimension: 2000)),
            seed("heic-png", "HEIC → PNG (Lossless)",
                 symbol: "photo",
                 matcher: .anyFileFormat(.heic), target: .png,
                 options: .default),
            seed("heic-webp", "HEIC → WebP (85%)",
                 symbol: "photo.on.rectangle",
                 matcher: .anyFileFormat(.heic), target: .webp,
                 options: .init(imageQuality: 0.85)),
            seed("heic-tiff", "HEIC → TIFF (Archive)",
                 symbol: "photo.stack",
                 matcher: .anyFileFormat(.heic), target: .tiff,
                 options: .default),
            seed("heic-bmp", "HEIC → BMP",
                 symbol: "rectangle.checkered",
                 matcher: .anyFileFormat(.heic), target: .bmp,
                 options: .default)
        ]
    }

    private static var pngPairs: [Preset] {
        [
            seed("png-jpg-hq", "PNG → JPG (High quality 90%)",
                 symbol: "photo",
                 matcher: .anyFileFormat(.png), target: .jpeg,
                 options: .init(imageQuality: 0.9)),
            seed("png-jpg-web", "PNG → JPG (Web 1920px, 80%, no EXIF)",
                 symbol: "photo.on.rectangle.angled",
                 matcher: .anyFileFormat(.png), target: .jpeg,
                 options: .init(imageQuality: 0.8, stripMetadata: true, resizeMaxDimension: 1920)),
            seed("png-webp-std", "PNG → WebP (85%)",
                 symbol: "photo.on.rectangle",
                 matcher: .anyFileFormat(.png), target: .webp,
                 options: .init(imageQuality: 0.85)),
            seed("png-webp-tiny", "PNG → WebP (Web 1920px, 65%)",
                 symbol: "arrow.down.right.and.arrow.up.left",
                 matcher: .anyFileFormat(.png), target: .webp,
                 options: .init(imageQuality: 0.65, stripMetadata: true, resizeMaxDimension: 1920)),
            seed("png-heic", "PNG → HEIC (85%)",
                 symbol: "camera",
                 matcher: .anyFileFormat(.png), target: .heic,
                 options: .init(imageQuality: 0.85)),
            seed("png-tiff", "PNG → TIFF (Archive)",
                 symbol: "photo.stack",
                 matcher: .anyFileFormat(.png), target: .tiff,
                 options: .default),
            seed("png-bmp", "PNG → BMP",
                 symbol: "rectangle.checkered",
                 matcher: .anyFileFormat(.png), target: .bmp,
                 options: .default)
        ]
    }

    private static var jpgPairs: [Preset] {
        [
            seed("jpg-png", "JPG → PNG (Lossless)",
                 symbol: "photo",
                 matcher: .anyFileFormat(.jpeg), target: .png,
                 options: .default),
            seed("jpg-webp", "JPG → WebP (85%)",
                 symbol: "photo.on.rectangle",
                 matcher: .anyFileFormat(.jpeg), target: .webp,
                 options: .init(imageQuality: 0.85)),
            seed("jpg-webp-tiny", "JPG → WebP (Web 1920px, 65%)",
                 symbol: "arrow.down.right.and.arrow.up.left",
                 matcher: .anyFileFormat(.jpeg), target: .webp,
                 options: .init(imageQuality: 0.65, stripMetadata: true, resizeMaxDimension: 1920)),
            seed("jpg-heic", "JPG → HEIC (85%)",
                 symbol: "camera",
                 matcher: .anyFileFormat(.jpeg), target: .heic,
                 options: .init(imageQuality: 0.85)),
            seed("jpg-tiff", "JPG → TIFF (Archive)",
                 symbol: "photo.stack",
                 matcher: .anyFileFormat(.jpeg), target: .tiff,
                 options: .default),
            seed("jpg-bmp", "JPG → BMP",
                 symbol: "rectangle.checkered",
                 matcher: .anyFileFormat(.jpeg), target: .bmp,
                 options: .default)
        ]
    }

    private static var webpPairs: [Preset] {
        [
            seed("webp-png", "WebP → PNG (Lossless)",
                 symbol: "photo",
                 matcher: .anyFileFormat(.webp), target: .png,
                 options: .default),
            seed("webp-jpg", "WebP → JPG (High quality 90%)",
                 symbol: "photo.artframe",
                 matcher: .anyFileFormat(.webp), target: .jpeg,
                 options: .init(imageQuality: 0.9)),
            seed("webp-jpg-share", "WebP → JPG (Share 1920px, 80%)",
                 symbol: "square.and.arrow.up",
                 matcher: .anyFileFormat(.webp), target: .jpeg,
                 options: .init(imageQuality: 0.8, stripMetadata: true, resizeMaxDimension: 1920)),
            seed("webp-heic", "WebP → HEIC (85%)",
                 symbol: "camera",
                 matcher: .anyFileFormat(.webp), target: .heic,
                 options: .init(imageQuality: 0.85)),
            seed("webp-tiff", "WebP → TIFF (Archive)",
                 symbol: "photo.stack",
                 matcher: .anyFileFormat(.webp), target: .tiff,
                 options: .default),
            seed("webp-bmp", "WebP → BMP",
                 symbol: "rectangle.checkered",
                 matcher: .anyFileFormat(.webp), target: .bmp,
                 options: .default)
        ]
    }

    private static var tiffPairs: [Preset] {
        [
            seed("tiff-png", "TIFF → PNG (Lossless)",
                 symbol: "photo",
                 matcher: .anyFileFormat(.tiff), target: .png,
                 options: .default),
            seed("tiff-jpg", "TIFF → JPG (Print 95%)",
                 symbol: "printer",
                 matcher: .anyFileFormat(.tiff), target: .jpeg,
                 options: .init(imageQuality: 0.95)),
            seed("tiff-webp", "TIFF → WebP (90%)",
                 symbol: "photo.on.rectangle",
                 matcher: .anyFileFormat(.tiff), target: .webp,
                 options: .init(imageQuality: 0.9)),
            seed("tiff-heic", "TIFF → HEIC (90%)",
                 symbol: "camera",
                 matcher: .anyFileFormat(.tiff), target: .heic,
                 options: .init(imageQuality: 0.9)),
            seed("tiff-bmp", "TIFF → BMP",
                 symbol: "rectangle.checkered",
                 matcher: .anyFileFormat(.tiff), target: .bmp,
                 options: .default)
        ]
    }

    private static var gifPairs: [Preset] {
        [
            seed("gif-png", "GIF → PNG (First frame, lossless)",
                 symbol: "photo",
                 matcher: .anyFileFormat(.gif), target: .png,
                 options: .default),
            seed("gif-jpg", "GIF → JPG (First frame, 85%)",
                 symbol: "photo.artframe",
                 matcher: .anyFileFormat(.gif), target: .jpeg,
                 options: .init(imageQuality: 0.85)),
            seed("gif-webp", "GIF → WebP (85%)",
                 symbol: "photo.on.rectangle",
                 matcher: .anyFileFormat(.gif), target: .webp,
                 options: .init(imageQuality: 0.85)),
            seed("gif-heic", "GIF → HEIC (85%)",
                 symbol: "camera",
                 matcher: .anyFileFormat(.gif), target: .heic,
                 options: .init(imageQuality: 0.85)),
            seed("gif-tiff", "GIF → TIFF",
                 symbol: "photo.stack",
                 matcher: .anyFileFormat(.gif), target: .tiff,
                 options: .default),
            seed("gif-bmp", "GIF → BMP",
                 symbol: "rectangle.checkered",
                 matcher: .anyFileFormat(.gif), target: .bmp,
                 options: .default)
        ]
    }

    private static var bmpPairs: [Preset] {
        [
            seed("bmp-png", "BMP → PNG (Lossless)",
                 symbol: "photo",
                 matcher: .anyFileFormat(.bmp), target: .png,
                 options: .default),
            seed("bmp-jpg", "BMP → JPG (90%)",
                 symbol: "photo.artframe",
                 matcher: .anyFileFormat(.bmp), target: .jpeg,
                 options: .init(imageQuality: 0.9)),
            seed("bmp-webp", "BMP → WebP (85%)",
                 symbol: "photo.on.rectangle",
                 matcher: .anyFileFormat(.bmp), target: .webp,
                 options: .init(imageQuality: 0.85)),
            seed("bmp-heic", "BMP → HEIC (85%)",
                 symbol: "camera",
                 matcher: .anyFileFormat(.bmp), target: .heic,
                 options: .init(imageQuality: 0.85)),
            seed("bmp-tiff", "BMP → TIFF",
                 symbol: "photo.stack",
                 matcher: .anyFileFormat(.bmp), target: .tiff,
                 options: .default)
        ]
    }

    // MARK: Helpers

    /// Stable seed timestamp so reconciliation is idempotent.
    private static let seedEpoch = Date(timeIntervalSince1970: 0)

    private static func seed(
        _ slug: String,
        _ name: String,
        symbol: String,
        matcher: PresetMatcher,
        target: FileFormat,
        options: ConversionOptions
    ) -> Preset {
        Preset(
            id: builtinPrefix + slug,
            name: name,
            symbolName: symbol,
            matcher: matcher,
            target: target,
            options: options,
            createdAt: seedEpoch
        )
    }
}
