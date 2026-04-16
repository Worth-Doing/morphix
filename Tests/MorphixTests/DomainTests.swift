import Testing
import Foundation
@testable import ConversionDomain
@testable import JobQueueEngine

@Test func fileFormatFromExtension() {
    #expect(FileFormat.fromExtension("md") == .markdown)
    #expect(FileFormat.fromExtension(".JPG") == .jpeg)
    #expect(FileFormat.fromExtension("heic") == .heic)
    #expect(FileFormat.fromExtension("unknownext") == nil)
}

@Test func capabilityMatcher() {
    let cap = Capability(source: .file(.markdown), target: .pdf)
    let good = SourceKind.file(url: URL(fileURLWithPath: "/tmp/x.md"), format: .markdown)
    let bad = SourceKind.file(url: URL(fileURLWithPath: "/tmp/x.png"), format: .png)
    #expect(cap.source.matches(good))
    #expect(!cap.source.matches(bad))
}

@Test func jobQueueLifecycle() async throws {
    let queue = JobQueue(maxConcurrent: 1) { job, workspace, progress, _ in
        progress(0.5)
        progress(1.0)
        return ConversionResult(
            outputs: [workspace.appendingPathComponent("out.txt")],
            durationSeconds: 0.01,
            adapterID: "test"
        )
    }

    let source = SourceAsset(
        kind: .file(url: URL(fileURLWithPath: "/tmp/x.md"), format: .markdown),
        displayName: "x.md"
    )
    let job = ConversionJob(
        source: source,
        target: .pdf,
        destinationDirectory: URL(fileURLWithPath: NSTemporaryDirectory())
    )
    _ = await queue.enqueue(job)

    for _ in 0..<50 {
        try await Task.sleep(nanoseconds: 50_000_000)
        let records = await queue.snapshot()
        if let r = records.first, case .completed = r.state { return }
    }
    Issue.record("Job did not complete in time")
}
