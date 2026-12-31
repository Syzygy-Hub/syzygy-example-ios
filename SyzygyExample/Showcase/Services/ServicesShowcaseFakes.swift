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
