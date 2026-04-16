import SwiftUI

/// Renders a keyboard-shortcut badge, e.g. ⌘ K, ⌘ ⇧ O.
/// Use in menus, help popovers, and empty-state hints.
public struct KeyCap: View {
    private let keys: [String]

    public init(_ keys: String...) {
        self.keys = keys
    }

    public init(command: String) {
        self.keys = ["⌘", command.uppercased()]
    }

    public init(commandShift: String) {
        self.keys = ["⌘", "⇧", commandShift.uppercased()]
    }

    public var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, key in
                Text(key)
                    .font(Typography.keycap)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Palette.panel)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(Palette.border, lineWidth: Stroke.hairline)
                    )
            }
        }
    }
}
