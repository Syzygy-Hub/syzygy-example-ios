import Foundation
import SyzygyCore
import SyzygyFoundation

// Stand-ins for the showcase. Nothing leaves the device.

/// A clock that only moves when told to.
nonisolated final class ShowcaseClock: TimeProvider, @unchecked Sendable {
    private let lock = NSLock()
    private var milliseconds: Int64 = 0

    func now() -> SyzygyTimestamp {
        lock.withLock { SyzygyTimestamp(millisecondsSinceEpoch: milliseconds) }
    }

    func since(_ timestamp: SyzygyTimestamp) -> SyzygyDuration {
        .milliseconds(now().millisecondsSinceEpoch - timestamp.millisecondsSinceEpoch)
    }

    func advance(seconds: Int64) { lock.withLock { milliseconds += seconds * 1000 } }
}

/// Keeps log lines so that they can be shown on screen.
nonisolated final class ShowcaseLogDestination: LogDestination, @unchecked Sendable {
    private let lock = NSLock()
    private var entries: [String] = []

    var lines: [String] { lock.withLock { entries } }

    func write(
        message: String,
        level: LogLevel,
        metadata: [String: String],
        timestamp: SyzygyTimestamp?,
        error: (any Error)?
    ) {
        let time = timestamp?.millisecondsSinceEpoch ?? 0
        lock.withLock { entries.append("\(level) at \(time) ms: \(message)") }
    }
}

/// Lines written from handlers and timers, shown by the entry that owns them.
@Observable
final class ShowcaseLines {
    private(set) var lines: [String] = []

    var text: String { lines.isEmpty ? "Nothing yet" : lines.suffix(4).joined(separator: "\n") }

    func add(_ line: String) { lines.append(line) }
}
