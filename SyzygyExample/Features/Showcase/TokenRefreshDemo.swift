import Foundation
import Observation
import SyzygyFoundation
import SyzygyServices

/// Several requests with an expired token share one refresh. It has its own auth provider
/// and in-memory storage, so the app's real session is never touched.
@Observable
final class TokenRefreshDemo {

    static let requestCount = 5

    struct Result: Equatable {
        let succeeded: Int
        let refreshes: Int
    }

    private(set) var result: Result?
    private(set) var isExpired = false
    private(set) var isRunning = false

    private let server: DemoServer
    private let provider: SyzygyAuthProvider
    private let client: AuthenticatedNetworkClient

    init(server: DemoServer = DemoServer()) {
        self.server = server
        let base = URLSessionNetworkClient(session: server.makeSession(), maxRetries: 0)
        provider = SyzygyAuthProvider(
            storage: DemoStorage(),
            refreshConfig: TokenRefreshConfig(endpoint: server.url("/auth/refresh")),
            networkClient: base
        )
        client = AuthenticatedNetworkClient(base: base, auth: provider, allowedHosts: [server.host])
    }

    func expireToken() {
        let past = SyzygyTimestamp.now().millisecondsSinceEpoch - 60_000
        provider.authenticate(token: AuthToken(
            accessToken: "expired",
            refreshToken: "refresh",
            expiresAt: SyzygyTimestamp(millisecondsSinceEpoch: past)
        ))
        isExpired = true
        result = nil
    }

    func sendRequests() async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }
        if provider.state.token == nil { expireToken() }
        let before = server.refreshCount
        let request = NetworkRequest(url: server.url("/profile"), method: .get)
        let succeeded = await withTaskGroup(of: Bool.self) { group in
            for _ in 0..<Self.requestCount {
                group.addTask { [client] in (try? await client.execute(request))?.isSuccess == true }
            }
            var count = 0
            for await ok in group where ok {
                count += 1
            }
            return count
        }
        result = Result(succeeded: succeeded, refreshes: server.refreshCount - before)
        isExpired = false
    }
}

/// Keeps the demo token in memory only.
actor DemoStorage: StorageProvider {
    private var values: [String: Data] = [:]

    func get<T: Codable & Sendable>(_ key: StorageKey<T>) async throws -> T? {
        try values[key.identifier].map { try JSONDecoder().decode(T.self, from: $0) } ?? key.defaultValue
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
