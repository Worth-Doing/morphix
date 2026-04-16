import Foundation
import ConversionDomain

public struct JobRecord: Sendable, Identifiable {
    public let id: String
    public var job: ConversionJob
    public var state: JobState
    public var startedAt: Date?
    public var endedAt: Date?
    public var logLines: [String]

    public init(job: ConversionJob) {
        self.id = job.id
        self.job = job
        self.state = .queued
        self.logLines = []
    }

    public var isTerminal: Bool {
        switch state {
        case .completed, .failed, .cancelled: return true
        default: return false
        }
    }

    public var progress: Double {
        switch state {
        case .queued:                   return 0
        case .running(let p):           return p
        case .completed:                return 1
        case .failed, .cancelled:       return 0
        }
    }

    public var elapsed: TimeInterval? {
        guard let start = startedAt else { return nil }
        return (endedAt ?? Date()).timeIntervalSince(start)
    }
}

public enum QueueEvent: Sendable {
    case enqueued(JobRecord)
    case updated(JobRecord)
    case removed(id: String)
}
