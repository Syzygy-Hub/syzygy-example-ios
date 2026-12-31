import Foundation
import SyzygyAI

/// A template for a service no built-in provider covers. Copy it and change the request and the
/// two readers to what your service expects. It sends no tools.
///
/// - Request: `POST` with `{"model","messages":[{"role","content"}],"stream"}`.
/// - Reply: `{"text"}`. Streamed: lines of `data: {"text"}`, then `data: [DONE]`.
nonisolated extension CustomLLMSpec {
    static func template(url: String, key: @escaping @Sendable () async throws -> String?) -> CustomLLMSpec {
        CustomLLMSpec(
            buildRequest: { request, stream in
                let messages = request.messages.map { CustomMessage(role: $0.role.rawValue, content: $0.text) }
                return CustomHTTPRequest(
                    url: url,
                    headers: ["Authorization": "Bearer \(try await readKey(key))"],
                    body: try JSONEncoder().encode(CustomBody(model: request.model, messages: messages, stream: stream))
                )
            },
            parseResponse: { body in
                LLMResponse(content: try JSONDecoder().decode(CustomReply.self, from: body).text, finishReason: .stop)
            },
            parseStreamLine: { line in
                guard line.hasPrefix("data:") else { return [] }
                let data = line.dropFirst("data:".count).trimmingCharacters(in: .whitespaces)
                if data == "[DONE]" { return [.done(LLMResponse(content: "", finishReason: .stop))] }
                return [.textDelta(try JSONDecoder().decode(CustomReply.self, from: Data(data.utf8)).text)]
            }
        )
    }

    private static func readKey(_ key: () async throws -> String?) async throws -> String {
        do {
            return try await key() ?? ""
        } catch {
            throw AIError(.authentication, "The API key could not be read", cause: error)
        }
    }
}

nonisolated private struct CustomMessage: Encodable {
    let role: String
    let content: String
}

nonisolated private struct CustomBody: Encodable {
    let model: String
    let messages: [CustomMessage]
    let stream: Bool
}

nonisolated private struct CustomReply: Decodable {
    let text: String
}
