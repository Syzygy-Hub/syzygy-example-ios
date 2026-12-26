import Foundation
import SyzygyAI
import SyzygyCore
import syzygy_ui_ios
import Testing
@testable import SyzygyExample

@MainActor
struct FeatureDemoTests {

    @Test func requestSucceeds() async {
        let demo = NetworkDemo()

        await demo.loadGreeting()

        #expect(demo.outcome == .success("Hello from the demo server"))
    }

    @Test func serverErrorIsReportedAndRetrySucceeds() async {
        let demo = NetworkDemo()

        await demo.loadReport()
        #expect(demo.outcome == .failure("The server could not handle the request (HTTP 503)."))

        await demo.retry()
        #expect(demo.outcome == .success("Report ready"))
    }

    @Test func concurrentRequestsShareOneRefresh() async {
        let demo = TokenRefreshDemo()

        for _ in 0..<3 {
            demo.expireToken()
            await demo.sendRequests()

            #expect(demo.result == TokenRefreshDemo.Result(succeeded: 5, refreshes: 1))
        }
    }

    @Test func subscriberReceivesPublishedEventsInOrder() async {
        let demo = EventsDemo(bus: EventBus())

        demo.publish()
        demo.publish()

        #expect(await eventually { demo.received == [DemoEvent(number: 1), DemoEvent(number: 2)] })
    }

    @Test func counterFollowsTheStore() async {
        let demo = CounterDemo()

        demo.send(.increment)
        demo.send(.increment)
        demo.send(.decrement)
        #expect(await eventually { demo.count == 1 })

        demo.send(.reset)
        #expect(await eventually { demo.count < 1 })
    }

    @Test func streamArrivesInFull() async {
        let demo = StreamingDemo(transport: DemoStreamTransport(delay: .milliseconds(1)))

        demo.start()
        await demo.wait()

        #expect(demo.status == .finished)
        #expect(demo.text == DemoStreamTransport.reply)
    }

    @Test func cancelStopsTheStream() async throws {
        let demo = StreamingDemo(transport: DemoStreamTransport(delay: .milliseconds(20)))

        demo.start()
        #expect(await eventually { !demo.text.isEmpty })
        demo.cancel()
        await demo.wait()
        let partial = demo.text
        try await Task.sleep(for: .milliseconds(100))

        #expect(demo.status == .cancelled)
        #expect(demo.text == partial)
        #expect(partial.count < DemoStreamTransport.reply.count)
    }

    @Test func customThemeHasItsOwnLightAndDarkColours() {
        #expect(ThemeChoice.ocean.theme == .default)
        #expect(ThemeChoice.ocean.lightTheme != .light)
        #expect(ThemeChoice.ocean.darkTheme != .dark)
        #expect(ThemeChoice.system.lightTheme == .light)
        #expect(ThemeChoice.dark.theme == .dark)
    }

    /// Delivery is asynchronous, so give it a moment.
    private func eventually(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<300 {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return false
    }
}
