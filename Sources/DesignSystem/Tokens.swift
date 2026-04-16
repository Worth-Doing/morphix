import SwiftUI

public enum Spacing {
    public static let xxs: CGFloat = 2
    public static let xs: CGFloat  = 4
    public static let s: CGFloat   = 8
    public static let m: CGFloat   = 12
    public static let l: CGFloat   = 16
    public static let xl: CGFloat  = 24
    public static let xxl: CGFloat = 32
    public static let xxxl: CGFloat = 48
}

public enum Radius {
    public static let small: CGFloat  = 6
    public static let medium: CGFloat = 10
    public static let large: CGFloat  = 16
    public static let xlarge: CGFloat = 22
}

public enum Stroke {
    public static let hairline: CGFloat = 0.5
    public static let thin: CGFloat = 1
    public static let medium: CGFloat = 1.5
    public static let thick: CGFloat = 2
}

public enum Typography {
    public static let display = Font.system(size: 32, weight: .bold, design: .default).leading(.tight)
    public static let title = Font.system(size: 22, weight: .semibold, design: .default)
    public static let title2 = Font.system(size: 17, weight: .semibold, design: .default)
    public static let body = Font.system(size: 13, weight: .regular, design: .default)
    public static let bodyStrong = Font.system(size: 13, weight: .semibold, design: .default)
    public static let caption = Font.system(size: 11, weight: .regular, design: .default)
    public static let captionStrong = Font.system(size: 11, weight: .semibold, design: .default)
    public static let mono = Font.system(size: 12, weight: .regular, design: .monospaced)
    public static let keycap = Font.system(size: 10.5, weight: .semibold, design: .rounded)
}

/// Motion presets — use these instead of ad-hoc `.easeOut(duration:)` calls so
/// animation feel is consistent across the app.
public enum Motion {
    /// Fast, crisp — button press, hover, toggle.
    public static let snap = Animation.spring(response: 0.25, dampingFraction: 0.9)
    /// Smooth — tab crossfade, panel reveal, sheet chrome.
    public static let gentle = Animation.spring(response: 0.35, dampingFraction: 0.85)
    /// Expressive — entering content (toast, drawer), playful but still native.
    public static let playful = Animation.spring(response: 0.45, dampingFraction: 0.72)
    /// Very slow, smooth — used sparingly for large spatial changes.
    public static let grand = Animation.spring(response: 0.6, dampingFraction: 0.8)

    public static let easeStandard = Animation.easeOut(duration: 0.18)
    public static let easeSlow = Animation.easeInOut(duration: 0.28)
}

/// Elevation tokens — single source of truth for shadows. Always layered onto
/// a rounded surface, never raw. Colors intentionally favor subtle black
/// shadows (dark-mode adaptive via `.black.opacity`).
public struct Elevation: Sendable, Equatable {
    public let color: Color
    public let radius: CGFloat
    public let y: CGFloat

    public init(color: Color, radius: CGFloat, y: CGFloat) {
        self.color = color
        self.radius = radius
        self.y = y
    }

    public static let none = Elevation(color: .clear, radius: 0, y: 0)
    public static let low = Elevation(color: .black.opacity(0.06), radius: 4, y: 1)
    public static let medium = Elevation(color: .black.opacity(0.10), radius: 10, y: 3)
    public static let high = Elevation(color: .black.opacity(0.18), radius: 24, y: 10)
    public static let overlay = Elevation(color: .black.opacity(0.28), radius: 36, y: 14)
}

public extension View {
    /// Applies an `Elevation` token as a drop shadow.
    func elevation(_ elevation: Elevation) -> some View {
        shadow(color: elevation.color, radius: elevation.radius, x: 0, y: elevation.y)
    }
}

public enum Palette {
    public static let background = Color(nsColor: .windowBackgroundColor)
    public static let panel = Color(nsColor: .controlBackgroundColor)
    public static let panelElevated = Color(nsColor: .underPageBackgroundColor)
    public static let border = Color.primary.opacity(0.08)
    public static let borderStrong = Color.primary.opacity(0.16)
    public static let textPrimary = Color.primary
    public static let textSecondary = Color.secondary
    public static let accent = Color.accentColor

    // Semantic colors — use these for status, not raw .red/.green.
    public static let success = Color(red: 0.20, green: 0.70, blue: 0.35)
    public static let warning = Color(red: 0.95, green: 0.60, blue: 0.10)
    public static let danger  = Color(red: 0.92, green: 0.32, blue: 0.30)
    public static let info    = Color(red: 0.30, green: 0.55, blue: 0.95)

    /// Subtle overlay fill for hover states on interactive surfaces.
    public static let hoverOverlay = Color.primary.opacity(0.04)
    /// Stronger overlay fill for pressed / selected surfaces.
    public static let pressedOverlay = Color.primary.opacity(0.08)

    public static func familyTint(_ name: String) -> Color {
        switch name {
        case "document":  return Color(red: 0.28, green: 0.46, blue: 0.92)
        case "image":     return Color(red: 0.95, green: 0.45, blue: 0.30)
        case "audio":     return Color(red: 0.85, green: 0.22, blue: 0.50)
        case "video":     return Color(red: 0.55, green: 0.30, blue: 0.85)
        case "archive":   return Color(red: 0.55, green: 0.55, blue: 0.55)
        case "subtitle":  return Color(red: 0.20, green: 0.65, blue: 0.50)
        case "data":      return Color(red: 0.30, green: 0.60, blue: 0.80)
        case "webpage":   return Color(red: 0.98, green: 0.60, blue: 0.10)
        default:          return .gray
        }
    }
}
