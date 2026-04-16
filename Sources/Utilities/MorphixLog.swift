import Foundation
import OSLog

public enum MorphixLog {
    public static let subsystem = "app.morphix"

    public static let app       = Logger(subsystem: subsystem, category: "app")
    public static let engine    = Logger(subsystem: subsystem, category: "engine")
    public static let queue     = Logger(subsystem: subsystem, category: "queue")
    public static let adapter   = Logger(subsystem: subsystem, category: "adapter")
    public static let inspect   = Logger(subsystem: subsystem, category: "inspect")
    public static let urlImport = Logger(subsystem: subsystem, category: "url")
    public static let store     = Logger(subsystem: subsystem, category: "store")
    public static let ui        = Logger(subsystem: subsystem, category: "ui")
}
