import Foundation
import ConversionDomain
import Utilities

public typealias JobRunner = @Sendable (
    _ job: ConversionJob,
    _ workspace: URL,
    _ progress: @Sendable @escaping (Double) -> Void,
    _ log: @Sendable @escaping (String) -> Void
) async throws -> ConversionResult

public actor JobQueue {
    private var records: [String: JobRecord] = [:]
    private var order: [String] = []
    private var running: Set<String> = []
    private var cancellationTokens: [String: Task<Void, Never>] = [:]
    private var continuations: [UUID: AsyncStream<QueueEvent>.Continuation] = [:]

    private var _maxConcurrent: Int
    private let runner: JobRunner

    public var maxConcurrent: Int { _maxConcurrent }

    public init(maxConcurrent: Int = 2, runner: @escaping JobRunner) {
        self._maxConcurrent = max(1, maxConcurrent)
        self.runner = runner
    }

    /// Live-adjusts queue parallelism. If increased, queued jobs begin
    /// immediately; if decreased, in-flight jobs finish naturally and no
    /// new jobs start until the running count drops to the new limit.
    public func setMaxConcurrent(_ n: Int) {
        _maxConcurrent = max(1, n)
        schedule()
    }

    // MARK: - Subscriptions

    public func events() -> AsyncStream<QueueEvent> {
        AsyncStream { continuation in
            let id = UUID()
            self.continuations[id] = continuation
            continuation.onTermination = { @Sendable _ in
                Task { await self.removeContinuation(id) }
            }
        }
    }

    private func removeContinuation(_ id: UUID) {
        continuations.removeValue(forKey: id)
    }

    private func emit(_ event: QueueEvent) {
        for continuation in continuations.values {
            continuation.yield(event)
        }
    }

    // MARK: - Public API

    public func snapshot() -> [JobRecord] {
        order.compactMap { records[$0] }
    }

    public func record(id: String) -> JobRecord? {
        records[id]
    }

    @discardableResult
    public func enqueue(_ job: ConversionJob) -> JobRecord {
        let record = JobRecord(job: job)
        records[job.id] = record
        order.append(job.id)
        emit(.enqueued(record))
        MorphixLog.queue.info("Enqueued \(job.id, privacy: .public) -> \(job.target.rawValue, privacy: .public)")
        schedule()
        return record
    }

    public func cancel(id: String) {
        guard var r = records[id] else { return }
        if case .running = r.state {
            cancellationTokens[id]?.cancel()
            return
        }
        if case .queued = r.state {
            r.state = .cancelled
            r.endedAt = Date()
            records[id] = r
            emit(.updated(r))
        }
    }

    public func remove(id: String) {
        guard let r = records[id] else { return }
        if case .running = r.state {
            cancellationTokens[id]?.cancel()
        }
        records.removeValue(forKey: id)
        order.removeAll { $0 == id }
        emit(.removed(id: id))
    }

    public func clearCompleted() {
        let toRemove = order.filter { id in
            guard let r = records[id] else { return false }
            return r.isTerminal
        }
        for id in toRemove {
            records.removeValue(forKey: id)
            emit(.removed(id: id))
        }
        order.removeAll { toRemove.contains($0) }
    }

    public func retry(id: String) {
        guard var r = records[id] else { return }
        r.state = .queued
        r.startedAt = nil
        r.endedAt = nil
        r.logLines.removeAll()
        records[id] = r
        emit(.updated(r))
        schedule()
    }

    // MARK: - Scheduling

    private func schedule() {
        while running.count < _maxConcurrent, let next = nextQueuedID() {
            start(id: next)
        }
    }

    private func nextQueuedID() -> String? {
        for id in order {
            if let r = records[id], case .queued = r.state { return id }
        }
        return nil
    }

    private func start(id: String) {
        guard var r = records[id] else { return }
        running.insert(id)
        r.state = .running(progress: 0)
        r.startedAt = Date()
        records[id] = r
        emit(.updated(r))

        let runner = self.runner
        let job = r.job
        let token = Task { [weak self] in
            guard let self else { return }

            let workspace: URL
            do {
                workspace = try MorphixPaths.tempWorkspace(job.id)
            } catch {
                await self.completeFailure(id: id, error: .fileWriteFailed(job.id, underlying: error.localizedDescription))
                return
            }

            let queueRef = self

            do {
                let result = try await runner(
                    job,
                    workspace,
                    { @Sendable progress in
                        Task { await queueRef.updateProgress(id: id, progress: progress) }
                    },
                    { @Sendable line in
                        Task { await queueRef.appendLog(id: id, line: line) }
                    }
                )
                if Task.isCancelled {
                    await self.completeCancelled(id: id)
                } else {
                    await self.completeSuccess(id: id, result: result)
                }
            } catch is CancellationError {
                await self.completeCancelled(id: id)
            } catch let err as ConversionError {
                await self.completeFailure(id: id, error: err)
            } catch {
                await self.completeFailure(id: id, error: .unknown(error.localizedDescription))
            }
        }
        cancellationTokens[id] = token
    }

    private func updateProgress(id: String, progress: Double) {
        guard var r = records[id] else { return }
        if case .running = r.state {
            let clamped = max(0, min(1, progress))
            r.state = .running(progress: clamped)
            records[id] = r
            emit(.updated(r))
        }
    }

    private func appendLog(id: String, line: String) {
        guard var r = records[id] else { return }
        r.logLines.append(line)
        records[id] = r
        emit(.updated(r))
    }

    private func completeSuccess(id: String, result: ConversionResult) {
        guard var r = records[id] else { return }
        r.state = .completed(result)
        r.endedAt = Date()
        records[id] = r
        cancellationTokens.removeValue(forKey: id)
        running.remove(id)
        emit(.updated(r))
        MorphixLog.queue.info("Completed \(id, privacy: .public) in \(r.elapsed ?? 0, privacy: .public)s")
        schedule()
    }

    private func completeFailure(id: String, error: ConversionError) {
        guard var r = records[id] else { return }
        r.state = .failed(error)
        r.endedAt = Date()
        records[id] = r
        cancellationTokens.removeValue(forKey: id)
        running.remove(id)
        emit(.updated(r))
        MorphixLog.queue.error("Failed \(id, privacy: .public): \(error.message, privacy: .public)")
        schedule()
    }

    private func completeCancelled(id: String) {
        guard var r = records[id] else { return }
        r.state = .cancelled
        r.endedAt = Date()
        records[id] = r
        cancellationTokens.removeValue(forKey: id)
        running.remove(id)
        emit(.updated(r))
        MorphixLog.queue.notice("Cancelled \(id, privacy: .public)")
        schedule()
    }
}
