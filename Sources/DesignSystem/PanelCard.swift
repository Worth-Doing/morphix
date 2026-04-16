import SwiftUI

public struct PanelCard<Content: View>: View {
    private let content: Content
    private let padding: CGFloat
    private let cornerRadius: CGFloat
    private let style: SurfaceStyle

    public init(
        padding: CGFloat = Spacing.l,
        cornerRadius: CGFloat = Radius.large,
        style: SurfaceStyle = .raised,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.style = style
        self.content = content()
    }

    public var body: some View {
        content
            .padding(padding)
            .surface(style, cornerRadius: cornerRadius)
    }
}

public struct SectionHeader: View {
    private let title: String
    private let subtitle: String?
    private let trailing: AnyView?

    public init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = nil
    }

    public init<Trailing: View>(
        _ title: String,
        subtitle: String? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = AnyView(trailing())
    }

    public var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Typography.title)
                if let subtitle {
                    Text(subtitle)
                        .font(Typography.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            if let trailing { trailing }
        }
    }
}

public struct EmptyState: View {
    private let symbol: String
    private let title: String
    private let message: String
    private let action: (label: String, handler: () -> Void)?

    public init(symbol: String, title: String, message: String) {
        self.symbol = symbol
        self.title = title
        self.message = message
        self.action = nil
    }

    public init(
        symbol: String,
        title: String,
        message: String,
        actionLabel: String,
        action: @escaping () -> Void
    ) {
        self.symbol = symbol
        self.title = title
        self.message = message
        self.action = (actionLabel, action)
    }

    public var body: some View {
        VStack(spacing: Spacing.m) {
            ZStack {
                Circle()
                    .fill(Palette.panel)
                    .frame(width: 88, height: 88)
                    .elevation(.low)
                Image(systemName: symbol)
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(.secondary)
            }

            Text(title).font(Typography.title2)
            Text(message)
                .font(Typography.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 340)

            if let action {
                Button(action: action.handler) {
                    Text(action.label)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.top, Spacing.xs)
            }
        }
        .padding(Spacing.xxl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
