import SwiftUI
import SyzygyFoundation
import SyzygyServices

@Observable
final class RedactionShowcase {
    static let secrets = ["demo-token-123", "demo-key-456", "demo-bearer-789"]

    private(set) var text = "Nothing logged yet"

    private let server = DemoServer()

    func send() async {
        let logger = ShowcaseRequestLogger()
        let client = URLSessionNetworkClient(session: server.makeSession(), maxRetries: 0, logger: logger)
        let request = NetworkRequest(
            url: server.url("/greeting?token=\(Self.secrets[0])&key=\(Self.secrets[1])&page=2"),
            method: .get,
            headers: ["Authorization": "Bearer \(Self.secrets[2])"]
        )
        _ = try? await client.execute(request)
        // The host is a random demo name, shortened to keep the lines readable.
        text = logger.store.lines.joined(separator: "\n").replacingOccurrences(of: server.host, with: "demo")
    }
}

struct ServicesRedactionEntry: View {
    @State private var demo = RedactionShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Redaction",
            detail: "Sends a token, a key and a bearer header to a demo server, and shows what was logged."
        ) {
            Button("Send request with secrets") { Task { await demo.send() } }
            Text(demo.text)
                .font(.footnote.monospaced())
        }
    }
}
