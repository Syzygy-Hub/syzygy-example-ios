import Foundation
import SyzygyAI
import SyzygyFoundation
import Testing
@testable import SyzygyExample

@MainActor
struct AIShowcaseTests {

    @Test func chatChangesTheThemeThroughTheToolCall() async {
        let demo = ChatShowcase(provider: FakeLLMProvider(delayMs: 0))
        #expect(demo.theme == nil)
        demo.send()
        await demo.wait()
        #expect(demo.theme == .dark)
        #expect(demo.lines.map(\.text) == ["dark mode", "Switching to dark mode.", "Done."])
        demo.input = "light mode"
        demo.send()
        await demo.wait()
        #expect(demo.theme == .light)
        #expect(!demo.isStreaming)
    }

    @Test func chatCanBeStopped() async {
        let demo = ChatShowcase(provider: FakeLLMProvider(delayMs: 60_000))
        demo.send()
        #expect(demo.isStreaming)
        demo.stop()
        await demo.wait()
        #expect(!demo.isStreaming)
        #expect(demo.theme == nil)
        #expect(demo.lines.last?.text == "Stopped.")
    }

    @Test(arguments: [("Bad key", false), ("Rate limited", true), ("No network", true), ("Timeout", true)])
    func aRetryableFailureSucceedsOnRetry(name: String, isRetryable: Bool) async throws {
        let demo = AIErrorShowcase()
        let code = try #require(AIErrorShowcase.choices.first { $0.name == name }).code
        await demo.fail(with: code)
        #expect(demo.error?.code == code)
        #expect(demo.error?.isRetryable == isRetryable)
        await demo.retry()
        #expect(demo.error == nil)
        #expect(demo.text.hasPrefix("Answered"))
    }

    @Test func memoryIsKeptApartByNamespace() async {
        let demo = MemoryShowcase()
        await demo.remember()
        await demo.search()
        #expect(demo.text == "In home: I like green tea")
        demo.namespace = "work"
        await demo.search()
        #expect(demo.text == "In work: nothing")
    }

    @Test func searchRanksWhatMatches() async {
        let demo = SearchShowcase()
        await demo.search()
        #expect(demo.found == ["tea 100%", "coffee 50%"])
        demo.bestOnly = true
        await demo.search()
        #expect(demo.found == ["tea 100%"])
    }

    @Test func eachConnectorReadsItsOwnFormat() async {
        let request = LLMRequest(messages: [LLMMessage(role: .user, content: "Hello")], model: "demo")
        let demo = ConnectorShowcase()
        await demo.stream(from: AIOpenAIEntry.provider, request)
        #expect(demo.text.hasPrefix("Sent to /v1/chat/completions\nHello from a made-up OpenAI-style server."))
        await demo.stream(from: AIClaudeEntry.provider, request)
        #expect(demo.text.hasPrefix("Sent to /v1/messages\nHello from a made-up Claude server."))
        await demo.stream(from: AICustomEntry.provider, request)
        #expect(demo.text.hasPrefix("Sent to /words\nHello from a made-up custom server."))
    }

    @Test func theAgentRunsItsToolOnlyWhenApproved() async {
        let demo = AgentShowcase()
        await demo.run()
        #expect(demo.text.contains("Tool set_theme: ok. The theme would be dark."))
        #expect(demo.text.contains("Answer: Done.\nStopped: completed"))
        demo.approves = false
        await demo.run()
        #expect(demo.text.contains("Tool set_theme: denied"))
    }
}
