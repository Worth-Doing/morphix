import SwiftUI

/// Kind of toast — mirrored by AppCore.ToastCenter.Toast.Kind.
public enum ToastKind: Sendable {
    case info, success, warning, error

    public var tint: Color {
        switch self {
        case .info:     return Palette.info
        case .success:  return Palette.success
        case .warning:  return Palette.warning
        case .error:    return Palette.danger
        }
    }

    public var symbol: String {
        switch self {
        case .info:     return "info.circle.fill"
        case .success:  return "checkmark.circle.fill"
        case .warning:  return "exclamationmark.triangle.fill"
        case .error:    return "xmark.octagon.fill"
        }
    }
}

/// Plain-data toast item consumed by `ToastStackView`. App target is
/// responsible for mapping its domain toast type into this value.
public struct ToastItem: Identifiable, Hashable {
    public let id: String
    public let title: String
    public let message: String?
    public let kind: ToastKind

    public init(id: String, title: String, message: String?, kind: ToastKind) {
        self.id = id
        self.title = title
        self.message = message
        self.kind = kind
    }

    public static func == (lhs: ToastItem, rhs: ToastItem) -> Bool { lhs.id == rhs.id }
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// A bottom-aligned stack of toast cards. Pass from `.overlay(...)` at the
/// root of the main window.
public struct ToastStackView: View {
    private let items: [ToastItem]
    private let onDismiss: (String) -> Void

    public init(items: [ToastItem], onDismiss: @escaping (String) -> Void) {
        self.items = items
        self.onDismiss = onDismiss
    }

    public var body: some View {
        VStack(alignment: .trailing, spacing: Spacing.s) {
            Spacer(minLength: 0)
            ForEach(items) { item in
                ToastCard(item: item, onDismiss: { onDismiss(item.id) })
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .opacity.combined(with: .scale(scale: 0.95))
                    ))
            }
        }
        .animation(Motion.playful, value: items.map(\.id))
        .padding(Spacing.l)
        .allowsHitTesting(!items.isEmpty)
    }
}

private struct ToastCard: View {
    let item: ToastItem
    let onDismiss: () -> Void
    @State private var hovering = false

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.m) {
            Image(systemName: item.kind.symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(item.kind.tint)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(Typography.bodyStrong)
                if let message = item.message, !message.isEmpty {
                    Text(message)
                        .font(Typography.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: Spacing.s)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 22)
                    .background(
                        Circle().fill(hovering ? Palette.pressedOverlay : Palette.hoverOverlay)
                    )
            }
            .buttonStyle(.plain)
            .onHover { hovering = $0 }
        }
        .padding(Spacing.m)
        .frame(minWidth: 280, maxWidth: 420, alignment: .leading)
        .surface(.elevated, cornerRadius: Radius.medium, border: item.kind.tint.opacity(0.25))
    }
}
