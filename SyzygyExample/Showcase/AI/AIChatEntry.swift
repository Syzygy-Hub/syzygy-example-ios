import SwiftUI
import SyzygyAI
import syzygy_ui_ios

/// The theme the chat's `set_theme` tool call asked for.
nonisolated enum ChatTheme: String, Sendable {
    case light, dark

    var colorScheme: ColorScheme { self == .dark ? .dark : .light }
    var theme: SyzygyTheme { self == .dark ? .dark : .light }
}

@Observable
final class ChatShowcase {
    struct Line: Identifiable, Equatable {
        let id: Int
        let speaker: String
        var text: String
    }

    var input = "dark mode"
    private(set) var lines: [Line] = []
    private(set) var theme: ChatTheme?
    private(set) var isStreaming = false

    private let provider: any LLMProvider
    private var history: [LLMMessage] = []
    private var task: Task<Void, Never>?

    init(provider: any LLMProvider = FakeLLMProvider(delayMs: 120)) {
        self.provider = provider
    }

    func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !isStreaming, !text.isEmpty else { return }
        input = ""
        isStreaming = true
        add("You", text)
        history.append(LLMMessage(role: .user, content: text))
        task = Task { [weak self] in await self?.reply() }
    }

    func stop() {
        guard isStreaming else { return }
        task?.cancel()
        isStreaming = false
        add("Chat", "Stopped.")
    }

    /// Waits until the current reply is over.
    func wait() async {
        await task?.value
    }

    private func add(_ speaker: String, _ text: String) {
        lines.append(Line(id: lines.count, speaker: speaker, text: text))
    }

    /// Streams the reply. A tool call is run and its result sent back for one more reply.
    private func reply() async {
        do {
            for _ in 0..<2 {
                guard let response = try await streamOnce() else { return }
                history.append(LLMMessage(role: .assistant, parts: response.parts, toolCalls: response.toolCalls))
                if response.toolCalls.isEmpty { break }
                for call in response.toolCalls {
                    history.append(LLMMessage(toolResult: run(call)))
                }
            }
        } catch {
            if Task.isCancelled { return }
            add("Chat", (error as? AIError)?.message ?? "The reply failed.")
        }
        isStreaming = false
    }

    /// `nil` when the user stopped it.
    private func streamOnce() async throws -> LLMResponse? {
        if Task.isCancelled { return nil }
        add("Demo", "")
        let index = lines.count - 1
        for try await event in provider.stream(LLMRequest(messages: history, model: "demo")) {
            if Task.isCancelled { return nil }
            if case .textDelta(let piece) = event { lines[index].text += piece }
            if case .done(let response) = event { return response }
        }
        return nil
    }

    private func run(_ call: ToolCall) -> ToolCallResult {
        guard call.name == "set_theme",
              let chosen = call.arguments["theme"]?.stringValue.flatMap(ChatTheme.init(rawValue:)) else {
            return ToolCallResult(toolCallId: call.id, content: "Unknown tool", isError: true)
        }
        theme = chosen
        return ToolCallResult(toolCallId: call.id, content: "The theme is now \(chosen.rawValue).")
    }
}

struct AIChatEntry: View {
    @Environment(\.colorScheme) private var appScheme
    @State private var demo = ChatShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Chat: FakeLLMProvider",
            detail: "Streams a demo reply with no key or network. \"dark mode\" or \"light mode\" "
                + "changes the theme of the chat panel through a tool call."
        ) {
            TextField("Message", text: $demo.input)
                .onSubmit(demo.send)
            HStack {
                Button("Send", action: demo.send).disabled(demo.isStreaming)
                Spacer()
                Button("Stop", action: demo.stop).disabled(!demo.isStreaming)
            }
            .buttonStyle(.borderless)
            ChatPanel(demo: demo)
                .environment(\.colorScheme, demo.theme?.colorScheme ?? appScheme)
                .transformEnvironment(\.syzygyTheme) { theme in
                    if let chosen = demo.theme { theme = chosen.theme }
                }
        }
    }
}

private struct ChatPanel: View {
    @Environment(\.syzygyTheme) private var theme
    let demo: ChatShowcase

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            ForEach(demo.lines) { line in
                Text("\(line.speaker): \(line.text)")
            }
            Text("Panel theme: \(demo.theme?.rawValue ?? "as the app")")
        }
        .font(theme.typography.body)
        .foregroundStyle(theme.colors.textPrimary)
        .padding(theme.spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.colors.background)
        .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
    }
}
