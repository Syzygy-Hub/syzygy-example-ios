import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

struct UIOfflineBannerEntry: ShowcaseItem {
    static let title = "Offline banner"
    static let detail = "NetworkStatusBanner follows a detector and shows only while it reports disconnected; "
        + "NetworkStatusBannerAlignment places it. NetworkStatusMonitor watches the device."

    @State private var detector = ShowcaseDetector()
    @State private var state = ConnectivityState.connected
    @State private var isAtBottom = false
    @StateObject private var monitor = NetworkStatusMonitor()

    var content: some View {
        ConnectivityPicker(selection: Binding(get: { state }, set: {
            state = $0
            detector.report($0)
        }))
        ToggleSwitch(label: "At the bottom", isOn: $isAtBottom)
        NetworkStatusBanner(
            provider: detector,
            alignment: isAtBottom ? NetworkStatusBannerAlignment.bottom : .top
        )
        .frame(height: 120)
        ResultText("The fake detector says: \(String(describing: state))\n"
            + "This device is \(monitor.isConnected ? "online" : "offline")")
    }
}
