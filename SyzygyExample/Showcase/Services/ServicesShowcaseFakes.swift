import Foundation
import SyzygyFoundation
import SyzygyServices

// Stand-ins for the showcase. Nothing leaves the device.

/// Lines collected from callbacks on any thread.
nonisolated final class ShowcaseLineStore: @unchecked Sendable {
    private let lock = NSLock()
    private var entries: [String] = []

    var lines: [String] { lock.withLock { entries } }

    func add(_ line: String) { lock.withLock { entries.append(line) } }
}

/// Keeps log messages with their metadata, to show what would be written to a log.
nonisolated final class ShowcaseRequestLogger: LoggerProtocol, @unchecked Sendable {
    let store = ShowcaseLineStore()

    func log(_ entry: LogEntry) {
        let metadata = entry.metadata.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }
        store.add(([entry.message] + metadata).joined(separator: "\n"))
    }
}

/// A remote config endpoint: each request returns the next version.
nonisolated final class ShowcaseConfigClient: NetworkClientProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private var version = 0

    var requestCount: Int { lock.withLock { version } }

    func execute(_ request: NetworkRequest) async throws -> NetworkResponse {
        let number = lock.withLock { () -> Int in
            version += 1
            return version
        }
        let json = #"{"version":\#(number),"new_checkout":\#(!number.isMultiple(of: 2))}"#
        return NetworkResponse(statusCode: 200, data: Data(json.utf8), headers: [:])
    }

    func dispose() {}
}

/// The app's own `CrashReporter`: keeps everything in memory and sends nothing.
nonisolated final class ShowcaseCrashReporter: CrashReporter, @unchecked Sendable {
    let store = ShowcaseLineStore()
    private let timeProvider: any TimeProvider

    init(timeProvider: any TimeProvider) {
        self.timeProvider = timeProvider
    }

    func recordError(_ error: any Error, metadata: [String: String]) {
        store.add("error: \((error as? any SyzygyError)?.message ?? error.localizedDescription)")
    }

    func reportCrash(message: String, metadata: [String: String]) { store.add("crash: \(message)") }

    func setUserContext(userId: String, email: String?) { store.add("user: \(userId)") }

    func setMetadata(key: String, value: String) { store.add("metadata: \(key)=\(value)") }

    func leaveBreadcrumb(message: String, metadata: [String: String]?) {
        let milliseconds = timeProvider.now().millisecondsSinceEpoch
        let crumb = Breadcrumb(
            message: message,
            metadata: metadata ?? [:],
            timestamp: Date(timeIntervalSince1970: Double(milliseconds) / 1000)
        )
        store.add("breadcrumb at \(Int(crumb.timestamp.timeIntervalSince1970)) s: \(crumb.message)")
    }

    func clearBreadcrumbs() { store.add("breadcrumbs cleared") }
}
