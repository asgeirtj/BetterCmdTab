import Foundation

/// Timestamped trace of every switch session, one line per event, in
/// ~/Library/Logs/BetterCmdTab/trace.log. Lines are written off the calling thread.
enum Trace {
    private static let queue = DispatchQueue(label: "BetterCmdTab.trace", qos: .utility)
    private static let maxBytes: UInt64 = 8 * 1024 * 1024
    private static let directory = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Logs/BetterCmdTab", isDirectory: true)
    private static var url: URL { directory.appendingPathComponent("trace.log") }
    private static var handle: FileHandle?
    private static var written: UInt64 = 0
    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return formatter
    }()

    static func log(_ message: @autoclosure () -> String) {
        let text = message()
        let now = Date()
        queue.async { write(now, text) }
    }

    private static func write(_ date: Date, _ text: String) {
        if handle == nil { open() }
        guard let handle, let data = "\(formatter.string(from: date)) \(text)\n".data(using: .utf8) else { return }
        handle.write(data)
        written += UInt64(data.count)
        if written > maxBytes { rotate() }
    }

    private static func open() {
        let manager = FileManager.default
        try? manager.createDirectory(at: directory, withIntermediateDirectories: true)
        if !manager.fileExists(atPath: url.path) { manager.createFile(atPath: url.path, contents: nil) }
        handle = try? FileHandle(forWritingTo: url)
        written = (try? handle?.seekToEnd()) ?? 0
    }

    private static func rotate() {
        try? handle?.close()
        handle = nil
        let previous = directory.appendingPathComponent("trace.1.log")
        try? FileManager.default.removeItem(at: previous)
        try? FileManager.default.moveItem(at: url, to: previous)
    }
}
