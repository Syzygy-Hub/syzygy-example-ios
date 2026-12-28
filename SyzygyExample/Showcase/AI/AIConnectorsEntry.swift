import SwiftUI
import SyzygyAI

nonisolated enum ConnectorChoice: String, CaseIterable, Sendable {
    case openAI = "OpenAI-style"
    case claude = "Claude"
    case custom = "Custom"

    func provider(_ transport: any AITransport) -> any LLMProvider {
        switch self {
        case .openAI:
            OpenAICompatibleProvider(
                config: OpenAICompatibleConfig(baseURL: "https://demo.invalid/v1"),
                transport: transport
            )
        case .claude:
            ClaudeProvider(config: ClaudeConfig(baseURL: "https://demo.invalid"), transport: transport)
        case .custom:
            CustomLLMProvider(spec: .demo, transport: transport)
        }
    }
}

@Observable
final class ConnectorShowcase {
    var choice = ConnectorChoice.claude
    private(set) var reply = ""
    private(set) var address = ""

    func run() async {
        reply = ""
        let transport = DemoConnectorTransport()
        let provider = choice.provider(transport)
        let request = LLMRequest(messages: [LLMMessage(role: .user, content: "Hello")], model: "demo")
        address = ""
        do {
            for try await event in provider.stream(request) {
                if case .textDelta(let piece) = event { reply += piece }
            }
            address = transport.path(for: choice)
        } catch {
            reply = (error as? AIError)?.message ?? "The request failed."
        }
    }
}

struct AIConnectorsEntry: View {
    @State private var demo = ConnectorShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Connectors: OpenAICompatibleProvider, ClaudeProvider, CustomLLMProvider",
            detail: "Each one reads a made-up server reply from inside the app. No server and no key."
        ) {
            Picker("Connector", selection: $demo.choice) {
                ForEach(ConnectorChoice.allCases, id: \.self) { choice in
                    Text(choice.rawValue).tag(choice)
                }
            }
            .pickerStyle(.segmented)
            Button("Run") { Task { await demo.run() } }
                .buttonStyle(.borderless)
            if !demo.reply.isEmpty { Text(demo.reply) }
            if !demo.address.isEmpty {
                Text("Path: \(demo.address)").font(.footnote)
            }
        }
    }
}
