import Foundation
import SwiftUI
import Utilities

/// A transient, in-app notification bus. Views surface `toasts` as a toast
/// stack; any layer can post with `info/success/warning/error`. Toasts
/// auto-dismiss after `autoDismiss` seconds unless `nil` is passed.
@MainActor
public final class ToastCenter: ObservableObject {
    public struct Toast: Identifiable, Hashable, Sendable {
        public enum Kind: String, Sendable, Hashable {
            case info, success, warning, error
        }

        public let id: String
        public var title: String
        public var message: String?
        public var kind: Kind
        public var createdAt: Date

        public init(
            id: String = IDGen.short(),
            title: String,
            message: String? = nil,
            kind: Kind,
            createdAt: Date = .init()
        ) {
            self.id = id
            self.title = title
            self.message = message
            self.kind = kind
            self.createdAt = createdAt
        }
    }

    @Published public private(set) var toasts: [Toast] = []

    private var pendingDismissals: [String: Task<Void, Never>] = [:]

    public init() {}

    public func post(_ toast: Toast, autoDismiss: TimeInterval? = 4.5) {
        toasts.append(toast)
        guard let autoDismiss else { return }
        let id = toast.id
        pendingDismissals[id]?.cancel()
        pendingDismissals[id] = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(autoDismiss * 1_000_000_000))
            self?.dismiss(id: id)
        }
    }

    public func dismiss(id: String) {
        toasts.removeAll { $0.id == id }
        pendingDismissals.removeValue(forKey: id)
    }

    public func dismissAll() {
        toasts.removeAll()
        for task in pendingDismissals.values { task.cancel() }
        pendingDismissals.removeAll()
    }

    // Convenience posters

    public func info(_ title: String, _ message: String? = nil, autoDismiss: TimeInterval? = 4.5) {
        post(.init(title: title, message: message, kind: .info), autoDismiss: autoDismiss)
    }

    public func success(_ title: String, _ message: String? = nil, autoDismiss: TimeInterval? = 3.5) {
        post(.init(title: title, message: message, kind: .success), autoDismiss: autoDismiss)
    }

    public func warning(_ title: String, _ message: String? = nil, autoDismiss: TimeInterval? = 5.5) {
        post(.init(title: title, message: message, kind: .warning), autoDismiss: autoDismiss)
    }

    public func error(_ title: String, _ message: String? = nil, autoDismiss: TimeInterval? = 8) {
        post(.init(title: title, message: message, kind: .error), autoDismiss: autoDismiss)
    }
}
