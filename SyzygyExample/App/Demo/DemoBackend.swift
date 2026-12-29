import Foundation
import SyzygyFoundation
import SyzygyServices

/// The server of Demo mode. It answers every request inside the app and has no way to pass one on.
nonisolated final class DemoBackend: NetworkClientProtocol, @unchecked Sendable {
    /// A reserved domain that no real server can have.
    static let baseURL = URL(string: "https://demo.invalid")
    static let email = "demo@syzygy.dev"
    static let password = "demo1234"
    static let itemCount = 45

    private static let hour: Int64 = 3_600_000

    private let latency: Duration
    private let now: @Sendable () -> SyzygyTimestamp
    private let lock = NSLock()
    private var endedSessions: Set<String> = []

    init(latency: Duration = .milliseconds(250), now: @escaping @Sendable () -> SyzygyTimestamp = { .now() }) {
        self.latency = latency
        self.now = now
    }

    func execute(_ request: NetworkRequest) async throws -> NetworkResponse {
        // A short wait, so that the loading states can be seen.
        try await Task.sleep(for: latency)
        guard let url = URLComponents(string: request.url), url.host == Self.baseURL?.host else {
            return try reply(404)
        }
        switch (request.method, url.path) {
        case (.post, "/auth/login"): return try login(request)
        case (.post, "/auth/refresh"): return try refresh(request)
        case (.post, "/auth/logout"): return try logout(request)
        case (.get, "/me"): return try me(request)
        case (.get, "/items"): return try items(request, query: url.queryItems ?? [])
        default: return try reply(404)
        }
    }

    func dispose() {}

    // MARK: - Endpoints

    private func login(_ request: NetworkRequest) throws -> NetworkResponse {
        let body = request.body.flatMap { try? JSONDecoder().decode([String: String].self, from: $0) }
        guard body?["email"] == Self.email, body?["password"] == Self.password else { return try reply(401) }
        return try tokens(session: UUID().uuidString)
    }

    private func refresh(_ request: NetworkRequest) throws -> NetworkResponse {
        var form = URLComponents()
        form.percentEncodedQuery = request.body.flatMap { String(bytes: $0, encoding: .utf8) }
        let token = form.queryItems?.first { $0.name == "refresh_token" }?.value ?? ""
        guard let session = session(of: token, prefix: "demo-refresh", parts: 2) else { return try reply(401) }
        return try tokens(session: session)
    }

    private func logout(_ request: NetworkRequest) throws -> NetworkResponse {
        if let session = authorizedSession(request) {
            lock.withLock { _ = endedSessions.insert(session) }
        }
        return try reply(204)
    }

    private func me(_ request: NetworkRequest) throws -> NetworkResponse {
        guard authorizedSession(request) != nil else { return try reply(401) }
        return try reply(200, ["name": "Demo User", "email": Self.email])
    }

    private func items(_ request: NetworkRequest, query: [URLQueryItem]) throws -> NetworkResponse {
        guard authorizedSession(request) != nil else { return try reply(401) }
        func number(_ name: String, default fallback: Int) -> Int {
            query.first { $0.name == name }?.value.flatMap(Int.init) ?? fallback
        }
        let page = min(max(1, number("page", default: 1)), 1000)
        let size = min(max(1, number("page_size", default: 20)), 100)
        let newest = now().millisecondsSinceEpoch - 5 * 60_000
        let items = (1...Self.itemCount).dropFirst((page - 1) * size).prefix(size).map { number in
            let created = SyzygyTimestamp(millisecondsSinceEpoch: newest - Int64(number - 1) * Self.hour)
            return [
                "id": "\(number)",
                "title": "Activity \(number)",
                "created_at": created.date.formatted(.iso8601)
            ]
        }
        return try reply(200, ["items": items, "page": page, "page_size": size, "total": Self.itemCount])
    }

    // MARK: - Tokens

    // A token names its session, and an access token also says when it ends. That way a stored
    // session still works after the app restarts, with nothing kept here.

    private func tokens(session: String) throws -> NetworkResponse {
        let expiry = now().millisecondsSinceEpoch + Self.hour
        return try reply(200, [
            "access_token": "demo-access.\(session).\(expiry)",
            "refresh_token": "demo-refresh.\(session)",
            "expires_in": Self.hour / 1000
        ])
    }

    private func authorizedSession(_ request: NetworkRequest) -> String? {
        let header = request.headers["Authorization"] ?? ""
        guard header.hasPrefix("Bearer ") else { return nil }
        let token = String(header.dropFirst("Bearer ".count))
        guard let session = session(of: token, prefix: "demo-access", parts: 3),
              let expiry = token.split(separator: ".").last.flatMap({ Int64($0) }),
              expiry > now().millisecondsSinceEpoch else { return nil }
        return session
    }

    /// The session a token belongs to, or `nil` when it is not one of this backend's or has ended.
    private func session(of token: String, prefix: String, parts count: Int) -> String? {
        let parts = token.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == count, parts[0] == prefix, UUID(uuidString: parts[1]) != nil,
              !lock.withLock({ endedSessions.contains(parts[1]) }) else { return nil }
        return parts[1]
    }

    private func reply(_ status: Int, _ json: [String: Any] = [:]) throws -> NetworkResponse {
        NetworkResponse(
            statusCode: status,
            data: status == 204 ? Data() : try JSONSerialization.data(withJSONObject: json),
            headers: ["Content-Type": "application/json"]
        )
    }
}
