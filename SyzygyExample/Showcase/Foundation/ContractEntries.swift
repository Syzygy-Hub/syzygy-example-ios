import Combine
import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

struct LoggingContractEntry: ShowcaseItem {
    static let title = "Logging contract"
    static let detail = "LoggerProtocol, TimestampingLogger, LogEntry and LogLevel: levelled entries, here kept in "
        + "memory and stamped by the logger's own clock."

    @State private var logger = FakeLogger()
    @State private var lines: [String] = []

    var content: some View {
        SecondaryButton("Log info") { log { $0.info("Screen opened") } }
        SecondaryButton("Log warning") { log { $0.warning("Low disk space") } }
        ResultText(lines.isEmpty ? "Nothing logged yet" : lines.suffix(3).joined(separator: "\n"))
    }

    private func log(_ write: (any TimestampingLogger) -> Void) {
        logger.clock.advance(seconds: 1)
        write(logger)
        lines = logger.lines
    }
}

struct AnalyticsContractEntry: ShowcaseItem {
    static let title = "Analytics contract"
    static let detail = "AnalyticsProvider, AnalyticsEvent and AnalyticsValue: events with typed properties. "
        + "Uses a fake; nothing is sent."

    @State private var analytics = FakeAnalytics()
    @State private var lines: [String] = []

    var content: some View {
        SecondaryButton("Track an event") {
            call { $0.track(AnalyticsEvent(name: "checkout", properties: ["total": 9.99, "items": 2])) }
        }
        SecondaryButton("Identify a user") {
            let plan: AnalyticsValue = "free"
            call { $0.identify(userId: "demo", traits: ["plan": plan]) }
        }
        SecondaryButton("Reset") { call { $0.reset() } }
        ResultText(lines.isEmpty ? "Nothing tracked yet" : lines.suffix(3).joined(separator: "\n"))
    }

    private func call(_ change: (any AnalyticsProvider) -> Void) {
        change(analytics)
        lines = analytics.lines
    }
}

struct StorageContractEntry: ShowcaseItem {
    static let title = "Storage contract"
    static let detail = "StorageProvider and StorageKey: typed async storage. Uses a fake held in memory."

    @State private var storage: any StorageProvider = FakeStorage()
    @State private var result = "Nothing read yet"

    private let key = StorageKey<Int>(identifier: "showcase_count", defaultValue: 0)

    var content: some View {
        SecondaryButton("Add one and save") {
            run { try await storage.set((try await storage.get(key) ?? 0) + 1, for: key) }
        }
        SecondaryButton("Remove") { run { try await storage.remove(key) } }
        ResultText(result)
    }

    private func run(_ change: @escaping () async throws -> Void) {
        Task {
            do {
                try await change()
                result = "Stored value: \(try await storage.get(key) ?? 0)"
            } catch {
                result = error.localizedDescription
            }
        }
    }
}

struct NetworkContractEntry: ShowcaseItem {
    static let title = "Network contract"
    static let detail = "NetworkClientProtocol, NetworkRequest, NetworkMethod and NetworkResponse. "
        + "Uses a fake; no server."

    @State private var result = "Nothing sent yet"

    var content: some View {
        SecondaryButton("GET /greeting") { send(.get, "/greeting") }
        SecondaryButton("POST /greeting") { send(.post, "/greeting") }
        SecondaryButton("GET /missing") { send(.get, "/missing") }
        ResultText(result)
    }

    private func send(_ method: NetworkMethod, _ path: String) {
        let client: any NetworkClientProtocol = FakeNetworkClient()
        Task {
            do {
                let request = NetworkRequest(url: "https://fake.invalid\(path)", method: method)
                let response: NetworkResponse = try await client.execute(request)
                result = "\(response.statusCode), success: \(response.isSuccess ? "yes" : "no"). "
                    + (String(bytes: response.data, encoding: .utf8) ?? "")
            } catch {
                result = error.localizedDescription
            }
        }
    }
}

struct WebSocketContractEntry: ShowcaseItem {
    static let title = "WebSocket contract"
    static let detail = "WebSocketProvider, WebSocketMessage and WebSocketConnectionState. "
        + "Uses a fake that echoes; no server."

    @State private var socket: any WebSocketProvider = FakeWebSocket()
    @State private var connection = WebSocketConnectionState.disconnected
    @State private var lastMessage = "No message yet"

    var content: some View {
        SecondaryButton("Connect") { Task { await connect() } }
        SecondaryButton("Send hello") { Task { await send() } }
        SecondaryButton("Disconnect") { Task { await socket.disconnect() } }
        ResultText("State: \(String(describing: connection))")
            .task { for await state in await socket.connectionStates() { connection = state } }
        ResultText(lastMessage)
            .task { await listen() }
    }

    private func connect() async {
        guard let url = URL(string: "wss://fake.invalid") else { return }
        try? await socket.connect(to: url)
    }

    private func send() async {
        do {
            try await socket.send(text: "hello")
        } catch {
            lastMessage = error.localizedDescription
        }
    }

    private func listen() async {
        for await message: WebSocketMessage in await socket.messages() {
            if case .text(let text) = message { lastMessage = "Echo: \(text)" }
        }
    }
}

struct AuthContractEntry: ShowcaseItem {
    static let title = "Auth contract"
    static let detail = "AuthProvider, AuthState and AuthToken: sign-in state and tokens. Uses a fake; no server."

    @State private var auth: any AuthProvider = FakeAuthProvider()
    @State private var state = AuthState.unauthenticated

    var content: some View {
        SecondaryButton("Sign in") { auth.authenticate(token: AuthToken(accessToken: "first-token")) }
        SecondaryButton("Refresh") { Task { _ = await auth.refreshToken() } }
        SecondaryButton("Sign out") { auth.signOut() }
        ResultText(state.token.map { "Signed in with \($0.accessToken)" } ?? "Signed out")
            .onReceive(auth.statePublisher.receive(on: DispatchQueue.main)) { state = $0 }
    }
}

struct ConnectivityContractEntry: ShowcaseItem {
    static let title = "Connectivity contract"
    static let detail = "ConnectivityProvider and ConnectivityState: whether the device is online. "
        + "Uses a fake; the radio is not read."

    @State private var provider = FakeConnectivity()
    @State private var state = ConnectivityState.connected

    var content: some View {
        ConnectivityPicker(selection: Binding(get: { state }, set: { provider.set($0) }))
        ResultText("State: \(String(describing: state)), online: \(state.isConnected ? "yes" : "no")")
            .onReceive((provider as any ConnectivityProvider).statePublisher) { state = $0 }
    }
}

/// Chooses what a fake detector reports.
struct ConnectivityPicker: View {
    @Binding var selection: ConnectivityState

    var body: some View {
        ChoicePicker(
            "State",
            options: ["connected", "disconnected", "unknown"],
            selection: Binding(
                get: { String(describing: selection) },
                set: { selection = $0 == "connected" ? .connected : $0 == "disconnected" ? .disconnected : .unknown }
            )
        ) { $0.capitalized }
    }
}
