import Combine
import SwiftUI
import SyzygyFoundation
import SyzygyServices

/// What the detector reports, unless the app pretends to be offline.
@Observable
final class ConnectivityShowcase {
    var pretendOffline = false
    private(set) var detected: ConnectivityState

    var state: ConnectivityState { pretendOffline ? .disconnected : detected }

    private let provider: any ConnectivityProvider
    private var subscription: AnyCancellable?

    init(provider: any ConnectivityProvider = NWPathConnectivityProvider()) {
        self.provider = provider
        detected = provider.state
        subscription = provider.statePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in self?.detected = state }
    }
}

struct ServicesConnectivityEntry: View {
    @State private var demo = ConnectivityShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Online / offline: NWPathConnectivityProvider",
            detail: "Watches the device's network path. The switch only changes what this screen shows."
        ) {
            Toggle("Pretend offline", isOn: $demo.pretendOffline)
            Text("State: \(String(describing: demo.state))")
        }
    }
}
