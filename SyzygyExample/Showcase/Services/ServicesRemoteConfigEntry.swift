import SwiftUI
import SyzygyServices
import SyzygyServicesTesting
import syzygy_ui_ios

@Observable
final class RemoteConfigShowcase {
    private(set) var text = "Not fetched yet (default version 0)"

    private let clock = ShowcaseClock()
    private let client = ShowcaseConfigClient()
    private let config: NetworkedRemoteConfigProvider

    init() {
        config = NetworkedRemoteConfigProvider(
            client: client,
            endpoint: "https://config.example.invalid",
            defaults: ["version": 0, "new_checkout": false],
            timeProvider: clock
        )
    }

    func fetch() async {
        await config.fetch()
        let version = config.int(forKey: "version") ?? 0
        let checkout = config.bool(forKey: "new_checkout") == true ? "on" : "off"
        text = "Version \(version), new checkout \(checkout). Requests made: \(client.requestCount)"
    }

    /// The stand-in for tests and previews, behind the same protocol.
    func readInMemory() {
        let provider: any RemoteConfigProvider = InMemoryRemoteConfigProvider(initialValues: ["version": 7])
        text = "In memory: version \(provider.int(forKey: "version") ?? 0)"
    }

    func advanceOneHour() {
        clock.advance(seconds: 3600)
        text = "Fake clock moved 1 hour"
    }
}

struct ServicesRemoteConfigEntry: ShowcaseItem {
    static let title = "Remote config"
    static let detail = "RemoteConfigProvider, NetworkedRemoteConfigProvider and "
        + "InMemoryRemoteConfigProvider: typed values, cached for an hour. Uses a fake server and a fake clock."

    @State private var demo = RemoteConfigShowcase()

    var content: some View {
        SecondaryButton("Fetch") { Task { await demo.fetch() } }
        SecondaryButton("Read an in-memory provider") { demo.readInMemory() }
        SecondaryButton("Move clock 1 hour") { demo.advanceOneHour() }
        ResultText(demo.text)
    }
}
