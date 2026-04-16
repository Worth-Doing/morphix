import Foundation
import ConversionDomain
import Utilities

public enum URLImportState: Sendable {
    case idle
    case validating
    case inspecting
    case fetching(progress: Double)
    case completed(SourceAsset)
    case failed(String)
}

public struct URLImporter: Sendable {
    private let classifier: URLClassifier
    private let fetcher: RemoteFetcher

    public init(
        classifier: URLClassifier = .init(),
        fetcher: RemoteFetcher = .init()
    ) {
        self.classifier = classifier
        self.fetcher = fetcher
    }

    /// Classifies a URL into a SourceAsset. Webpages are returned as `.webpage` sources
    /// without downloading; direct file URLs are downloaded into `tempDir`.
    public func ingest(
        rawURL: String,
        tempDir: URL,
        onStateChange: @Sendable @escaping (URLImportState) -> Void = { _ in }
    ) async -> Result<SourceAsset, ConversionError> {
        onStateChange(.validating)
        guard let url = URLClassifier.validate(rawURL) else {
            onStateChange(.failed("Invalid URL."))
            return .failure(.networkFailed("Invalid URL: \(rawURL)"))
        }

        onStateChange(.inspecting)
        let classification: URLClassification
        do {
            classification = try await classifier.classify(url)
        } catch {
            onStateChange(.failed(error.localizedDescription))
            return .failure(.networkFailed(error.localizedDescription))
        }

        switch classification {
        case .webpage:
            let asset = SourceAsset(
                kind: .webpage(url: url),
                displayName: url.host.map { $0 + url.path } ?? url.absoluteString
            )
            onStateChange(.completed(asset))
            return .success(asset)

        case .remoteFile(let format, _):
            onStateChange(.fetching(progress: 0))
            do {
                let localURL = try await fetcher.download(
                    from: url,
                    suggestedFormat: format,
                    into: tempDir,
                    progress: { onStateChange(.fetching(progress: $0)) }
                )
                guard let fmt = format ?? FileFormat.fromExtension(localURL.pathExtension) else {
                    let asset = SourceAsset(
                        kind: .remoteFile(url: url, format: nil),
                        displayName: url.lastPathComponent
                    )
                    onStateChange(.completed(asset))
                    return .success(asset)
                }
                let attrs = try? FileManager.default.attributesOfItem(atPath: localURL.path)
                let size = (attrs?[.size] as? NSNumber)?.int64Value
                let asset = SourceAsset(
                    kind: .file(url: localURL, format: fmt),
                    displayName: localURL.lastPathComponent,
                    sizeBytes: size
                )
                onStateChange(.completed(asset))
                return .success(asset)
            } catch {
                onStateChange(.failed(error.localizedDescription))
                return .failure(.networkFailed(error.localizedDescription))
            }
        }
    }
}
