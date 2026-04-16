import Foundation
import SwiftUI
import Combine
import ConversionDomain
import ConversionEngine
import ConversionAdapters
import FileInspectionEngine
import URLImportEngine
import JobQueueEngine
import PersistenceStores
import Utilities

@MainActor
public final class AppState: ObservableObject {
    // MARK: - Sub-services
    public let engine: ConversionEngine
    public let inspector: FileInspector
    public let urlImporter: URLImporter
    public let queue: JobQueue
    public let history: HistoryStore
    public let presets: PresetStore
    public let settingsStore: SettingsStore
    public let toasts: ToastCenter

    // MARK: - UI state
    @Published public var tab: AppTab = .home

    // Composer
    @Published public var currentSources: [SourceAsset] = []
    @Published public var selectedTarget: FileFormat?
    @Published public var options: ConversionOptions = .default
    @Published public var destinationDirectory: URL = MorphixPaths.defaultDownloadsDirectory()

    // URL input
    @Published public var urlInput: String = ""
    @Published public var urlState: URLImportState = .idle

    // Data loaded from stores
    @Published public var queueRecords: [JobRecord] = []
    @Published public var historyItems: [HistoryItem] = []
    @Published public var presetList: [Preset] = []
    @Published public var settings: MorphixSettings = .default

    // MARK: - Init

    public init() {
        let engine = ConversionEngine.defaultEngine()
        self.engine = engine
        self.inspector = FileInspector()
        self.urlImporter = URLImporter()
        self.history = HistoryStore()
        self.presets = PresetStore()
        self.settingsStore = SettingsStore()
        self.toasts = ToastCenter()

        let runner: JobRunner = { job, workspace, progress, log in
            try await engine.run(job: job, workspace: workspace, progress: progress, log: log)
        }
        self.queue = JobQueue(maxConcurrent: 2, runner: runner)

        Task { await self.bootstrap() }
    }

    private func bootstrap() async {
        // Load persisted state
        let loadedSettings = await settingsStore.snapshot()
        let loadedHistory = await history.snapshot()
        let loadedPresets = await presets.snapshot()

        self.settings = loadedSettings
        self.destinationDirectory = loadedSettings.defaultDestinationDirectory
        self.options.pageSize = loadedSettings.defaultPageSize
        self.options.stripMetadata = loadedSettings.stripMetadataByDefault
        self.historyItems = loadedHistory
        self.presetList = loadedPresets

        // Sync queue parallelism with persisted setting.
        await queue.setMaxConcurrent(loadedSettings.maxConcurrentJobs)

        // Subscribe to queue events
        let stream = await queue.events()
        Task { [weak self] in
            for await event in stream {
                await self?.handleQueueEvent(event)
            }
        }

        // Initial snapshot of queue
        let initial = await queue.snapshot()
        self.queueRecords = initial
    }

    // MARK: - Queue event handling

    private func handleQueueEvent(_ event: QueueEvent) async {
        switch event {
        case .enqueued(let record), .updated(let record):
            let wasTerminalBefore = queueRecords.first(where: { $0.id == record.id })?.isTerminal ?? false
            if let idx = queueRecords.firstIndex(where: { $0.id == record.id }) {
                queueRecords[idx] = record
            } else {
                queueRecords.insert(record, at: 0)
            }
            if record.isTerminal, !wasTerminalBefore {
                await appendHistory(for: record)
                postTerminalToast(for: record)
            }
        case .removed(let id):
            queueRecords.removeAll { $0.id == id }
        }
    }

    private func postTerminalToast(for record: JobRecord) {
        let name = record.job.source.displayName
        switch record.state {
        case .completed:
            toasts.success("Converted \(name)", "→ \(record.job.target.displayName)")
        case .failed(let err):
            toasts.error("Couldn't convert \(name)", err.message)
        case .cancelled:
            toasts.info("Cancelled \(name)")
        default:
            break
        }
    }

    private func appendHistory(for record: JobRecord) async {
        let job = record.job
        let outputs: [URL]
        let success: Bool
        let errorMsg: String?
        let duration: Double
        let adapterID: String

        switch record.state {
        case .completed(let result):
            outputs = result.outputs
            success = true
            errorMsg = nil
            duration = result.durationSeconds
            adapterID = result.adapterID
        case .failed(let err):
            outputs = []
            success = false
            errorMsg = err.message
            duration = record.elapsed ?? 0
            adapterID = "unknown"
        case .cancelled:
            outputs = []
            success = false
            errorMsg = "Cancelled."
            duration = record.elapsed ?? 0
            adapterID = "unknown"
        default:
            return
        }

        let item = HistoryItem(
            sourceDisplayName: job.source.displayName,
            sourceKindDescription: Self.describe(job.source.kind),
            target: job.target,
            outputs: outputs,
            success: success,
            errorMessage: errorMsg,
            durationSeconds: duration,
            presetID: job.presetID,
            adapterID: adapterID
        )
        await history.append(item)
        self.historyItems = await history.snapshot()
    }

    private static func describe(_ kind: SourceKind) -> String {
        switch kind {
        case .file(_, let fmt):              return fmt.displayName
        case .webpage:                       return "Webpage"
        case .remoteFile(_, let fmt?):       return "Remote \(fmt.displayName)"
        case .remoteFile:                    return "Remote file"
        }
    }

    // MARK: - File ingestion

    public func addFiles(_ urls: [URL]) {
        var added = 0
        for url in urls {
            if let asset = inspector.makeSourceAsset(from: url) {
                if !currentSources.contains(where: { $0.localURL == url }) {
                    currentSources.append(asset)
                    added += 1
                }
            }
        }
        if added > 0 {
            refreshSelectedTarget()
            if tab != .home { tab = .home }
        }
    }

    /// Walks a chosen folder and adds every recognized file as a source.
    /// Shallow by default; hidden files are skipped.
    public func addFolder(_ folderURL: URL) {
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(
            at: folderURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants]
        ) else {
            toasts.error("Couldn't read folder", folderURL.lastPathComponent)
            return
        }
        let fileURLs = items.filter { url in
            (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
        }
        addFiles(fileURLs)
        if fileURLs.isEmpty {
            toasts.warning("Empty folder", folderURL.lastPathComponent)
        } else {
            toasts.info("Added \(fileURLs.count) file\(fileURLs.count == 1 ? "" : "s")", folderURL.lastPathComponent)
        }
    }

    public func removeSource(id: String) {
        currentSources.removeAll { $0.id == id }
        refreshSelectedTarget()
    }

    public func clearSources() {
        currentSources.removeAll()
        selectedTarget = nil
    }

    // MARK: - URL ingestion

    public func importURL() async {
        let raw = urlInput
        guard !raw.isEmpty else { return }

        let tempDir: URL
        do {
            tempDir = try MorphixPaths.tempWorkspace("url-\(IDGen.short())")
        } catch {
            urlState = .failed(error.localizedDescription)
            return
        }

        let importer = urlImporter
        let stream = AsyncStream<URLImportState> { cont in
            Task { @MainActor in
                let result = await importer.ingest(
                    rawURL: raw,
                    tempDir: tempDir,
                    onStateChange: { state in cont.yield(state) }
                )
                cont.yield(
                    {
                        switch result {
                        case .success(let asset): return .completed(asset)
                        case .failure(let err):   return .failed(err.message)
                        }
                    }()
                )
                cont.finish()
            }
        }

        for await state in stream {
            urlState = state
            switch state {
            case .completed(let asset):
                currentSources.append(asset)
                refreshSelectedTarget()
                urlInput = ""
                toasts.success("Imported", asset.displayName)
            case .failed(let msg):
                toasts.error("URL import failed", msg)
            default:
                break
            }
        }
    }

    // MARK: - Target options

    public var availableTargets: [FileFormat] {
        guard !currentSources.isEmpty else { return [] }
        let perSource = currentSources.map { engine.supportedTargets(for: $0.kind) }
        guard let first = perSource.first else { return [] }
        // intersection to only offer targets supported by ALL sources
        return first.filter { candidate in
            perSource.allSatisfy { $0.contains(candidate) }
        }
    }

    private func refreshSelectedTarget() {
        let targets = availableTargets
        if let current = selectedTarget, targets.contains(current) { return }
        selectedTarget = targets.first
    }

    // MARK: - Conversion

    public func startConversion() async {
        guard let target = selectedTarget else { return }
        for asset in currentSources {
            let job = ConversionJob(
                source: asset,
                target: target,
                options: options,
                destinationDirectory: destinationDirectory
            )
            await queue.enqueue(job)
        }
        clearSources()
        tab = .queue
    }

    // MARK: - Queue actions

    public func cancel(id: String) async { await queue.cancel(id: id) }
    public func retry(id: String) async { await queue.retry(id: id) }
    public func remove(id: String) async { await queue.remove(id: id) }
    public func clearCompleted() async { await queue.clearCompleted() }

    // MARK: - Queue command-menu helpers

    /// True when there is at least one failed or cancelled job that can be retried.
    public var canRetryAny: Bool {
        queueRecords.contains { r in
            if case .failed = r.state { return true }
            if case .cancelled = r.state { return true }
            return false
        }
    }

    /// True when at least one terminal (completed/failed/cancelled) job is in the queue.
    public var hasFinishedJobs: Bool {
        queueRecords.contains { $0.isTerminal }
    }

    /// Retries the most recent retryable job. Used by the Convert menu command.
    public func retrySelected() async {
        if let id = queueRecords.first(where: { r in
            if case .failed = r.state { return true }
            if case .cancelled = r.state { return true }
            return false
        })?.id {
            await retry(id: id)
        }
    }

    // MARK: - Presets

    public func applyPreset(_ preset: Preset) {
        // Accept the preset if: no sources loaded yet (user is staging), or
        // at least one source matches. With mixed sources where only some
        // match, the target pill will still reflect the preset; the engine
        // will surface compatibility errors per-job at conversion time.
        let anyMatches = currentSources.isEmpty
            || currentSources.contains { preset.matcher.matches($0.kind) }
        guard anyMatches else { return }
        selectedTarget = preset.target
        options = preset.options
        if tab != .home { tab = .home }
    }

    public func addPreset(_ preset: Preset) async {
        await presets.add(preset)
        presetList = await presets.snapshot()
    }

    public func deletePreset(id: String) async {
        await presets.delete(id: id)
        presetList = await presets.snapshot()
    }

    // MARK: - Settings

    public func updateSettings(_ mutate: @escaping @Sendable (inout MorphixSettings) -> Void) async {
        let prev = self.settings
        let next = await settingsStore.update(mutate)
        self.settings = next
        self.destinationDirectory = next.defaultDestinationDirectory
        if next.maxConcurrentJobs != prev.maxConcurrentJobs {
            await queue.setMaxConcurrent(next.maxConcurrentJobs)
        }
    }

    // MARK: - History

    public func clearHistory() async {
        await history.clear()
        historyItems = []
    }

    public func deleteHistory(id: String) async {
        await history.delete(id: id)
        historyItems = await history.snapshot()
    }
}

// MARK: - Source display helpers

public extension SourceAsset {
    var symbolName: String {
        guard let fam = family else { return "globe" }
        switch fam {
        case .document:  return "doc.text"
        case .image:     return "photo"
        case .audio:     return "waveform"
        case .video:     return "film"
        case .archive:   return "archivebox"
        case .subtitle:  return "captions.bubble"
        case .data:      return "curlybraces"
        }
    }

    var familyKey: String {
        switch kind {
        case .webpage: return "webpage"
        default:       return family?.rawValue ?? "document"
        }
    }

    var subtitleText: String {
        switch kind {
        case .file(_, let fmt):
            if let size = sizeBytes { return "\(fmt.displayName) · \(Self.formatBytes(size))" }
            return fmt.displayName
        case .webpage(let url):
            return url.host ?? url.absoluteString
        case .remoteFile(let url, let fmt?):
            return "\(fmt.displayName) · \(url.host ?? "")"
        case .remoteFile(let url, _):
            return url.host ?? url.absoluteString
        }
    }

    private static func formatBytes(_ bytes: Int64) -> String {
        let f = ByteCountFormatter()
        f.allowedUnits = [.useKB, .useMB, .useGB]
        f.countStyle = .file
        return f.string(fromByteCount: bytes)
    }
}
