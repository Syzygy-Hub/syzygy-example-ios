import Foundation
import SyzygyAI

// Made-up server replies for the showcase. Nothing leaves the device.

nonisolated extension CustomLLMSpec {
    /// A made-up protocol: one `word:` line per piece of text, then `end`.
    static let demo = CustomLLMSpec(
        buildRequest: { request, _ in
            CustomHTTPRequest(
                url: "https://demo.invalid/words",
                body: Data((request.messages.last?.text ?? "").utf8)
            )
        },
        parseResponse: { body in
            LLMResponse(content: String(bytes: body, encoding: .utf8) ?? "", finishReason: .stop)
        },
        parseStreamLine: { line in
            if line == "end" { return [.done(LLMResponse(content: "", finishReason: .stop))] }
            return line.hasPrefix("word:") ? [.textDelta(String(line.dropFirst(5)))] : []
        }
    )
}

/// Answers each connector in its own wire format, by the path it asked for.
nonisolated final class DemoConnectorTransport: AITransport, @unchecked Sendable {
    private let lock = NSLock()
    private var path = ""

    /// Where the last request went.
    var lastPath: String { lock.withLock { path } }

    func send(_ request: AITransportRequest) async throws -> AITransportResponse {
        lock.withLock { path = request.url.path() }
        let text: String
        switch request.url.path() {
        case "/v1/chat/completions":
            text = #"data: {"choices":[{"delta":{"content":"Hello from a made-up "}}]}"# + "\n\n"
                + #"data: {"choices":[{"delta":{"content":"OpenAI-style server."},"finish_reason":"stop"}]}"#
                + "\n\ndata: [DONE]\n\n"
        case "/v1/messages":
            text = [
                #"{"type":"message_start","message":{"id":"demo","usage":{"input_tokens":1}}}"#,
                #"{"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}"#,
                #"{"type":"content_block_delta","index":0,"delta":{"type":"text_delta","#
                    + #""text":"Hello from a made-up Claude server."}}"#,
                #"{"type":"content_block_stop","index":0}"#,
                #"{"type":"message_delta","delta":{"stop_reason":"end_turn"},"usage":{"output_tokens":6}}"#,
                #"{"type":"message_stop"}"#
            ].map { "data: \($0)\n\n" }.joined()
        case "/words":
            text = "word:Hello from a \nword:made-up custom server.\nend\n"
        default:
            return AITransportResponse(status: 404, body: AsyncThrowingStream { $0.finish() })
        }
        let (body, continuation) = AsyncThrowingStream.makeStream(of: Data.self, throwing: (any Error).self)
        continuation.yield(Data(text.utf8))
        continuation.finish()
        return AITransportResponse(status: 200, body: body)
    }
}
