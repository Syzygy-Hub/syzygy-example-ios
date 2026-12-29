import SwiftUI
import SyzygyFoundation
import SyzygyServices
import syzygy_ui_ios

@Observable
final class WebSocketShowcase {
    private(set) var text = "Disconnected"
    private(set) var isConnected = false

    private let server = LoopbackEchoServer()
    private let socket = URLSessionWebSocketProvider(maxReconnectAttempts: 0)
    private var reader: Task<Void, Never>?

    func connect() async {
        do {
            let url = try await server.start()
            if reader == nil {
                let messages = await socket.messages()
                reader = Task { [weak self] in
                    for await case .text(let reply) in messages {
                        self?.text = "Echo: \(reply)"
                    }
                }
            }
            try await socket.connect(to: url)
            isConnected = true
            text = "Connected"
        } catch {
            text = "Could not connect"
        }
    }

    func send(_ message: String) async {
        do {
            try await socket.send(text: message)
        } catch {
            text = "Not connected"
        }
    }

    func disconnect() async {
        await socket.disconnect()
        server.stop()
        isConnected = false
        text = "Disconnected"
    }
}

struct ServicesWebSocketEntry: ShowcaseItem {
    static let title = "WebSocket"
    static let detail = "URLSessionWebSocketProvider, connected to an echo server inside the app."

    @State private var demo = WebSocketShowcase()

    var content: some View {
        SecondaryButton(demo.isConnected ? "Disconnect" : "Connect") {
            Task {
                if demo.isConnected { await demo.disconnect() } else { await demo.connect() }
            }
        }
        SecondaryButton("Send hello") { Task { await demo.send("hello") } }
        ResultText(demo.text)
    }
}
