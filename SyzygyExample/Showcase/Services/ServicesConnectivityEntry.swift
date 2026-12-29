import Combine
import SwiftUI
import SyzygyFoundation
import SyzygyServices
import syzygy_ui_ios

/// What the device's detector reports, until another state is chosen by hand.
@Observable
final class ConnectivityShowcase {
    /// `nil` follows the device.
    var pretended: ConnectivityState?
    private(set) var detected: ConnectivityState

    var state: ConnectivityState { pretended ?? detected }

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

struct ServicesConnectivityEntry: ShowcaseItem {
    static let title = "Online and offline"
    static let detail = "NWPathConnectivityProvider watches the device's network path. "
        + "The other choices only change what this screen shows."

    @State private var demo = ConnectivityShowcase()

    var content: some View {
        SecondaryButton("Pretend disconnected") { demo.pretended = .disconnected }
        SecondaryButton("Pretend connected") { demo.pretended = .connected }
        SecondaryButton("Pretend unknown") { demo.pretended = .unknown }
        SecondaryButton("Follow the device") { demo.pretended = nil }
        ResultText("State: \(String(describing: demo.state)) (\(demo.pretended == nil ? "this device" : "pretended"))")
    }
}
