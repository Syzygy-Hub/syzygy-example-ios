import SwiftUI
import SyzygyFoundation
import SyzygyServices
import syzygy_ui_ios

@Observable
final class RedactionShowcase {
    static let secrets = ["demo-token-123", "demo-key-456", "demo-bearer-789"]
    static let spacedSecret = "correct horse"

    private(set) var text = "Nothing logged yet"

    private let server = DemoServer()

    func sendSecrets() async {
        await send(headers: ["Authorization": "Bearer \(Self.secrets[2])"])
    }

    /// The space does not cut the secret short: the whole address is hidden from the password on.
    func sendAddressWithSpace() async {
        await send(headers: ["Referer": "https://demo.invalid/p?password=\(Self.spacedSecret)"])
    }

    private func send(headers: [String: String]) async {
        let logger = ShowcaseRequestLogger()
        let client = URLSessionNetworkClient(session: server.makeSession(), maxRetries: 0, logger: logger)
        let request = NetworkRequest(
            url: server.url("/greeting?token=\(Self.secrets[0])&key=\(Self.secrets[1])&page=2"),
            method: .get,
            headers: headers
        )
        _ = try? await client.execute(request)
        // The host is a random demo name, shortened to keep the lines readable.
        text = logger.store.lines.joined(separator: "\n").replacingOccurrences(of: server.host, with: "demo")
    }
}

struct ServicesRedactionEntry: ShowcaseItem {
    static let title = "Redaction"
    static let detail = "What URLSessionNetworkClient writes to a LoggerProtocol: secrets in headers and "
        + "addresses are hidden."

    @State private var demo = RedactionShowcase()

    var content: some View {
        SecondaryButton("Send a request with secrets") { Task { await demo.sendSecrets() } }
        SecondaryButton("Send an address with a space in its password") { Task { await demo.sendAddressWithSpace() } }
        ResultText(demo.text)
    }
}
