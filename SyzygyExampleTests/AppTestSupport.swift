import Foundation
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
    let server: ScriptedServer
    let settings: UserDefaultsStorageProvider
    let preferences: AppPreferences
    private(set) var builds: [Build] = []

    private let config: AppConfig

    /// - Parameter demoMode: The saved value; `nil` for a first start.
    init(
        config: AppConfig = liveConfig, demoMode: Bool? = nil, server: ScriptedServer = ScriptedServer()
    ) async throws {
        self.config = config
        self.server = server
        settings = UserDefaultsStorageProvider(
            defaults: try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        )
        preferences = AppPreferences(storage: settings)
        if let demoMode { try await preferences.setDemoMode(demoMode) }
    }

    func launch() async -> AppRuntime {
        let runtime = AppRuntime(preferences: preferences) { [self] demoMode in
            let saved = await preferences.demoMode()
            let token = await token(in: demoStorage)
            builds.append(Build(demoMode: demoMode, saved: saved, hasDemoToken: token != nil))
            return await AppDependencies.makeContainer(
                config: config,
                demoMode: demoMode,
                preferences: settings,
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

extension AppRuntime {
    var session: SessionModel? { running?.session }
    var isSignedIn: Bool { session?.user != nil }

    func signIn(email: String = DemoBackend.email, password: String = DemoBackend.password) async throws {
        try await session?.repository.login(email: email, password: password)
        _ = await eventually { self.isSignedIn }
    }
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
