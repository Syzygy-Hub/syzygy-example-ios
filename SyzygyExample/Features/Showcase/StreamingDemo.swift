import Foundation
import Observation
import SyzygyAI

/// Streams a reply from `OpenAICompatibleProvider`, fed by a fake transport. No key, no network.
@Observable
final class StreamingDemo {

    enum Status: Equatable {
        case idle, streaming, finished, cancelled
        case failed(String)
    }

    private(set) var text = ""
    private(set) var status = Status.idle

    private let provider: any LLMProvider
    private var task: Task<Void, Never>?

    init(transport: any AITransport = DemoStreamTransport()) {
        provider = OpenAICompatibleProvider(
            config: OpenAICompatibleConfig(baseURL: "https://demo.invalid/v1"),
            transport: transport
        )
    }

    func start() {
        guard status != .streaming else { return }
        text = ""
        status = .streaming
        let request = LLMRequest(messages: [LLMMessage(role: .user, content: "Hello")], model: "demo")
        task = Task { [weak self, provider] in
            do {
                for try await event in provider.stream(request) {
                    // A cancelled loop ends without `done`; `cancel()` has set the status.
                    if Task.isCancelled { return }
                    if case .textDelta(let piece) = event { self?.text += piece }
                    if case .done = event { self?.status = .finished }
                }
            } catch {
                if Task.isCancelled { return }
                self?.status = .failed((error as? AIError)?.message ?? "The stream failed.")
            }
        }
    }

    func cancel() {
        guard status == .streaming else { return }
        task?.cancel()
        status = .cancelled
    }

    /// Waits until the current stream is over.
    func wait() async {
        await task?.value
    }
}

/// Answers every request with a server-sent event stream, one word at a time.
nonisolated struct DemoStreamTransport: AITransport {
    static let reply = "This reply arrives one word at a time from a fake server inside the app, "
        + "so you can watch it stream and cancel it."

    var delay: Duration = .milliseconds(150)

    func send(_ request: AITransportRequest) async throws -> AITransportResponse {
        let words = Self.reply.split(separator: " ")
        let pieces = words.enumerated().map { index, word in index == 0 ? String(word) : " \(word)" }
        let (body, continuation) = AsyncThrowingStream.makeStream(of: Data.self, throwing: (any Error).self)
        let task = Task { [delay] in
            do {
                for piece in pieces {
                    try await Task.sleep(for: delay)
                    continuation.yield(try Self.event(["delta": ["content": piece]]))
                }
                continuation.yield(try Self.event(["delta": [String: String](), "finish_reason": "stop"]))
                continuation.yield(Data("data: [DONE]\n\n".utf8))
                continuation.finish()
            } catch {
                continuation.finish(throwing: error)
            }
        }
        continuation.onTermination = { _ in task.cancel() }
        return AITransportResponse(status: 200, headers: ["Content-Type": "text/event-stream"], body: body)
    }

    private static func event(_ choice: [String: Any]) throws -> Data {
        let json = try JSONSerialization.data(withJSONObject: ["choices": [choice]])
        return Data("data: ".utf8) + json + Data("\n\n".utf8)
    }
}
