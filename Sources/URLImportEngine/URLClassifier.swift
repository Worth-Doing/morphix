import Foundation
import ConversionDomain
import Utilities

public enum URLClassification: Sendable {
    case webpage
    case remoteFile(format: FileFormat?, mimeType: String?)
}

public struct URLClassifier: Sendable {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public static func validate(_ raw: String) -> URL? {
        guard let url = URL(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host?.isEmpty == false
        else { return nil }
        return url
    }

    public func classify(_ url: URL) async throws -> URLClassification {
        var req = URLRequest(url: url)
        req.httpMethod = "HEAD"
        req.timeoutInterval = 10

        do {
            let (_, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse else {
                return .remoteFile(format: formatFromURL(url), mimeType: nil)
            }
            let mime = (http.value(forHTTPHeaderField: "Content-Type") ?? "")
                .split(separator: ";").first.map(String.init)?
                .trimmingCharacters(in: .whitespaces).lowercased() ?? ""

            if mime.hasPrefix("text/html") || mime.hasPrefix("application/xhtml") {
                return .webpage
            }
            return .remoteFile(format: Self.formatFromMIME(mime) ?? formatFromURL(url), mimeType: mime)
        } catch {
            MorphixLog.urlImport.warning("HEAD failed for \(url.absoluteString, privacy: .public): \(error.localizedDescription, privacy: .public)")
            // Fall back to URL-based heuristic
            return .remoteFile(format: formatFromURL(url), mimeType: nil)
        }
    }

    private func formatFromURL(_ url: URL) -> FileFormat? {
        FileFormat.fromExtension(url.pathExtension)
    }

    public static func formatFromMIME(_ mime: String) -> FileFormat? {
        switch mime {
        case "image/png":                        return .png
        case "image/jpeg", "image/jpg":          return .jpeg
        case "image/heic", "image/heif":         return .heic
        case "image/webp":                       return .webp
        case "image/tiff":                       return .tiff
        case "image/gif":                        return .gif
        case "image/bmp":                        return .bmp
        case "audio/mpeg":                       return .mp3
        case "audio/wav", "audio/x-wav":         return .wav
        case "audio/mp4", "audio/x-m4a":         return .m4a
        case "audio/aac":                        return .aac
        case "audio/flac", "audio/x-flac":       return .flac
        case "audio/ogg":                        return .ogg
        case "audio/aiff", "audio/x-aiff":       return .aiff
        case "video/mp4":                        return .mp4
        case "video/quicktime":                  return .mov
        case "video/x-matroska":                 return .mkv
        case "video/x-msvideo":                  return .avi
        case "video/webm":                       return .webm
        case "application/pdf":                  return .pdf
        case "text/markdown":                    return .markdown
        case "text/html", "application/xhtml+xml": return .html
        case "text/plain":                       return .plainText
        case "application/json":                 return .json
        case "application/xml", "text/xml":      return .xml
        case "application/zip":                  return .zip
        default:                                 return nil
        }
    }
}
