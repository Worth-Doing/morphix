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

public enum Typography {
    public static let display = Font.system(size: 32, weight: .bold, design: .default).leading(.tight)
    public static let title = Font.system(size: 22, weight: .semibold, design: .default)
    public static let title2 = Font.system(size: 17, weight: .semibold, design: .default)
    public static let body = Font.system(size: 13, weight: .regular, design: .default)
    public static let bodyStrong = Font.system(size: 13, weight: .semibold, design: .default)
    public static let caption = Font.system(size: 11, weight: .regular, design: .default)
    public static let captionStrong = Font.system(size: 11, weight: .semibold, design: .default)
    public static let mono = Font.system(size: 12, weight: .regular, design: .monospaced)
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
