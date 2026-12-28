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

    @Test func chosenErrorIsShownAndCanBeRetried() async {
        let demo = AIErrorShowcase()
        await demo.run()
        #expect(demo.error?.code == .rateLimited)
        #expect(demo.error?.isRetryable == true)
        demo.code = .authentication
        await demo.run()
        #expect(demo.error?.code == .authentication)
        #expect(demo.error?.isRetryable == false)
        #expect(demo.attempts == 2)
    }

    @Test func memoryAndSearchFindWhatMatches() async {
        let demo = MemoryShowcase()
        await demo.remember()
        await demo.search()
        #expect(demo.remembered == ["I like green tea"])
        #expect(demo.found == ["tea 100%"])
        demo.question = "brewed tea"
        await demo.search()
        #expect(demo.found == ["tea 100%", "coffee 50%"])
    }

    @Test(arguments: [
        (ConnectorChoice.openAI, "Hello from a made-up OpenAI-style server.", "/v1/chat/completions"),
        (ConnectorChoice.claude, "Hello from a made-up Claude server.", "/v1/messages"),
        (ConnectorChoice.custom, "Hello from a made-up custom server.", "/words")
    ])
    func connectorReadsItsReply(choice: ConnectorChoice, reply: String, path: String) async {
        let demo = ConnectorShowcase()
        demo.choice = choice
        await demo.run()
        #expect(demo.reply == reply)
        #expect(demo.address == path)
    }
}
