import Foundation
import UniformTypeIdentifiers

public enum FormatFamily: String, Codable, Hashable, Sendable, CaseIterable {
    case document
    case image
    case audio
    case video
    case archive
    case subtitle
    case data
}

public enum FileFormat: String, Codable, Hashable, Sendable, CaseIterable {
    // documents
    case markdown
    case html
    case plainText
    case pdf
    case docx
    case rtf
    case odt
    case epub
    case csv
    case xlsx

    // images
    case png
    case jpeg
    case heic
    case webp
    case tiff
    case gif
    case bmp

    // audio
    case mp3
    case wav
    case m4a
    case aac
    case flac
    case ogg
    case aiff

    // video
    case mp4
    case mov
    case mkv
    case avi
    case webm
    case m4v

    // archives
    case zip
    case tar
    case gzip
    case targz
    case sevenZip

    // subtitles
    case srt
    case vtt
    case ass
    case ssa

    // structured data
    case json
    case yaml
    case toml
    case xml

    public var family: FormatFamily {
        switch self {
        case .markdown, .html, .plainText, .pdf, .docx, .rtf, .odt, .epub, .csv, .xlsx:
            return .document
        case .png, .jpeg, .heic, .webp, .tiff, .gif, .bmp:
            return .image
        case .mp3, .wav, .m4a, .aac, .flac, .ogg, .aiff:
            return .audio
        case .mp4, .mov, .mkv, .avi, .webm, .m4v:
            return .video
        case .zip, .tar, .gzip, .targz, .sevenZip:
            return .archive
        case .srt, .vtt, .ass, .ssa:
            return .subtitle
        case .json, .yaml, .toml, .xml:
            return .data
        }
    }

    public var displayName: String {
        switch self {
        case .markdown:   "Markdown"
        case .html:       "HTML"
        case .plainText:  "Plain Text"
        case .pdf:        "PDF"
        case .docx:       "Word (.docx)"
        case .rtf:        "Rich Text"
        case .odt:        "OpenDocument"
        case .epub:       "EPUB"
        case .csv:        "CSV"
        case .xlsx:       "Excel (.xlsx)"
        case .png:        "PNG"
        case .jpeg:       "JPEG"
        case .heic:       "HEIC"
        case .webp:       "WebP"
        case .tiff:       "TIFF"
        case .gif:        "GIF"
        case .bmp:        "BMP"
        case .mp3:        "MP3"
        case .wav:        "WAV"
        case .m4a:        "M4A"
        case .aac:        "AAC"
        case .flac:       "FLAC"
        case .ogg:        "OGG"
        case .aiff:       "AIFF"
        case .mp4:        "MP4"
        case .mov:        "QuickTime"
        case .mkv:        "Matroska"
        case .avi:        "AVI"
        case .webm:       "WebM"
        case .m4v:        "M4V"
        case .zip:        "ZIP"
        case .tar:        "TAR"
        case .gzip:       "gzip"
        case .targz:      "tar.gz"
        case .sevenZip:   "7z"
        case .srt:        "SubRip (.srt)"
        case .vtt:        "WebVTT"
        case .ass:        "ASS"
        case .ssa:        "SSA"
        case .json:       "JSON"
        case .yaml:       "YAML"
        case .toml:       "TOML"
        case .xml:        "XML"
        }
    }

    public var fileExtension: String {
        switch self {
        case .markdown:   "md"
        case .html:       "html"
        case .plainText:  "txt"
        case .pdf:        "pdf"
        case .docx:       "docx"
        case .rtf:        "rtf"
        case .odt:        "odt"
        case .epub:       "epub"
        case .csv:        "csv"
        case .xlsx:       "xlsx"
        case .png:        "png"
        case .jpeg:       "jpg"
        case .heic:       "heic"
        case .webp:       "webp"
        case .tiff:       "tiff"
        case .gif:        "gif"
        case .bmp:        "bmp"
        case .mp3:        "mp3"
        case .wav:        "wav"
        case .m4a:        "m4a"
        case .aac:        "aac"
        case .flac:       "flac"
        case .ogg:        "ogg"
        case .aiff:       "aiff"
        case .mp4:        "mp4"
        case .mov:        "mov"
        case .mkv:        "mkv"
        case .avi:        "avi"
        case .webm:       "webm"
        case .m4v:        "m4v"
        case .zip:        "zip"
        case .tar:        "tar"
        case .gzip:       "gz"
        case .targz:      "tar.gz"
        case .sevenZip:   "7z"
        case .srt:        "srt"
        case .vtt:        "vtt"
        case .ass:        "ass"
        case .ssa:        "ssa"
        case .json:       "json"
        case .yaml:       "yaml"
        case .toml:       "toml"
        case .xml:        "xml"
        }
    }

    public static func fromExtension(_ raw: String) -> FileFormat? {
        let lower = raw.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
        switch lower {
        case "md", "markdown", "mdown": return .markdown
        case "html", "htm": return .html
        case "txt", "text": return .plainText
        case "pdf": return .pdf
        case "docx": return .docx
        case "rtf": return .rtf
        case "odt": return .odt
        case "epub": return .epub
        case "csv": return .csv
        case "xlsx": return .xlsx
        case "png": return .png
        case "jpg", "jpeg": return .jpeg
        case "heic", "heif": return .heic
        case "webp": return .webp
        case "tif", "tiff": return .tiff
        case "gif": return .gif
        case "bmp": return .bmp
        case "mp3": return .mp3
        case "wav", "wave": return .wav
        case "m4a": return .m4a
        case "aac": return .aac
        case "flac": return .flac
        case "ogg", "oga": return .ogg
        case "aif", "aiff": return .aiff
        case "mp4": return .mp4
        case "mov": return .mov
        case "mkv": return .mkv
        case "avi": return .avi
        case "webm": return .webm
        case "m4v": return .m4v
        case "zip": return .zip
        case "tar": return .tar
        case "gz", "gzip": return .gzip
        case "tgz": return .targz
        case "7z": return .sevenZip
        case "srt": return .srt
        case "vtt": return .vtt
        case "ass": return .ass
        case "ssa": return .ssa
        case "json": return .json
        case "yaml", "yml": return .yaml
        case "toml": return .toml
        case "xml": return .xml
        default: return nil
        }
    }

    public var utType: UTType? {
        switch self {
        case .markdown:  return UTType("net.daringfireball.markdown") ?? UTType.plainText
        case .html:      return .html
        case .plainText: return .plainText
        case .pdf:       return .pdf
        case .rtf:       return .rtf
        case .epub:      return UTType("org.idpf.epub-container")
        case .csv:       return .commaSeparatedText
        case .png:       return .png
        case .jpeg:      return .jpeg
        case .heic:      return UTType("public.heic")
        case .webp:      return UTType("org.webmproject.webp")
        case .tiff:      return .tiff
        case .gif:       return .gif
        case .bmp:       return .bmp
        case .mp3:       return .mp3
        case .wav:       return .wav
        case .m4a, .aac: return UTType("public.mpeg-4-audio")
        case .flac:      return UTType("org.xiph.flac")
        case .aiff:      return .aiff
        case .mp4:       return .mpeg4Movie
        case .mov:       return .quickTimeMovie
        case .json:      return .json
        case .xml:       return .xml
        case .zip:       return .zip
        case .yaml:      return UTType("public.yaml") ?? .plainText
        case .toml:      return UTType("org.toml-lang.toml") ?? .plainText
        case .docx:      return UTType("org.openxmlformats.wordprocessingml.document")
        case .xlsx:      return UTType("org.openxmlformats.spreadsheetml.sheet")
        case .odt:       return UTType("org.oasis-open.opendocument.text")
        case .srt:       return UTType("public.srt-subtitle") ?? .plainText
        case .vtt:       return UTType("public.vtt-subtitle") ?? .plainText
        case .ass, .ssa: return .plainText
        case .webm:      return UTType("org.webmproject.webm")
        case .mkv:       return UTType("org.matroska.mkv")
        case .avi:       return UTType("public.avi")
        case .m4v:       return UTType("com.apple.m4v-video")
        case .ogg:       return UTType("org.xiph.ogg-audio")
        case .tar:       return UTType("public.tar-archive")
        case .gzip:      return UTType("org.gnu.gnu-zip-archive")
        case .targz:     return UTType("org.gnu.gnu-zip-tar-archive")
        case .sevenZip:  return UTType("org.7-zip.7-zip-archive")
        }
    }
}
