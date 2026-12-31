import Combine
import Foundation
import SyzygyFoundation

// In-memory stand-ins for the Foundation contracts. Nothing leaves the device.

nonisolated struct FakeNetworkClient: NetworkClientProtocol {
    func execute(_ request: NetworkRequest) async throws -> NetworkResponse {
        let status = request.url.hasSuffix("/missing") ? 404 : 200
        let body = Data("\(request.method.rawValue) answered by a fake".utf8)
        return NetworkResponse(statusCode: status, data: body, headers: [:])
    }

    func dispose() {}
}

actor FakeStorage: StorageProvider {
    private var values: [String: Data] = [:]

    func get<T: Codable & Sendable>(_ key: StorageKey<T>) async throws -> T? {
        guard let data = values[key.identifier] else { return key.defaultValue }
        return try JSONDecoder().decode(T.self, from: data)
    }

    func set<T: Codable & Sendable>(_ value: T, for key: StorageKey<T>) async throws {
        values[key.identifier] = try JSONEncoder().encode(value)
    }

    func remove<T: Codable & Sendable>(_ key: StorageKey<T>) async throws {
        values[key.identifier] = nil
    }

    func clear() async throws {
        values = [:]
    }
}

nonisolated final class FakeAuthProvider: AuthProvider, @unchecked Sendable {
    private let subject = CurrentValueSubject<AuthState, Never>(.unauthenticated)

    var statePublisher: AnyPublisher<AuthState, Never> { subject.eraseToAnyPublisher() }
    var state: AuthState { subject.value }

    func authenticate(token: AuthToken) { subject.send(.authenticated(token: token)) }

    func refresh() async throws -> AuthToken {
        guard state.token != nil else { throw SyzygyFoundationError.authentication(underlying: nil) }
        let token = AuthToken(accessToken: "refreshed-token")
        authenticate(token: token)
        return token
    }

    func signOut() { subject.send(.unauthenticated) }
    func canUseBiometric() -> Bool { false }
    func authenticateWithBiometric(reason: String) async -> Bool { false }
    func refreshToken() async -> Bool { (try? await refresh()) != nil }
}

nonisolated final class FakeConnectivity: ConnectivityProvider, @unchecked Sendable {
    private let subject = CurrentValueSubject<ConnectivityState, Never>(.connected)

    var statePublisher: AnyPublisher<ConnectivityState, Never> { subject.eraseToAnyPublisher() }
    var state: ConnectivityState { subject.value }
    var isConnected: Bool { state.isConnected }

    func set(_ state: ConnectivityState) { subject.send(state) }
    func dispose() { subject.send(completion: .finished) }
}

nonisolated final class FakeLogger: TimestampingLogger, @unchecked Sendable {
    let clock = ShowcaseClock()
    private let lock = NSLock()
    private var entries: [LogEntry] = []

    var lines: [String] {
        lock.withLock { entries.map { "\(Int($0.timestamp.secondsSinceEpoch)) s, \($0.level): \($0.message)" } }
    }

    func log(_ entry: LogEntry) { lock.withLock { entries.append(entry) } }
    func currentTimestamp() -> SyzygyTimestamp { clock.now() }
}

nonisolated final class FakeAnalytics: AnalyticsProvider, @unchecked Sendable {
    private let lock = NSLock()
    private var calls: [String] = []

    var lines: [String] { lock.withLock { calls } }

    func track(_ event: AnalyticsEvent) {
        record("track \(event.name): \(event.properties.keys.sorted().joined(separator: ", "))")
    }

    func identify(userId: String, traits: [String: AnalyticsValue]) {
        record("identify \(userId): \(traits.count) trait(s)")
    }

    func reset() { lock.withLock { calls = [] } }

    private func record(_ line: String) { lock.withLock { calls.append(line) } }
}

/// Echoes every message back.
actor FakeWebSocket: WebSocketProvider {
    private(set) var connectionState = WebSocketConnectionState.disconnected
    private var messageContinuation: AsyncStream<WebSocketMessage>.Continuation?
    private var stateContinuation: AsyncStream<WebSocketConnectionState>.Continuation?

    func connectionStates() -> AsyncStream<WebSocketConnectionState> {
        let (stream, continuation) = AsyncStream.makeStream(of: WebSocketConnectionState.self)
        stateContinuation = continuation
        continuation.yield(connectionState)
        return stream
    }

    func messages() -> AsyncStream<WebSocketMessage> {
        let (stream, continuation) = AsyncStream.makeStream(of: WebSocketMessage.self)
        messageContinuation = continuation
        return stream
    }

    func connect(to url: URL) { move(to: .connected) }
    func disconnect() { move(to: .disconnected) }

    func send(text: String) throws { try echo(.text(text)) }
    func send(data: Data) throws { try echo(.data(data)) }

    func dispose() {
        move(to: .disconnected)
        messageContinuation?.finish()
        stateContinuation?.finish()
    }

    private func move(to state: WebSocketConnectionState) {
        connectionState = state
        stateContinuation?.yield(state)
    }

    private func echo(_ message: WebSocketMessage) throws {
        guard connectionState == .connected else { throw WebSocketError.notConnected }
        messageContinuation?.yield(message)
    }
}
