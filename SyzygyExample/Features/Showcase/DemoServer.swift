import Foundation

/// A fake server inside the app for the Features screen. Nothing leaves the device:
/// every request of its `session` is answered by `DemoURLProtocol`.
nonisolated final class DemoServer: @unchecked Sendable {
    struct Reply: Sendable {
        let status: Int
        let json: String
        var delay: TimeInterval = 0.05
    }

    /// Unique per server, under a reserved domain.
    let host = "\(UUID().uuidString.lowercased()).features.invalid"

    private let lock = NSLock()
    private var reportAttempts = 0
    private var refreshes = 0
    private var accessToken = ""

    init() {
        DemoURLProtocol.register(self)
    }

    var refreshCount: Int { lock.withLock { refreshes } }

    func url(_ path: String) -> String { "https://\(host)\(path)" }

    func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [DemoURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    func reply(path: String, authorization: String?) -> Reply {
        lock.withLock {
            switch path {
            case "/greeting":
                return Reply(status: 200, json: #"{"message":"Hello from the demo server"}"#)
            case "/report":
                // Fails every other time, so that Retry succeeds.
                reportAttempts += 1
                return reportAttempts.isMultiple(of: 2)
                    ? Reply(status: 200, json: #"{"message":"Report ready"}"#)
                    : Reply(status: 503, json: #"{"error":"busy"}"#)
            case "/auth/refresh":
                refreshes += 1
                accessToken = "access-\(refreshes)"
                // Slow enough that the other requests arrive while it is running.
                return Reply(
                    status: 200,
                    json: #"{"access_token":"\#(accessToken)","refresh_token":"refresh","expires_in":3600}"#,
                    delay: 0.4
                )
            case "/profile":
                return !accessToken.isEmpty && authorization == "Bearer \(accessToken)"
                    ? Reply(status: 200, json: #"{"name":"Demo User"}"#)
                    : Reply(status: 401, json: #"{"error":"expired"}"#)
            default:
                return Reply(status: 404, json: "{}")
            }
        }
    }
}

/// Hands the requests of a demo session to its `DemoServer`.
nonisolated final class DemoURLProtocol: URLProtocol, @unchecked Sendable {
    private final class WeakServer {
        weak var server: DemoServer?
        init(_ server: DemoServer) { self.server = server }
    }

    private static let registryLock = NSLock()
    nonisolated(unsafe) private static var registry: [String: WeakServer] = [:]

    private let lock = NSLock()
    private var stopped = false

    static func register(_ server: DemoServer) {
        registryLock.withLock { registry[server.host] = WeakServer(server) }
    }

    override static func canInit(with request: URLRequest) -> Bool { true }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let host = url.host,
              let server = Self.registryLock.withLock({ Self.registry[host]?.server }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.cannotFindHost))
            return
        }
        let reply = server.reply(path: url.path, authorization: request.value(forHTTPHeaderField: "Authorization"))
        DispatchQueue.global().asyncAfter(deadline: .now() + reply.delay) { [self] in
            finish(url: url, reply: reply)
        }
    }

    override func stopLoading() {
        lock.withLock { stopped = true }
    }

    private func finish(url: URL, reply: DemoServer.Reply) {
        guard !lock.withLock({ stopped }),
              let response = HTTPURLResponse(
                  url: url,
                  statusCode: reply.status,
                  httpVersion: "HTTP/1.1",
                  headerFields: ["Content-Type": "application/json"]
              ) else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(reply.json.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
