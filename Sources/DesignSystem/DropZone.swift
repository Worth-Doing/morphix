import SwiftUI
import UniformTypeIdentifiers

public struct DropZone: View {
    private let title: String
    private let subtitle: String
    private let symbol: String
    private let onDrop: @MainActor ([URL]) -> Void
    private let onBrowse: (@MainActor () -> Void)?

    @State private var isTargeted: Bool = false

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
            Image(systemName: symbol)
                .font(.system(size: 44, weight: .medium))
                .foregroundStyle(isTargeted ? Color.accentColor : .secondary)
                .animation(.easeOut(duration: 0.15), value: isTargeted)

            VStack(spacing: Spacing.xs) {
                Text(title).font(Typography.title)
                Text(subtitle)
                    .font(Typography.body)
                    .foregroundStyle(.secondary)
            }

            if let onBrowse {
                Button(action: { onBrowse() }) {
                    Label("Choose Files…", systemImage: "folder")
                }
                .controlSize(.large)
                .buttonStyle(.borderedProminent)
                .padding(.top, Spacing.xs)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 280)
        .padding(Spacing.xxl)
        .background {
            RoundedRectangle(cornerRadius: Radius.xlarge, style: .continuous)
                .fill(isTargeted ? Color.accentColor.opacity(0.08) : Palette.panel)
                .animation(.easeOut(duration: 0.12), value: isTargeted)
        }
        .overlay {
            RoundedRectangle(cornerRadius: Radius.xlarge, style: .continuous)
                .strokeBorder(
                    isTargeted ? Color.accentColor : Palette.borderStrong,
                    style: StrokeStyle(lineWidth: isTargeted ? 2 : 1, dash: [6, 5])
                )
                .animation(.easeOut(duration: 0.12), value: isTargeted)
        }
        .onDrop(
            of: [.fileURL],
            isTargeted: $isTargeted
        ) { providers in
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
