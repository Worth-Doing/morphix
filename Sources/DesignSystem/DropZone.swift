import SwiftUI
import UniformTypeIdentifiers

public struct DropZone: View {
    private let title: String
    private let subtitle: String
    private let symbol: String
    private let onDrop: @MainActor ([URL]) -> Void
    private let onBrowse: (@MainActor () -> Void)?

    @State private var isTargeted = false
    @State private var hovering = false

    public init(
        title: String = "Drop files to convert",
        subtitle: String = "Photos, documents, audio, video, or a URL",
        symbol: String = "arrow.down.circle.fill",
        onBrowse: (@MainActor () -> Void)? = nil,
        onDrop: @MainActor @escaping ([URL]) -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.symbol = symbol
        self.onBrowse = onBrowse
        self.onDrop = onDrop
    }

    public var body: some View {
        VStack(spacing: Spacing.m) {
            Spacer(minLength: 0)

            ZStack {
                // Outer halo — only visible when targeted.
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.accentColor.opacity(isTargeted ? 0.22 : 0),
                                Color.accentColor.opacity(0)
                            ],
                            center: .center,
                            startRadius: 8,
                            endRadius: 72
                        )
                    )
                    .frame(width: 160, height: 160)
                    .scaleEffect(isTargeted ? 1 : 0.85)
                    .opacity(isTargeted ? 1 : 0)

                Circle()
                    .fill(Palette.panel)
                    .frame(width: 92, height: 92)
                    .elevation(.low)

                Image(systemName: symbol)
                    .font(.system(size: 40, weight: .medium))
                    .foregroundStyle(isTargeted ? Color.accentColor : .secondary)
                    .scaleEffect(isTargeted ? 1.08 : 1)
            }
            .animation(Motion.playful, value: isTargeted)

            VStack(spacing: Spacing.xs) {
                Text(title).font(Typography.title)
                Text(subtitle)
                    .font(Typography.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if let onBrowse {
                Button(action: { onBrowse() }) {
                    Label("Choose Files…", systemImage: "folder")
                }
                .controlSize(.large)
                .buttonStyle(.borderedProminent)
                .padding(.top, Spacing.xs)
            }

            HStack(spacing: Spacing.xs) {
                Text("or press")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                KeyCap(command: "O")
            }
            .padding(.top, Spacing.xs)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 320)
        .padding(Spacing.xxl)
        .background {
            RoundedRectangle(cornerRadius: Radius.xlarge, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isTargeted
                            ? [Color.accentColor.opacity(0.12), Color.accentColor.opacity(0.05)]
                            : [Palette.panel, Palette.panelElevated],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: Radius.xlarge, style: .continuous)
                .strokeBorder(
                    isTargeted ? Color.accentColor : Palette.borderStrong.opacity(hovering ? 1 : 0.7),
                    style: StrokeStyle(
                        lineWidth: isTargeted ? 2 : 1,
                        dash: [7, 5]
                    )
                )
        }
        .elevation(isTargeted ? .medium : (hovering ? .low : .none))
        .scaleEffect(isTargeted ? 1.005 : 1)
        .animation(Motion.gentle, value: isTargeted)
        .animation(Motion.gentle, value: hovering)
        .onHover { hovering = $0 }
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            Task { @MainActor in
                let urls = await Self.extractURLs(from: providers)
                if !urls.isEmpty { onDrop(urls) }
            }
            return true
        }
    }

    @MainActor
    private static func extractURLs(from providers: [NSItemProvider]) async -> [URL] {
        var results: [URL] = []
        for provider in providers {
            if provider.canLoadObject(ofClass: URL.self) {
                let url = await withCheckedContinuation { (cont: CheckedContinuation<URL?, Never>) in
                    _ = provider.loadObject(ofClass: URL.self) { value, _ in
                        cont.resume(returning: value)
                    }
                }
                if let url { results.append(url) }
            }
        }
        return results
    }
}
