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
                        .foregroundStyle(.secondary)
                        .frame(width: 18, height: 18)
                        .background(Palette.panelElevated, in: Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s)
        .background(Palette.panel, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                .stroke(Palette.border, lineWidth: 1)
        )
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
            Capsule().stroke(foreground.opacity(0.2), lineWidth: 1)
        )
    }

    private var icon: some View {
        Group {
            switch status {
            case .queued:
                Image(systemName: "clock")
            case .running:
                Image(systemName: "arrow.triangle.2.circlepath")
            case .completed:
                Image(systemName: "checkmark.circle.fill")
            case .failed:
                Image(systemName: "exclamationmark.triangle.fill")
            case .cancelled:
                Image(systemName: "xmark.circle.fill")
            }
        }
        .font(.system(size: 10, weight: .bold))
    }

    private var label: String {
        switch status {
        case .queued:          return "Queued"
        case .running:         return "Converting"
        case .completed:       return "Done"
        case .failed:          return "Failed"
        case .cancelled:       return "Cancelled"
        }
    }

    private var foreground: Color {
        switch status {
        case .queued:          return .secondary
        case .running:         return .accentColor
        case .completed:       return .green
        case .failed:          return .red
        case .cancelled:       return .orange
        }
    }

    private var background: Color {
        foreground.opacity(0.10)
    }
}
