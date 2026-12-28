import Combine
import SwiftUI
import SyzygyFoundation

/// Network, storage, auth and WebSocket, each against a fake.
struct ContractEntries: View {
    var body: some View {
        NetworkEntry()
        StorageEntry()
        AuthEntry()
        WebSocketEntry()
    }
}

private struct NetworkEntry: View {
    @State private var result = "Nothing sent yet"

    var body: some View {
        ShowcaseEntry(
            title: "NetworkClientProtocol",
            detail: "Request, method and response of an HTTP client. Uses a fake; no server."
        ) {
            Button("GET /greeting") { send("/greeting") }
            Button("GET /missing") { send("/missing") }
            Text(result)
        }
    }

    private func send(_ path: String) {
        Task {
            do {
                let request = NetworkRequest(url: "https://fake.invalid\(path)", method: .get)
                let response = try await FakeNetworkClient().execute(request)
                result = "\(response.statusCode), success: \(response.isSuccess). "
                    + (String(bytes: response.data, encoding: .utf8) ?? "")
            } catch {
                result = error.localizedDescription
            }
        }
    }
}

private struct StorageEntry: View {
    @State private var storage = FakeStorage()
    @State private var result = "Nothing read yet"

    private let key = StorageKey<Int>(identifier: "showcase_count", defaultValue: 0)

    var body: some View {
        ShowcaseEntry(
            title: "StorageProvider / StorageKey",
            detail: "Typed async storage. Uses a fake held in memory."
        ) {
            Button("Add one and save") { run { try await addOne() } }
            Button("Remove") { run { try await storage.remove(key) } }
            Text(result)
        }
    }

    private func addOne() async throws {
        let count = try await storage.get(key) ?? 0
        try await storage.set(count + 1, for: key)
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

private struct AuthEntry: View {
    @State private var auth = FakeAuthProvider()
    @State private var state = AuthState.unauthenticated

    var body: some View {
        ShowcaseEntry(
            title: "AuthProvider / AuthState / AuthToken",
            detail: "Sign-in state and tokens. Uses a fake; no server or biometrics."
        ) {
            Button("Authenticate") { auth.authenticate(token: AuthToken(accessToken: "first-token")) }
            Button("Refresh") { Task { _ = await auth.refreshToken() } }
            Button("Sign out") { auth.signOut() }
            Text(state.token.map { "Signed in with \($0.accessToken)" } ?? "Signed out")
                .onReceive(auth.statePublisher.receive(on: DispatchQueue.main)) { state = $0 }
        }
    }
}

private struct WebSocketEntry: View {
    @State private var socket = FakeWebSocket()
    @State private var connection = WebSocketConnectionState.disconnected
    @State private var lastMessage = "No message yet"

    var body: some View {
        ShowcaseEntry(
            title: "WebSocketProvider",
            detail: "Connection states and messages. Uses a fake that echoes; no server."
        ) {
            Button("Connect") { Task { await connect() } }
            Button("Send hello") { Task { await send() } }
            Button("Disconnect") { Task { await socket.disconnect() } }
            Text("State: \(String(describing: connection))")
                .task { for await state in await socket.connectionStates() { connection = state } }
            Text(lastMessage)
                .task { await listen() }
        }
    }

    private func connect() async {
        guard let url = URL(string: "wss://fake.invalid") else { return }
        await socket.connect(to: url)
    }

    private func send() async {
        do {
            try await socket.send(text: "hello")
        } catch {
            lastMessage = error.localizedDescription
        }
    }

    private func listen() async {
        for await message in await socket.messages() {
            if case .text(let text) = message { lastMessage = "Echo: \(text)" }
        }
    }
}
