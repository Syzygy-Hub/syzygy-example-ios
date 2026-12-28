import SwiftUI
import SyzygyServices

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

    func advanceOneHour() {
        clock.advance(seconds: 3600)
        text = "Fake clock moved 1 hour"
    }
}

struct ServicesRemoteConfigEntry: View {
    @State private var demo = RemoteConfigShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "RemoteConfig: NetworkedRemoteConfigProvider",
            detail: "Typed values, cached for an hour. Uses a fake server and a fake clock."
        ) {
            Button("Fetch") { Task { await demo.fetch() } }
            Button("Move clock 1 hour") { demo.advanceOneHour() }
            Text(demo.text)
        }
    }
}
