import SwiftUI

/// Inline banner for non-transient messages (e.g. "No overlapping targets",
/// "Some sources won't match this preset"). For transient events, prefer
/// a toast via ToastCenter.
public struct Banner: View {
    public enum Kind: Sendable {
        case info, success, warning, error

        var tint: Color {
            switch self {
            case .info:     return Palette.info
            case .success:  return Palette.success
            case .warning:  return Palette.warning
            case .error:    return Palette.danger
            }
        }

        var symbol: String {
            switch self {
            case .info:     return "info.circle.fill"
            case .success:  return "checkmark.circle.fill"
            case .warning:  return "exclamationmark.triangle.fill"
            case .error:    return "xmark.octagon.fill"
            }
        }
    }

    private let kind: Kind
    private let title: String
    private let message: String?
    private let action: (label: String, handler: () -> Void)?

    public init(
        _ kind: Kind,
        title: String,
        message: String? = nil,
        action: (label: String, handler: () -> Void)? = nil
    ) {
        self.kind = kind
        self.title = title
        self.message = message
        self.action = action
    }

    public var body: some View {
        HStack(alignment: .top, spacing: Spacing.m) {
            Image(systemName: kind.symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(kind.tint)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Typography.bodyStrong)
                if let message {
                    Text(message)
                        .font(Typography.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)

            if let action {
                Button(action.label, action: action.handler)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
        .padding(Spacing.m)
        .background(
            RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                .fill(kind.tint.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                .strokeBorder(kind.tint.opacity(0.35), lineWidth: Stroke.thin)
        )
    }
}

/// Smaller inline hint (no chrome, just an icon + text). Good for empty-panel
/// tips or inline warnings within an input group.
public struct Callout: View {
    public enum Kind: Sendable {
        case tip, warning
        var tint: Color {
            switch self {
            case .tip:      return Palette.accent
            case .warning:  return Palette.warning
            }
        }
        var symbol: String {
            switch self {
            case .tip:      return "lightbulb.fill"
            case .warning:  return "exclamationmark.triangle.fill"
            }
        }
    }

    private let kind: Kind
    private let text: String

    public init(_ kind: Kind, _ text: String) {
        self.kind = kind
        self.text = text
    }

    /// Convenience for the common `.tip` case: `Callout("hint")`.
    public init(_ text: String) {
        self.kind = .tip
        self.text = text
    }

    public var body: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            Image(systemName: kind.symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(kind.tint)
                .padding(.top, 2)
            Text(text)
                .font(Typography.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
