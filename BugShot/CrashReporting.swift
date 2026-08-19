import Darwin
import Foundation

enum CrashReporting {
    static let directory: URL = {
        let logs = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Logs/BugShot", isDirectory: true)
            ?? URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("BugShot", isDirectory: true)
        try? FileManager.default.createDirectory(at: logs, withIntermediateDirectories: true)
        return logs
    }()

    static var logFile: URL { directory.appendingPathComponent("bugshot.log") }
    static var crashFile: URL { directory.appendingPathComponent("crash.log") }

    static func install() {
        NSSetUncaughtExceptionHandler { exception in
            let text = """
            \(Date()) uncaught exception
            name: \(exception.name.rawValue)
            reason: \(exception.reason ?? "")
            stack:
            \((exception.callStackSymbols).joined(separator: "\n"))
            """
            CrashReporting.writeCrash(text)
        }

        signal(SIGABRT, bugshotSignal)
        signal(SIGILL, bugshotSignal)
        signal(SIGSEGV, bugshotSignal)
        signal(SIGFPE, bugshotSignal)
        signal(SIGBUS, bugshotSignal)
        signal(SIGTRAP, bugshotSignal)
    }

    static func log(_ message: String) {
        let line = "\(isoNow()) \(message)\n"
        guard let data = line.data(using: .utf8) else { return }
        if FileManager.default.fileExists(atPath: logFile.path) {
            if let handle = try? FileHandle(forWritingTo: logFile) {
                defer { try? handle.close() }
                do { try handle.seekToEnd() } catch {}
                try? handle.write(contentsOf: data)
            }
        } else {
            try? data.write(to: logFile)
        }
        NSLog("[BugShot] %@", message)
    }

    static func writeCrash(_ text: String) {
        let payload = "\(isoNow())\n\(text)\n\n"
        if let existing = try? String(contentsOf: crashFile, encoding: .utf8) {
            try? (existing + payload).write(to: crashFile, atomically: true, encoding: .utf8)
        } else {
            try? payload.write(to: crashFile, atomically: true, encoding: .utf8)
        }
        NSLog("[BugShot:crash] %@", text)
    }

    private static func isoNow() -> String {
        ISO8601DateFormatter().string(from: Date())
    }
}

private func bugshotSignal(_ sig: Int32) {
    CrashReporting.writeCrash("signal \(sig)")
    signal(sig, SIG_DFL)
    raise(sig)
}
