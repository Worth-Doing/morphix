import SwiftUI

/// Surface styles — the single source of truth for panel/card chrome.
/// Avoid handcrafting `RoundedRectangle(...).fill(...).overlay(...)` in
/// views; use `.surface(.card)` / `.surface(.raised)` instead.
public enum SurfaceStyle: Equatable, Sendable {
    /// Flat panel, tonal background, thin border. The default for inline sections.
    case card
    /// Slightly elevated, subtle shadow. For primary containers on a page.
    case raised
    /// Prominent elevation with soft shadow. For floating surfaces (toasts, popovers).
    case elevated
    /// Hero surface — the highest elevation, used sparingly.
    case hero
    /// Material-backed translucent chrome (inspector sidebars, toolbars).
    case glass
    /// Subtle pill / chip background.
    case chip
}

public struct SurfaceModifier: ViewModifier {
    let style: SurfaceStyle
    let cornerRadius: CGFloat
    let borderOverride: Color?

    public func body(content: Content) -> some View {
        content
            .background(background)
            .overlay(border)
            .elevation(elevation)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    @ViewBuilder private var background: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        switch style {
        case .card:
            shape.fill(Palette.panel)
        case .raised:
            shape.fill(Palette.panel)
        case .elevated:
            shape.fill(Palette.panelElevated)
        case .hero:
            shape.fill(Palette.panelElevated)
        case .glass:
            shape.fill(.ultraThinMaterial)
        case .chip:
            shape.fill(Palette.panel.opacity(0.6))
        }
    }

    @ViewBuilder private var border: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .strokeBorder(borderOverride ?? defaultBorder, lineWidth: borderWidth)
    }

    private var defaultBorder: Color {
        switch style {
        case .card, .chip:                return Palette.border
        case .raised, .elevated:          return Palette.border
        case .hero:                       return Palette.borderStrong
        case .glass:                      return Palette.borderStrong
        }
    }

    private var borderWidth: CGFloat {
        switch style {
        case .card, .chip:                return Stroke.thin
        case .raised, .elevated, .hero:   return Stroke.thin
        case .glass:                      return Stroke.hairline
        }
    }

    private var elevation: Elevation {
        switch style {
        case .card, .chip:    return .none
        case .raised:         return .low
        case .elevated:       return .medium
        case .hero:           return .high
        case .glass:          return .low
        }
    }
}

public extension View {
    /// Applies a `SurfaceStyle` as background, border, elevation, and clip.
    /// Use this for every panel/card/chip in the app.
    func surface(
        _ style: SurfaceStyle,
        cornerRadius: CGFloat = Radius.large,
        border: Color? = nil
    ) -> some View {
        modifier(SurfaceModifier(style: style, cornerRadius: cornerRadius, borderOverride: border))
    }
}
