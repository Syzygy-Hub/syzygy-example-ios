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

struct UITrackingEntry: View {
    @State private var demo = TrackingShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Logging and tracking: buttons",
            detail: "A button with a tracking name logs and tracks each tap. One without records nothing."
        ) {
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
            Text("Taps: \(demo.taps)")
            Text(demo.lines.isEmpty ? "Nothing recorded yet" : demo.lines.suffix(4).joined(separator: "\n"))
                .font(.footnote.monospaced())
        }
    }
}
