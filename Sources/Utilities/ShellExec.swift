import Foundation

public struct ShellExec {
    public struct Result: Sendable {
        public let exitCode: Int32
        public let stdout: String
        public let stderr: String
        public var isSuccess: Bool { exitCode == 0 }
    }

    public enum Error: Swift.Error, LocalizedError {
        case launchFailed(String)
        case nonZeroExit(Int32, String)

        public var errorDescription: String? {
            switch self {
            case .launchFailed(let msg): "Failed to launch tool: \(msg)"
            case .nonZeroExit(let code, let msg): "Tool exited with code \(code): \(msg)"
            }
        }
    }

    /// Safe, argv-only process runner. No shell interpolation. Designed for ffmpeg/pandoc-style
    /// adapters that will be added later.
    public static func run(
        executable: URL,
        arguments: [String],
        environment: [String: String]? = nil,
        timeout: TimeInterval? = nil
    ) throws -> Result {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        if let environment { process.environment = environment }

        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe

        do {
            try process.run()
        } catch {
            throw Error.launchFailed(error.localizedDescription)
        }

        if let timeout {
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { [weak process] in
                if process?.isRunning == true { process?.terminate() }
            }
        }

        process.waitUntilExit()

        let outData = try outPipe.fileHandleForReading.readToEnd() ?? Data()
        let errData = try errPipe.fileHandleForReading.readToEnd() ?? Data()

        return Result(
            exitCode: process.terminationStatus,
            stdout: String(data: outData, encoding: .utf8) ?? "",
            stderr: String(data: errData, encoding: .utf8) ?? ""
        )
    }

    public static func which(_ tool: String) -> URL? {
        let candidates = [
            "/opt/homebrew/bin/\(tool)",
            "/usr/local/bin/\(tool)",
            "/usr/bin/\(tool)"
        ]
        for path in candidates where FileManager.default.isExecutableFile(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        return nil
    }
}
