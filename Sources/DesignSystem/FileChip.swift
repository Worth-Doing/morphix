import SwiftUI

public struct FileChip: View {
    public struct Model: Hashable {
        public let title: String
        public let subtitle: String
        public let symbol: String
        public let family: String    // matches Palette.familyTint

        public init(title: String, subtitle: String, symbol: String, family: String) {
            self.title = title
            self.subtitle = subtitle
            self.symbol = symbol
            self.family = family
        }
    }

    private let model: Model
    private let onRemove: (() -> Void)?

    @State private var hovering = false
    @State private var removeHovering = false

    public init(model: Model, onRemove: (() -> Void)? = nil) {
        self.model = model
        self.onRemove = onRemove
    }

    public var body: some View {
        HStack(spacing: Spacing.m) {
            ZStack {
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .fill(Palette.familyTint(model.family).opacity(0.15))
                Image(systemName: model.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.familyTint(model.family))
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(model.title)
                    .font(Typography.bodyStrong)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(model.subtitle)
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            if let onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(removeHovering ? Palette.danger : .secondary)
                        .frame(width: 20, height: 20)
                        .background(
                            Circle().fill(
                                removeHovering
                                    ? Palette.danger.opacity(0.12)
                                    : Palette.panelElevated
                            )
                        )
                }
                .buttonStyle(.plain)
                .onHover { removeHovering = $0 }
                .opacity(hovering ? 1 : 0.6)
                .animation(Motion.snap, value: hovering)
                .animation(Motion.snap, value: removeHovering)
            }
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s)
        .background(
            RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                .fill(hovering ? Palette.panelElevated : Palette.panel)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                .strokeBorder(hovering ? Palette.borderStrong : Palette.border, lineWidth: Stroke.thin)
        )
        .elevation(hovering ? .low : .none)
        .animation(Motion.snap, value: hovering)
        .onHover { hovering = $0 }
    }
}

/// Selectable format pill for the composer's "Convert to" grid. Extracted
/// from ComposerView so other surfaces (command palette, history re-run)
/// can use the same style.
public struct TargetPill: View {
    private let label: String
    private let symbolName: String?
    private let isSelected: Bool
    private let onSelect: () -> Void

    @State private var hovering = false

    public init(
        label: String,
        symbolName: String? = nil,
        isSelected: Bool,
        onSelect: @escaping () -> Void
    ) {
        self.label = label
        self.symbolName = symbolName
        self.isSelected = isSelected
        self.onSelect = onSelect
    }

    public var body: some View {
        Button(action: onSelect) {
            HStack(spacing: Spacing.xs) {
                if let symbolName {
                    Image(systemName: symbolName)
                        .font(.system(size: 11, weight: .semibold))
                }
                Text(label)
                    .font(Typography.bodyStrong)
                    .lineLimit(1)
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.s)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: isSelected ? Stroke.medium : Stroke.thin)
            )
            .foregroundStyle(isSelected ? Color.accentColor : (hovering ? .primary : .primary))
            .elevation(isSelected ? .low : .none)
            .scaleEffect(isSelected ? 1.0 : (hovering ? 1.0 : 1.0))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(Motion.snap, value: isSelected)
        .animation(Motion.snap, value: hovering)
    }

    private var background: Color {
        if isSelected { return Color.accentColor.opacity(0.14) }
        if hovering   { return Palette.panelElevated }
        return Palette.panel
    }

    private var borderColor: Color {
        if isSelected { return Color.accentColor }
        if hovering   { return Palette.borderStrong }
        return Palette.border
    }
}

public struct ProgressPill: View {
    public enum Status {
        case queued
        case running(Double)  // 0..1
        case completed
        case failed
        case cancelled
    }

    private let status: Status
    private let detail: String?

    public init(status: Status, detail: String? = nil) {
        self.status = status
        self.detail = detail
    }

    public var body: some View {
        HStack(spacing: Spacing.xs) {
            icon
            Text(label).font(Typography.captionStrong)
            if case .running(let p) = status {
                ProgressView(value: p)
                    .progressViewStyle(.linear)
                    .frame(width: 80)
            }
            if let detail {
                Text(detail)
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, 5)
        .background(background, in: Capsule())
        .foregroundStyle(foreground)
        .overlay(
            Capsule().stroke(foreground.opacity(0.2), lineWidth: Stroke.thin)
        )
    }

    private var icon: some View {
        Group {
            switch status {
            case .queued:       Image(systemName: "clock")
            case .running:      Image(systemName: "arrow.triangle.2.circlepath")
            case .completed:    Image(systemName: "checkmark.circle.fill")
            case .failed:       Image(systemName: "exclamationmark.triangle.fill")
            case .cancelled:    Image(systemName: "xmark.circle.fill")
            }
        }
        .font(.system(size: 10, weight: .bold))
    }

    private var label: String {
        switch status {
        case .queued:       return "Queued"
        case .running:      return "Converting"
        case .completed:    return "Done"
        case .failed:       return "Failed"
        case .cancelled:    return "Cancelled"
        }
    }

    private var foreground: Color {
        switch status {
        case .queued:       return .secondary
        case .running:      return Palette.accent
        case .completed:    return Palette.success
        case .failed:       return Palette.danger
        case .cancelled:    return Palette.warning
        }
    }

    private var background: Color { foreground.opacity(0.10) }
}
