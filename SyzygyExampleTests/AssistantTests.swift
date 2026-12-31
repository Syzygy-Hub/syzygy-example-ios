import Foundation
import SyzygyAI
import SyzygyFoundation
import Testing
@testable import SyzygyExample

@MainActor
struct AssistantTests {

    @Test func theDemoAssistantAnswersAndChangesTheTheme() async throws {
        let runtime = try await TestApp().launch()
        try await runtime.signIn()
        let model = try #require(runtime.session?.user).assistant
        #expect(runtime.running?.assistant.choice.label == "Using: Demo assistant")

        await ask(model, "Dark mode, please")

        #expect(model.messages.map(\.text) == ["Dark mode, please", "Switching to dark mode.", "Done."])
        #expect(runtime.appearance == .dark)
        #expect(!model.isReplying && model.error == nil)

        await ask(model, "hello")
        #expect(model.messages.last?.text == "This is a demo reply. No AI service is connected.")
    }

    @Test func theToolAcceptsOnlyTheThreeThemes() {
        for theme in ["dark", "light", "system"] {
            var chosen: Appearance?
            let result = SetThemeTool.run(call(theme: .string(theme))) { chosen = $0 }
            #expect(chosen?.rawValue == theme)
            #expect(!result.isError && result.toolCallId == "c1")
        }
        let bad = [
            call(theme: .string("blue")), call(theme: .number(1)), ToolCall(id: "c1", name: "set_theme"),
            ToolCall(id: "c1", name: "set_theme", rawArguments: "{oops"),
            ToolCall(id: "c1", name: "delete_all", arguments: ["theme": .string("dark")])
        ]
        for call in bad {
            #expect(SetThemeTool.run(call) { _ in Issue.record("The theme changed") }.isError)
        }
    }

    @Test func aBadToolCallGoesBackAsAnError() async {
        let provider = ScriptedProvider([
            .init(content: "", toolCalls: [call(theme: .string("blue"))]), .init(content: "Sorry.")
        ])
        let model = await makeModel(provider) { _ in Issue.record("The theme changed") }

        await ask(model, "make it blue")

        let result = provider.requests.last?.messages.last?.toolCallResult
        #expect(result?.isError == true)
        #expect(provider.requests.first?.tools.map(\.name) == ["set_theme"])
        #expect(model.messages.map(\.text) == ["make it blue", "Sorry."])
    }

    @Test func toolRoundsStopAtFive() async {
        let provider = ScriptedProvider([.init(content: "", toolCalls: [call(theme: .string("dark"))])])
        var changes = 0
        let model = await makeModel(provider) { _ in changes += 1 }

        await ask(model, "again and again")

        #expect(changes == 5)
        #expect(provider.requests.count == 6)
        #expect(model.error?.isRetryable == false)
        #expect(!model.isReplying)
    }

    @Test func stopKeepsWhatArrived() async throws {
        let provider = ScriptedProvider([.init(content: "One two three")], hangsAfterFirstPiece: true)
        let model = await makeModel(provider)
        model.input = "count"
        model.send()
        #expect(await eventually { model.messages.count == 2 })

        model.stop()
        await model.wait()
        #expect(!model.isReplying && model.error == nil)
        #expect(model.messages.map(\.text) == ["count", "One "])

        model.input = "go on"
        model.send()
        #expect(await eventually { provider.requests.count == 2 })
        #expect(provider.requests.last?.messages.map(\.text) == ["count", "One ", "go on"])
        model.stop()
    }

    @Test func retrySendsTheSameMessageOnce() async {
        let provider = ScriptedProvider([.init(content: "Hello.")])
        provider.fail(with: AIError(.rateLimited, "Too many requests"))
        let model = await makeModel(provider)

        await ask(model, "hi")
        #expect(model.error?.code == .rateLimited)
        #expect(model.error?.isRetryable == true)

        provider.fail(with: nil)
        model.retry()
        await model.wait()

        #expect(model.error == nil)
        #expect(model.messages.map(\.text) == ["hi", "Hello."])
        #expect(provider.requests.map { $0.messages.map(\.text) } == [["hi"], ["hi"]])
    }

    @Test func emptyInputIsNotSentAndClearEmptiesTheChat() async {
        let provider = ScriptedProvider([.init(content: "Hello.")])
        let model = await makeModel(provider)
        await ask(model, "   ")
        #expect(model.messages.isEmpty && provider.requests.isEmpty)

        await ask(model, "hi")
        model.clear()
        #expect(model.messages.isEmpty)
        await ask(model, "new")
        #expect(provider.requests.last?.messages.map(\.text) == ["new"])
    }

    @Test func messagesAreClearedAtSignOutAndWhenDemoModeChanges() async throws {
        let runtime = try await TestApp().launch()
        for leave in [{ await runtime.session?.signOut() }, {
            await runtime.setDemoMode(false)
            await runtime.setDemoMode(true)
        }] {
            try await runtime.signIn()
            let model = try #require(runtime.session?.user).assistant
            #expect(model.messages.isEmpty)
            await ask(model, "hi")
            #expect(model.messages.count == 2)
            await leave()
            #expect(!runtime.isSignedIn)
        }
    }

    // MARK: - Set-up

    private func call(theme: JSONValue) -> ToolCall {
        ToolCall(id: "c1", name: "set_theme", arguments: ["theme": theme])
    }

    private func ask(_ model: AssistantModel, _ text: String) async {
        model.input = text
        model.send()
        await model.wait()
    }

    private func makeModel(
        _ provider: ScriptedProvider, setAppearance: @escaping (Appearance) -> Void = { _ in }
    ) async -> AssistantModel {
        let store = AISettingsStore(plain: MemoryStorage(), secure: MemoryStorage())
        let configuration = AssistantConfiguration(
            isDemoMode: true, store: store, demoProvider: provider, transport: ScriptedTransport()
        )
        return AssistantModel(configuration: configuration, setAppearance: setAppearance)
    }
}

/// Gives the replies in turn, and the last one again after that.
nonisolated private final class ScriptedProvider: LLMProvider, @unchecked Sendable {
    private let lock = NSLock()
    private let replies: [LLMResponse]
    private let hangsAfterFirstPiece: Bool
    private var failure: AIError?
    private var received: [LLMRequest] = []

    init(_ replies: [LLMResponse], hangsAfterFirstPiece: Bool = false) {
        self.replies = replies
        self.hangsAfterFirstPiece = hangsAfterFirstPiece
    }

    var requests: [LLMRequest] { lock.withLock { received } }

    func fail(with error: AIError?) { lock.withLock { failure = error } }

    func complete(_ request: LLMRequest) async throws -> LLMResponse {
        throw AIError(.invalidRequest, "The app streams.")
    }

    func stream(_ request: LLMRequest) -> AsyncThrowingStream<LLMStreamEvent, any Error> {
        let (reply, failure) = lock.withLock {
            received.append(request)
            return (replies[min(received.count, replies.count) - 1], self.failure)
        }
        return AsyncThrowingStream { continuation in
            if let failure { return continuation.finish(throwing: failure) }
            for word in reply.content.split(separator: " ") {
                continuation.yield(.textDelta(hangsAfterFirstPiece ? word + " " : reply.content))
                if hangsAfterFirstPiece { return }
                break
            }
            continuation.yield(.done(reply))
            continuation.finish()
        }
    }
}
