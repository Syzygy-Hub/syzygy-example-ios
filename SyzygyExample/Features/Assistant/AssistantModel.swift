import Foundation
import Observation
import SyzygyAI

/// The chat. Messages are kept in memory only.
@Observable
final class AssistantModel {
    static let maxToolRounds = 5

    struct Message: Identifiable, Equatable {
        let id: Int
        let isFromUser: Bool
        var text: String
    }

    var input = ""
    private(set) var messages: [Message] = []
    private(set) var isReplying = false
    private(set) var error: AIError?

    private let configuration: AssistantConfiguration
    private let setAppearance: (Appearance) -> Void
    /// What the provider is sent. It also holds the tool calls and results, which are not shown.
    @ObservationIgnored private var history: [LLMMessage] = []
    /// The message that is arriving, as an index into `messages`.
    @ObservationIgnored private var arriving: Int?
    @ObservationIgnored private var task: Task<Void, Never>?

    init(configuration: AssistantConfiguration, setAppearance: @escaping (Appearance) -> Void) {
        self.configuration = configuration
        self.setAppearance = setAppearance
    }

    var canSend: Bool {
        !isReplying && !trimmedInput.isEmpty
    }

    private var trimmedInput: String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func send() {
        guard canSend else { return }
        let text = trimmedInput
        input = ""
        show(text, isFromUser: true)
        history.append(LLMMessage(role: .user, content: text))
        start()
    }

    /// Sends the last message again, without repeating it in the list.
    func retry() {
        guard !isReplying,
              let shown = messages.lastIndex(where: \.isFromUser),
              let sent = history.lastIndex(where: { $0.role == .user }) else { return }
        messages.removeSubrange((shown + 1)...)
        history.removeSubrange((sent + 1)...)
        start()
    }

    /// Stops the reply and keeps what arrived.
    func stop() {
        guard isReplying else { return }
        task?.cancel()
        isReplying = false
        if let arriving {
            history.append(LLMMessage(role: .assistant, content: messages[arriving].text))
        }
    }

    func clear() {
        task?.cancel()
        isReplying = false
        error = nil
        messages = []
        history = []
    }

    /// Waits until the current reply is over.
    func wait() async {
        await task?.value
    }

    // MARK: - The reply

    private func start() {
        error = nil
        arriving = nil
        isReplying = true
        task = Task { [weak self] in await self?.run() }
    }

    private func run() async {
        do {
            try await reply()
        } catch {
            // After a stop the list belongs to the next message.
            if Task.isCancelled { return }
            self.error = error as? AIError ?? AIError(.provider, "The assistant could not reply.")
        }
        if !Task.isCancelled { isReplying = false }
    }

    /// Streams the answer. Each round of tool calls is run and its results are sent back.
    private func reply() async throws {
        let provider = configuration.makeProvider()
        let choice = configuration.choice
        for round in 0...Self.maxToolRounds {
            let request = LLMRequest(
                messages: history,
                model: choice.provider == .demo ? "demo" : choice.values.model,
                tools: choice.provider == .custom ? [] : [SetThemeTool.definition]
            )
            guard let response = try await stream(request, from: provider) else { return }
            if response.toolCalls.isEmpty {
                if !response.content.isEmpty {
                    history.append(LLMMessage(role: .assistant, parts: response.parts))
                } else if round == 0 {
                    throw AIError(.invalidResponse, "The assistant sent an empty reply.")
                }
                return
            }
            guard round < Self.maxToolRounds else {
                throw AIError(.invalidResponse, "The assistant used too many tools for one message.")
            }
            let results = response.toolCalls.map { SetThemeTool.run($0, setAppearance: setAppearance) }
            history.append(LLMMessage(role: .assistant, parts: response.parts, toolCalls: response.toolCalls))
            history += results.map { LLMMessage(toolResult: $0) }
        }
    }

    /// Shows the text as it arrives. `nil` when the reply was stopped.
    private func stream(_ request: LLMRequest, from provider: any LLMProvider) async throws -> LLMResponse? {
        arriving = nil
        for try await event in provider.stream(request) {
            if Task.isCancelled { return nil }
            switch event {
            case .textDelta(let piece):
                if let arriving {
                    messages[arriving].text += piece
                } else {
                    show(piece, isFromUser: false)
                    arriving = messages.count - 1
                }
            case .done(let response):
                return response
            default:
                break
            }
        }
        return nil
    }

    private func show(_ text: String, isFromUser: Bool) {
        messages.append(Message(id: (messages.last?.id ?? 0) + 1, isFromUser: isFromUser, text: text))
    }
}

/// The one tool of the assistant: it changes the app's appearance.
nonisolated enum SetThemeTool {
    static let definition = ToolDefinition(
        name: "set_theme",
        description: "Changes the appearance of this app.",
        inputSchema: [
            "type": .string("object"),
            "properties": .object([
                "theme": .object([
                    "type": .string("string"),
                    "enum": .array(Appearance.allCases.map { .string($0.rawValue) })
                ])
            ]),
            "required": .array([.string("theme")]),
            "additionalProperties": .bool(false)
        ]
    )

    /// An unknown tool or a bad argument changes nothing and says so to the model.
    @MainActor
    static func run(_ call: ToolCall, setAppearance: (Appearance) -> Void) -> ToolCallResult {
        guard call.name == definition.name else {
            return ToolCallResult(toolCallId: call.id, content: "There is no such tool.", isError: true)
        }
        guard let appearance = call.arguments["theme"]?.stringValue.flatMap(Appearance.init(rawValue:)) else {
            return ToolCallResult(
                toolCallId: call.id, content: "theme must be dark, light or system.", isError: true
            )
        }
        setAppearance(appearance)
        return ToolCallResult(toolCallId: call.id, content: "The theme is now \(appearance.rawValue).")
    }
}
