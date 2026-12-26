import Foundation
import Observation
import SyzygyFoundation
import SyzygyServices

/// Requests through `URLSessionNetworkClient`, with a clean error and a retry.
@Observable
final class NetworkDemo {

    enum Outcome: Equatable {
        case idle
        case loading
        case success(String)
        case failure(String)
    }

    private(set) var outcome = Outcome.idle
    private var lastPath = "/greeting"
    private let server: DemoServer
    private let client: URLSessionNetworkClient

    init(server: DemoServer = DemoServer()) {
        self.server = server
        // No automatic retries, so that the error and the Retry button can be seen.
        client = URLSessionNetworkClient(session: server.makeSession(), maxRetries: 0)
    }

    func loadGreeting() async {
        await load("/greeting")
    }

    /// The demo server fails this request every other time.
    func loadReport() async {
        await load("/report")
    }

    func retry() async {
        await load(lastPath)
    }

    private func load(_ path: String) async {
        guard outcome != .loading else { return }
        lastPath = path
        outcome = .loading
        do {
            let response = try await client.execute(NetworkRequest(url: server.url(path), method: .get))
            let body = try JSONDecoder().decode([String: String].self, from: response.data)
            outcome = .success(body["message"] ?? "")
        } catch let error as NetworkServiceError {
            let status = error.statusCode.map { " (HTTP \($0))" } ?? ""
            outcome = .failure("The server could not handle the request\(status).")
        } catch {
            outcome = .failure("The request failed.")
        }
    }
}
