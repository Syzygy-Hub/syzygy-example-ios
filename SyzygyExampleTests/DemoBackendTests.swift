import Foundation
import SyzygyFoundation
import SyzygyServices
import Testing
@testable import SyzygyExample

@MainActor
struct DemoBackendTests {
    private static let start = SyzygyTimestamp(millisecondsSinceEpoch: 1_800_000_000_000)

    private let clock = Clock(DemoBackendTests.start)
    private let backend: DemoBackend

    init() {
        backend = DemoBackend(latency: .zero) { [clock] in clock.now }
    }

    @Test func onlyTheDemoAccountSignsIn() async throws {
        #expect(try await login(password: "wrong").statusCode == 401)
        #expect(try await login(email: "a@b.co").statusCode == 401)

        let body = try json(await login())
        #expect((body["access_token"] as? String)?.hasPrefix("demo-") == true)
        #expect((body["refresh_token"] as? String)?.hasPrefix("demo-") == true)
        #expect(body["expires_in"] as? Int == 3600)
    }

    @Test func dataNeedsAValidToken() async throws {
        let access = try await tokens().access
        for path in ["/me", "/items"] {
            #expect(try await get(path, token: nil).statusCode == 401)
            #expect(try await get(path, token: "demo-access").statusCode == 401)
            #expect(try await get(path, token: access).statusCode == 200)
        }
        clock.advance(milliseconds: 3_600_000)
        #expect(try await get("/me", token: access).statusCode == 401)
    }

    @Test func meIsTheDemoUser() async throws {
        let body = try json(await get("/me", token: try await tokens().access))
        #expect(body as? [String: String] == ["name": "Demo User", "email": "demo@syzygy.dev"])
    }

    @Test func refreshTakesOnlyItsOwnToken() async throws {
        let refresh = try await tokens().refresh
        for wrong in ["", "real-refresh", "demo-refresh.nonsense"] {
            #expect(try await self.refresh(wrong).statusCode == 401)
        }
        let body = try json(await self.refresh(refresh))
        #expect(try await get("/me", token: body["access_token"] as? String).statusCode == 200)
    }

    @Test func logoutEndsTheSession() async throws {
        let tokens = try await tokens()
        #expect(try await send(.post, "/auth/logout", token: tokens.access).statusCode == 204)
        #expect(try await get("/me", token: tokens.access).statusCode == 401)
        #expect(try await refresh(tokens.refresh).statusCode == 401)
    }

    @Test func itemsArePagedNewestFirst() async throws {
        let access = try await tokens().access
        let first = try json(await get("/items?page=1&page_size=20", token: access))
        let items = try #require(first["items"] as? [[String: String]])
        #expect(items.count == 20)
        #expect(items[0]["title"] == "Activity 1")
        #expect(items[0]["created_at"] == date(minutesAgo: 5))
        #expect(items[1]["created_at"] == date(minutesAgo: 65))
        #expect(first["total"] as? Int == 45 && first["page"] as? Int == 1 && first["page_size"] as? Int == 20)

        let last = try json(await get("/items?page=3&page_size=20", token: access))
        #expect((last["items"] as? [[String: String]])?.compactMap { $0["title"] }
            == (41...45).map { "Activity \($0)" })
        let beyond = try json(await get("/items?page=4&page_size=20", token: access))
        #expect((beyond["items"] as? [Any])?.isEmpty == true)
    }

    @Test func anythingElseIsNotFound() async throws {
        let access = try await tokens().access
        #expect(try await get("/unknown", token: access).statusCode == 404)
        #expect(try await send(.delete, "/me", token: access).statusCode == 404)
        let elsewhere = NetworkRequest(url: "https://api.example.test/me", method: .get)
        #expect(try await backend.execute(elsewhere).statusCode == 404)
    }

    // MARK: - Requests

    private func send(
        _ method: NetworkMethod, _ path: String, token: String? = nil, body: Data? = nil
    ) async throws -> NetworkResponse {
        try await backend.execute(NetworkRequest(
            url: "https://demo.invalid\(path)",
            method: method,
            headers: token.map { ["Authorization": "Bearer \($0)"] } ?? [:],
            body: body
        ))
    }

    private func get(_ path: String, token: String?) async throws -> NetworkResponse {
        try await send(.get, path, token: token)
    }

    private func login(
        email: String = DemoBackend.email, password: String = DemoBackend.password
    ) async throws -> NetworkResponse {
        try await send(.post, "/auth/login", body: JSONEncoder().encode(["email": email, "password": password]))
    }

    private func refresh(_ token: String) async throws -> NetworkResponse {
        try await send(.post, "/auth/refresh", body: Data("grant_type=refresh_token&refresh_token=\(token)".utf8))
    }

    private func tokens() async throws -> (access: String, refresh: String) {
        let body = try json(await login())
        return (try #require(body["access_token"] as? String), try #require(body["refresh_token"] as? String))
    }

    private func json(_ response: NetworkResponse) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: response.data) as? [String: Any])
    }

    private func date(minutesAgo: Double) -> String {
        Self.start.date.addingTimeInterval(-minutesAgo * 60).formatted(.iso8601)
    }
}

nonisolated private final class Clock: @unchecked Sendable {
    private let lock = NSLock()
    private var time: SyzygyTimestamp

    init(_ time: SyzygyTimestamp) { self.time = time }

    var now: SyzygyTimestamp { lock.withLock { time } }

    func advance(milliseconds: Int64) {
        lock.withLock {
            time = SyzygyTimestamp(millisecondsSinceEpoch: time.millisecondsSinceEpoch + milliseconds)
        }
    }
}
