import Foundation

public enum MorphixPaths {
    public static let appName = "Morphix"

    public static func applicationSupport() throws -> URL {
        let fm = FileManager.default
        let base = try fm.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dir = base.appendingPathComponent(appName, isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public static func caches() throws -> URL {
        let fm = FileManager.default
        let base = try fm.url(
            for: .cachesDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dir = base.appendingPathComponent(appName, isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public static func tempWorkspace(_ jobID: String) throws -> URL {
        let root = try caches().appendingPathComponent("jobs", isDirectory: true)
        let dir = root.appendingPathComponent(jobID, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    public static func defaultDownloadsDirectory() -> URL {
        FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Downloads")
    }

    /// Produces a non-colliding output URL for a target filename inside a directory.
    /// Appends " (1)", " (2)" … before the extension when needed.
    public static func uniqueURL(in directory: URL, filename: String) -> URL {
        let fm = FileManager.default
        var candidate = directory.appendingPathComponent(filename)
        if !fm.fileExists(atPath: candidate.path) { return candidate }

        let ext = (filename as NSString).pathExtension
        let stem = (filename as NSString).deletingPathExtension

        var i = 1
        while true {
            let next = ext.isEmpty ? "\(stem) (\(i))" : "\(stem) (\(i)).\(ext)"
            candidate = directory.appendingPathComponent(next)
            if !fm.fileExists(atPath: candidate.path) { return candidate }
            i += 1
            if i > 9999 { return candidate } // give up, caller handles
        }
    }
}
