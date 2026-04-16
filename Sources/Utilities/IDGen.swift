import Foundation

public enum IDGen {
    public static func short() -> String {
        let uuid = UUID().uuidString
        return String(uuid.prefix(8)).lowercased()
    }

    public static func full() -> String {
        UUID().uuidString
    }
}
