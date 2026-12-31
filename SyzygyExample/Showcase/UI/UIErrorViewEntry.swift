import SwiftUI
import syzygy_ui_ios

@Observable
final class ErrorViewShowcase {
    var isRetryable = true
    private(set) var retries = 0

    var error: UIShowcaseError { isRetryable ? .timeout : .notFound }

    func retry() { retries += 1 }
}

struct UIErrorViewEntry: ShowcaseItem {
    static let title = "Error view"
    static let detail = "ErrorStateView: the error's message. Retry appears only for errors worth trying again."

    @State private var demo = ErrorViewShowcase()

    var content: some View {
        ToggleSwitch(label: "Retryable error", isOn: $demo.isRetryable)
        ErrorStateView(error: demo.error, retryAction: demo.retry)
            .frame(maxWidth: .infinity)
        ResultText("Retries: \(demo.retries)")
    }
}
