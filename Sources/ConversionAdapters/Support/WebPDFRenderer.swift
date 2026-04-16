import Foundation
#if canImport(WebKit)
import WebKit
import AppKit

@MainActor
final class WebPDFRenderer: NSObject, WKNavigationDelegate {
    enum Error: Swift.Error, LocalizedError {
        case navigationFailed(String)
        case pdfGenerationFailed(String)

        var errorDescription: String? {
            switch self {
            case .navigationFailed(let m):     "Navigation failed: \(m)"
            case .pdfGenerationFailed(let m):  "PDF generation failed: \(m)"
            }
        }
    }

    private let webView: WKWebView
    private var loadContinuation: CheckedContinuation<Void, Swift.Error>?

    init(pageSize: CGSize = CGSize(width: 816, height: 1056)) {
        let config = WKWebViewConfiguration()
        // Modern web content handling
        let prefs = WKPreferences()
        config.preferences = prefs
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        self.webView = WKWebView(frame: CGRect(origin: .zero, size: pageSize), configuration: config)
        super.init()
        self.webView.navigationDelegate = self
    }

    func render(html: String, baseURL: URL?, settleSeconds: Double) async throws -> Data {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Swift.Error>) in
            self.loadContinuation = cont
            self.webView.loadHTMLString(html, baseURL: baseURL)
        }
        try await settle(settleSeconds)
        return try await generatePDF()
    }

    func render(url: URL, settleSeconds: Double) async throws -> Data {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Swift.Error>) in
            self.loadContinuation = cont
            self.webView.load(URLRequest(url: url))
        }
        try await settle(settleSeconds)
        return try await generatePDF()
    }

    private func settle(_ seconds: Double) async throws {
        let nanos = UInt64(max(0, seconds) * 1_000_000_000)
        if nanos > 0 { try await Task.sleep(nanoseconds: nanos) }
    }

    private func generatePDF() async throws -> Data {
        let config = WKPDFConfiguration()
        do {
            return try await webView.pdf(configuration: config)
        } catch {
            throw Error.pdfGenerationFailed(error.localizedDescription)
        }
    }

    // MARK: - WKNavigationDelegate

    nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in
            self.loadContinuation?.resume()
            self.loadContinuation = nil
        }
    }

    nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Swift.Error) {
        Task { @MainActor in
            self.loadContinuation?.resume(throwing: Error.navigationFailed(error.localizedDescription))
            self.loadContinuation = nil
        }
    }

    nonisolated func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Swift.Error) {
        Task { @MainActor in
            self.loadContinuation?.resume(throwing: Error.navigationFailed(error.localizedDescription))
            self.loadContinuation = nil
        }
    }
}
#endif
