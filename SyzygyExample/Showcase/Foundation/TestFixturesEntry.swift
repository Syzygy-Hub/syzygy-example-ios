import SwiftUI
import SyzygyFoundation
import SyzygyFoundationTesting
import syzygy_ui_ios

/// The helpers of `SyzygyFoundationTesting`. They are meant for test targets; the app links them
/// only to show them here.
struct TestFixturesEntry: ShowcaseItem {
    static let title = "Test fixtures"
    static let detail = "SyzygyFoundationTesting: FixtureProvider, FixedTimeProvider, SpyAnalyticsProvider and the "
        + "Mock stand-ins, which record what a test did."

    @State private var lines: [String] = []

    var content: some View {
        SecondaryButton("Use every helper") { Task { lines = await Self.run() } }
        ResultText(lines.isEmpty ? "Nothing used yet" : lines.joined(separator: "\n"))
    }

    static func run() async -> [String] {
        [
            fixture(AuthToken.self),
            clock(),
            logger(),
            analytics(),
            await network(),
            await storage(),
            await auth(),
            connectivity(),
            await webSocket()
        ]
    }

    private static func fixture<Value: FixtureProvider>(_ type: Value.Type) -> String {
        let token = type.fixture() as? AuthToken
        return "FixtureProvider: \(token?.accessToken ?? "")"
    }

    private static func clock() -> String {
        let clock = FixedTimeProvider(fixedTime: SyzygyTimestamp(millisecondsSinceEpoch: 1000))
        clock.fixedTime = SyzygyTimestamp(millisecondsSinceEpoch: 3000)
        return "FixedTimeProvider: \(clock.now().millisecondsSinceEpoch) ms"
    }

    private static func logger() -> String {
        let logger = MockLogger()
        logger.warning("Careful")
        return "MockLogger: \(logger.entries(for: .warning).count) warning"
    }

    private static func analytics() -> String {
        let spy = SpyAnalyticsProvider()
        spy.track(AnalyticsEvent(name: "opened"))
        return "SpyAnalyticsProvider: \(spy.events(named: "opened").count) event"
    }

    private static func network() async -> String {
        let client = MockNetworkClient()
        client.responses = [.fixture()]
        let status = try? await client.execute(.fixture()).statusCode
        do {
            // No answer is queued for a second request.
            _ = try await client.execute(.fixture())
            return "MockNetworkClient: \(status ?? 0)"
        } catch {
            return "MockNetworkClient: \(status ?? 0), then \((error as? MockNetworkClientError).map { "\($0)" } ?? "")"
        }
    }

    private static func storage() async -> String {
        let storage = MockStorageProvider()
        let key = StorageKey<Int>(identifier: "answer")
        try? await storage.set(42, for: key)
        return "MockStorageProvider: \((try? await storage.get(key)) ?? 0)"
    }

    private static func auth() async -> String {
        let auth = MockAuthProvider()
        _ = try? await auth.refresh()
        return "MockAuthProvider: \(auth.refreshCallCount) refresh"
    }

    private static func connectivity() -> String {
        "MockConnectivityProvider: \(MockConnectivityProvider(initialState: .disconnected).state)"
    }

    private static func webSocket() async -> String {
        let socket = MockWebSocketProvider()
        guard let url = URL(string: "wss://fake.invalid") else { return "" }
        try? await socket.connect(to: url)
        try? await socket.send(text: "hello")
        return "MockWebSocketProvider: \(await socket.sentMessages.count) message"
    }
}
