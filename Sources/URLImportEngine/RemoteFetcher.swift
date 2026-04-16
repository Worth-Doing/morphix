import Foundation
import ConversionDomain
import Utilities

public struct RemoteFetcher: Sendable {
    public enum Error: Swift.Error, LocalizedError {
        case badResponse(Int)
        case emptyBody

        public var errorDescription: String? {
            switch self {
            case .badResponse(let code): "Server returned HTTP \(code)."
            case .emptyBody:             "Empty response body."
            }
        }
    }

    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    /// Downloads `url` into `destinationDir` and returns the local file URL.
    public func download(
        from url: URL,
        suggestedFormat: FileFormat?,
        into destinationDir: URL,
        progress: @Sendable @escaping (Double) -> Void = { _ in }
    ) async throws -> URL {
        try FileManager.default.createDirectory(at: destinationDir, withIntermediateDirectories: true)

        let (tempURL, response) = try await session.download(from: url)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw Error.badResponse(http.statusCode)
        }
        progress(0.95)

        let mime = (response as? HTTPURLResponse)?
            .value(forHTTPHeaderField: "Content-Type")?
            .split(separator: ";").first.map(String.init)?
            .trimmingCharacters(in: .whitespaces).lowercased() ?? ""

        let format = suggestedFormat
            ?? URLClassifier.formatFromMIME(mime)
            ?? FileFormat.fromExtension(url.pathExtension)

        let ext = format?.fileExtension ?? (url.pathExtension.isEmpty ? "bin" : url.pathExtension)
        let baseName: String = {
            let stem = (url.lastPathComponent as NSString).deletingPathExtension
            return stem.isEmpty ? "download" : stem
        }()

        let destination = destinationDir
            .appendingPathComponent("\(baseName).\(ext)")

        // Move file into destination, replacing if needed.
        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.moveItem(at: tempURL, to: destination)
        progress(1.0)

        MorphixLog.urlImport.info("Downloaded \(url.absoluteString, privacy: .public) -> \(destination.path, privacy: .public)")
        return destination
    }
}
