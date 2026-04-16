import Foundation

public enum AppTab: String, Hashable, CaseIterable, Identifiable, Sendable {
    case home
    case queue
    case history
    case presets
    case settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home:     "Convert"
        case .queue:    "Queue"
        case .history:  "History"
        case .presets:  "Presets"
        case .settings: "Settings"
        }
    }

    public var symbol: String {
        switch self {
        case .home:     "wand.and.stars"
        case .queue:    "list.bullet.rectangle.portrait"
        case .history:  "clock.arrow.circlepath"
        case .presets:  "slider.horizontal.3"
        case .settings: "gearshape"
        }
    }
}
