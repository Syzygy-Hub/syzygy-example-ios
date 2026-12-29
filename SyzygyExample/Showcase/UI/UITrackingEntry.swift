import SwiftUI
import syzygy_ui_ios

@Observable
final class TrackingShowcase {
    private(set) var lines: [String] = []
    private(set) var taps = 0

    var recorder: UIShowcaseRecorder {
        UIShowcaseRecorder { [weak self] line in
            Task { @MainActor in self?.lines.append(line) }
        }
    }

    func tapped() { taps += 1 }
}

struct UITrackingEntry: ShowcaseItem {
    static let title = "Logging and tracking"
    static let detail = "Every button takes a trackingName, a LoggerProtocol and an AnalyticsProvider. "
        + "With a name each tap is logged and tracked; without one nothing is recorded."

    @State private var demo = TrackingShowcase()

    var content: some View {
        PrimaryButton(
            "Tracked button",
            trackingName: "showcase_tracked",
            logger: demo.recorder,
            analytics: demo.recorder
        ) { demo.tapped() }
        SecondaryButton(
            "Untracked button",
            trackingName: nil,
            logger: demo.recorder,
            analytics: demo.recorder
        ) { demo.tapped() }
        ResultText("Taps: \(demo.taps)")
        ResultText(demo.lines.isEmpty ? "Nothing recorded yet" : demo.lines.suffix(4).joined(separator: "\n"))
    }
}
