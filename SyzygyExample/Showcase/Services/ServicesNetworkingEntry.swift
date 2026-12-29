import SwiftUI
import SyzygyFoundation
import SyzygyServices
import SyzygyServicesTesting
import syzygy_ui_ios

/// Adds a header to every request and notes every answer, also those that are retried.
private nonisolated struct ShowcaseInterceptor: RequestInterceptor {
    let answers = ShowcaseLineStore()

    func adapt(_ request: NetworkRequest) async throws -> NetworkRequest {
        var request = request
        request.headers["X-Showcase"] = "1"
        return request
    }

    func didReceive(_ response: NetworkResponse, for request: NetworkRequest) {
        answers.add("\(response.statusCode)")
    }
}

@Observable
final class NetworkingShowcase {
    private(set) var text = "Nothing sent yet"

    private let server: DemoServer
    private let client: URLSessionNetworkClient

    init(server: DemoServer = DemoServer()) {
        self.server = server
        client = URLSessionNetworkClient(session: server.makeSession(), maxRetries: 0)
    }

    /// The server is busy the first time, so the client waits and tries once more.
    func getWithRetry(waiting: Bool) async {
        let interceptor = ShowcaseInterceptor()
        let recorded = MockBackoffClock()
        let clock: any BackoffClock = waiting ? TaskBackoffClock() : recorded
        let client = URLSessionNetworkClient(
            session: server.makeSession(), interceptors: [interceptor], maxRetries: 1, clock: clock
        )
        _ = try? await client.execute(NetworkRequest(url: server.url("/report"), method: .get))
        text = "Answers: \(interceptor.answers.lines.joined(separator: ", then "))"
            + (waiting ? "" : ". Waits skipped: \(recorded.recordedDelays.count)")
    }

    func get(_ path: String) async {
        do {
            let response = try await client.execute(NetworkRequest(url: server.url(path), method: .get))
            text = "\(response.statusCode): \(String(bytes: response.data, encoding: .utf8) ?? "")"
        } catch let error as NetworkServiceError {
            text = "Failed: \(error.message) (\(error.code.rawValue))"
        } catch {
            text = "Failed: \(error.localizedDescription)"
        }
    }
}

struct ServicesNetworkingEntry: ShowcaseItem {
    static let title = "Networking"
    static let detail = "URLSessionNetworkClient, NetworkServiceError, RequestInterceptor, BackoffClock, "
        + "TaskBackoffClock and MockBackoffClock, with a server inside the app."

    @State private var demo = NetworkingShowcase()

    var content: some View {
        SecondaryButton("Get a greeting") { Task { await demo.get("/greeting") } }
        SecondaryButton("Get a missing page") { Task { await demo.get("/missing") } }
        SecondaryButton("Get a busy page: retried after a wait") { Task { await demo.getWithRetry(waiting: true) } }
        SecondaryButton("The same with a clock that skips the wait") {
            Task { await demo.getWithRetry(waiting: false) }
        }
        ResultText(demo.text)
    }
}
