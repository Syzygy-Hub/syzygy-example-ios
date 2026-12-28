import Combine
import Foundation
import SyzygyFoundation

// Stand-ins for the showcase. Nothing leaves the device.

/// An error the screens can show.
nonisolated struct UIShowcaseError: SyzygyError {
    var code: SyzygyErrorCode
    var message: String
    var severity: SyzygyErrorSeverity { .error }
    var underlyingError: (any Error)? { nil }

    static let timeout = UIShowcaseError(code: .timeout, message: "The demo server took too long.")
    static let notFound = UIShowcaseError(code: .notFound, message: "That item no longer exists.")
}

/// Writes what UI logs and tracks as lines of text.
nonisolated struct UIShowcaseRecorder: LoggerProtocol, AnalyticsProvider {
    let onLine: @Sendable (String) -> Void

    func log(_ entry: LogEntry) {
        let metadata = entry.metadata.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }
        onLine((["Log: \(entry.message)"] + metadata).joined(separator: " "))
    }

    func track(_ event: AnalyticsEvent) {
        let properties = event.properties.sorted { $0.key < $1.key }.map { key, value in
            guard case .string(let text) = value else { return "\(key)=\(value)" }
            return "\(key)=\(text)"
        }
        onLine((["Track: \(event.name)"] + properties).joined(separator: " "))
    }

    func identify(userId: String, traits: [String: AnalyticsValue]) {}

    func reset() {}
}

/// A detector the screen switches by hand.
nonisolated final class ShowcaseDetector: ConnectivityProvider, @unchecked Sendable {
    private let subject = CurrentValueSubject<ConnectivityState, Never>(.connected)

    var state: ConnectivityState { subject.value }
    var statePublisher: AnyPublisher<ConnectivityState, Never> { subject.eraseToAnyPublisher() }
    var isConnected: Bool { state.isConnected }

    func report(_ state: ConnectivityState) { subject.send(state) }

    func dispose() { subject.send(completion: .finished) }
}
