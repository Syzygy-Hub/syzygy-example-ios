import SwiftUI
import SyzygyAI
import syzygy_ui_ios

/// Runs one connector against a made-up reply inside the app and lists what it was told.
@Observable
final class ConnectorShowcase {
    private(set) var text = "Nothing sent yet"

    private let transport = DemoConnectorTransport()

    func stream(from provider: (any AITransport) -> any LLMProvider, _ request: LLMRequest) async {
        var reply = ""
        var notes: [String] = []
        do {
            for try await event: LLMStreamEvent in provider(transport).stream(request) {
                switch event {
                case .textDelta(let piece): reply += piece
                case .usage(let usage): notes.append(describe(usage))
                case .done(let response):
                    let reason: FinishReason = response.finishReason ?? .unknown
                    notes.append("Finished: \(reason.rawValue)")
                default: break
                }
            }
            text = (["Sent to \(transport.lastPath)", reply] + notes).joined(separator: "\n")
        } catch {
            text = (error as? AIError)?.message ?? "The request failed."
        }
    }

    private func describe(_ usage: TokenUsage) -> String {
        "Tokens: \(usage.promptTokens) in, \(usage.completionTokens) out"
    }
}

struct AIOpenAIEntry: ShowcaseItem {
    static let title = "OpenAI-style connector"
    static let detail = "OpenAICompatibleProvider, OpenAICompatibleConfig, AITransport, LLMStreamEvent, TokenUsage and "
        + "FinishReason. A made-up reply from inside the app; no server and no key."

    @State private var demo = ConnectorShowcase()

    var content: some View {
        PrimaryButton("Send") { Task { await demo.stream(from: Self.provider, .hello()) } }
        SecondaryButton("Ask for JSON, without tools") {
            Task {
                await demo.stream(from: Self.provider, .hello(format: ResponseFormat.jsonObject, choice: .disabled))
            }
        }
        ResultText(demo.text)
    }

    static func provider(_ transport: any AITransport) -> any LLMProvider {
        OpenAICompatibleProvider(
            config: OpenAICompatibleConfig(baseURL: "https://demo.invalid/v1"), transport: transport
        )
    }
}

struct AIClaudeEntry: ShowcaseItem {
    static let title = "Claude connector"
    static let detail = "ClaudeProvider and ClaudeConfig, with ContentPart and ImageSource for a picture. "
        + "A made-up reply from inside the app; no server and no key."

    @State private var demo = ConnectorShowcase()

    var content: some View {
        PrimaryButton("Send") { Task { await demo.stream(from: Self.provider, .hello()) } }
        SecondaryButton("Send with a picture") {
            let picture = ContentPart.image(ImageSource.base64(
                data: ImagesShowcase.picture().base64EncodedString(), mimeType: "image/png"
            ))
            Task { await demo.stream(from: Self.provider, .hello(extra: [picture])) }
        }
        ResultText(demo.text)
    }

    static func provider(_ transport: any AITransport) -> any LLMProvider {
        ClaudeProvider(config: ClaudeConfig(baseURL: "https://demo.invalid"), transport: transport)
    }
}

struct AICustomEntry: ShowcaseItem {
    static let title = "Custom connector"
    static let detail = "CustomLLMProvider, CustomLLMSpec and CustomHTTPRequest: you describe the request and how to "
        + "read the reply. A made-up protocol, answered inside the app."

    @State private var demo = ConnectorShowcase()

    var content: some View {
        PrimaryButton("Send") { Task { await demo.stream(from: Self.provider, .hello()) } }
        ResultText(demo.text)
    }

    static func provider(_ transport: any AITransport) -> any LLMProvider {
        CustomLLMProvider(spec: .demo, transport: transport)
    }
}

private extension LLMRequest {
    static func hello(
        extra: [ContentPart] = [], format: ResponseFormat? = nil, choice: ToolChoice? = nil
    ) -> LLMRequest {
        LLMRequest(
            messages: [LLMMessage(role: .user, parts: [.text("Hello")] + extra)],
            model: "demo", toolChoice: choice, responseFormat: format
        )
    }
}
