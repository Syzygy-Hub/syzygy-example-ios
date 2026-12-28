import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

@Observable
final class OfflineBannerShowcase {
    let detector = ShowcaseDetector()

    var isOffline = false {
        didSet { detector.report(isOffline ? .disconnected : .connected) }
    }
}

struct UIOfflineBannerEntry: View {
    @State private var demo = OfflineBannerShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Offline banner: NetworkStatusBanner(provider:)",
            detail: "Follows a detector. This one is a fake that the switch controls."
        ) {
            Toggle("Offline", isOn: $demo.isOffline)
            NetworkStatusBanner(provider: demo.detector)
                .frame(height: 44)
        }
    }
}
