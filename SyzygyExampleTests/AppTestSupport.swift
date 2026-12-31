import Foundation
import SyzygyAI
import SyzygyCore
import SyzygyFoundation
import SyzygyServices
import Testing
@testable import SyzygyExample

/// A real server with scripted answers. It records what it receives.
nonisolated final class ScriptedServer: NetworkClientProtocol, @unchecked Sendable {
    enum Reply: Sendable {
        case tokens(expiresIn: Int = 3600)
        case json(String)
        case status(Int)
        case offline
    }

    private let lock = NSLock()
    private var replies: [String: Reply]
    private var received: [NetworkRequest] = []

    init(_ replies: [String: Reply] = [:]) {
        self.replies = replies
    }

    var requests: [NetworkRequest] { lock.withLock { received } }

    func set(_ reply: Reply, for path: String) {
        lock.withLock { replies[path] = reply }
    }

    func execute(_ request: NetworkRequest) async throws -> NetworkResponse {
        let path = URLComponents(string: request.url)?.path ?? ""
        let reply = lock.withLock { () -> Reply in
            received.append(request)
            return replies[path] ?? .status(404)
        }
        switch reply {
        case .tokens(let expiresIn):
            return ok(#"{"access_token":"a1","refresh_token":"r1","expires_in":\#(expiresIn)}"#)
        case .json(let text):
            return ok(text)
        case .status(let code):
            let kind: SyzygyErrorCode = code == 401 ? .unauthenticated : .serverError
            throw NetworkServiceError(code: kind, message: "HTTP \(code)", statusCode: code)
        case .offline:
            throw NetworkServiceError(code: .networkUnavailable, message: "offline")
        }
    }

    func dispose() {}

    private func ok(_ text: String) -> NetworkResponse {
        NetworkResponse(statusCode: 200, data: Data(text.utf8), headers: [:])
    }
}

/// Reads nothing and fails every write.
nonisolated struct BrokenStorage: StorageProvider {
    func get<T: Codable & Sendable>(_ key: StorageKey<T>) async throws -> T? { key.defaultValue }
    func set<T: Codable & Sendable>(_ value: T, for key: StorageKey<T>) async throws { throw Failure() }
    func remove<T: Codable & Sendable>(_ key: StorageKey<T>) async throws { throw Failure() }
    func clear() async throws { throw Failure() }

    private struct Failure: Error {}
}

/// An AI service with scripted answers. It records what it receives.
nonisolated final class ScriptedTransport: AITransport, @unchecked Sendable {
    private let lock = NSLock()
    private var reply: (status: Int, text: String)
    private var received: [AITransportRequest] = []

    init(status: Int = 500, _ text: String = "") {
        reply = (status, text)
    }

    var requests: [AITransportRequest] { lock.withLock { received } }

    func send(_ request: AITransportRequest) async throws -> AITransportResponse {
        let reply = lock.withLock {
            received.append(request)
            return self.reply
        }
        let body = AsyncThrowingStream<Data, any Error> { continuation in
            continuation.yield(Data(reply.text.utf8))
            continuation.finish()
        }
        return AITransportResponse(status: reply.status, headers: ["Content-Type": "text/event-stream"], body: body)
    }
}

let unconfigured = AppConfig(environment: .debug, apiBaseURL: "")

/// One installed app. Its storage outlives a launch, so `launch()` again is a restart.
@MainActor
final class TestApp {
    /// What was stored when the dependencies were built.
    struct Build {
        let demoMode: Bool
        let saved: Bool
        let hasDemoToken: Bool
    }

    let demoStorage = MemoryStorage()
    let realStorage = MemoryStorage()
    let keyStorage: any StorageProvider
    let aiTransport: ScriptedTransport
    let server: ScriptedServer
    let settings: UserDefaultsStorageProvider
    /// Replace it with `BrokenStorage` to make saving fail.
    var preferences: AppPreferences
    private(set) var builds: [Build] = []

    private let config: AppConfig

    /// - Parameter demoMode: The saved value; `nil` for a first start.
    init(
        config: AppConfig = liveConfig,
        demoMode: Bool? = nil,
        server: ScriptedServer = ScriptedServer(),
        keyStorage: any StorageProvider = MemoryStorage(),
        aiTransport: ScriptedTransport = ScriptedTransport()
    ) async throws {
        self.keyStorage = keyStorage
        self.aiTransport = aiTransport
        self.config = config
        self.server = server
        settings = UserDefaultsStorageProvider(
            defaults: try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        )
        preferences = AppPreferences(storage: settings)
        if let demoMode { try await preferences.setDemoMode(demoMode) }
    }

    func launch() async -> AppRuntime {
        let runtime = AppRuntime(preferences: preferences) { [self] demoMode, setAppearance in
            let saved = await preferences.demoMode()
            let token = await token(in: demoStorage)
            builds.append(Build(demoMode: demoMode, saved: saved, hasDemoToken: token != nil))
            return await AppDependencies.makeContainer(
                config: config,
                options: AppDependencies.Options(
                    demoMode: demoMode,
                    demoBackend: DemoBackend(latency: .zero),
                    preferences: settings,
                    keyStorage: keyStorage,
                    aiTransport: aiTransport,
                    setAppearance: setAppearance
                ),
                storage: demoMode ? demoStorage : realStorage,
                transport: server
            )
        }
        await runtime.start()
        return runtime
    }

    func token(in storage: MemoryStorage) async -> AuthToken? {
        try? await storage.get(StorageKey(identifier: SyzygyAuthProvider.tokenStorageIdentifier))
    }
}

@MainActor
extension AppRuntime {
    var session: SessionModel? { running?.session }
    var isSignedIn: Bool { session?.user != nil }

    func signIn(email: String = DemoBackend.email, password: String = DemoBackend.password) async throws {
        try await session?.repository.login(email: email, password: password)
        _ = await eventually { self.isSignedIn }
    }
}

/// `false` only when this build may not use the Keychain, as in an unsigned build. Any other
/// failure counts as available, so that the test runs and reports it.
nonisolated func keychainIsAvailable() async -> Bool {
    let storage = KeychainStorageProvider(service: "test-\(UUID().uuidString)")
    let key = StorageKey<Bool>(identifier: "probe")
    do {
        try await storage.set(true, for: key)
        try await storage.remove(key)
    } catch let error as StorageServiceError {
        return !error.message.contains("\(errSecMissingEntitlement)")
    } catch {}
    return true
}

/// Changes that arrive on the main queue need a moment.
@MainActor
func eventually(_ condition: () async -> Bool) async -> Bool {
    for _ in 0..<300 {
        if await condition() { return true }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return false
}
