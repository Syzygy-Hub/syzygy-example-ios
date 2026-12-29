import SwiftUI
import SyzygyFoundation
import SyzygyServices

@Observable
final class NetworkingShowcase {
    private(set) var text = "Nothing sent yet"

    private let server: DemoServer
    private let client: URLSessionNetworkClient

    init(server: DemoServer = DemoServer()) {
        self.server = server
        client = URLSessionNetworkClient(session: server.makeSession(), maxRetries: 0)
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

struct ServicesNetworkingEntry: View {
    @State private var demo = NetworkingShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Networking: URLSessionNetworkClient",
            detail: "Requests with retry and typed errors. Uses a demo server inside the app."
        ) {
            Button("Get a greeting") { Task { await demo.get("/greeting") } }
            Button("Get a missing page") { Task { await demo.get("/missing") } }
            Text(demo.text)
        }
    }
}
