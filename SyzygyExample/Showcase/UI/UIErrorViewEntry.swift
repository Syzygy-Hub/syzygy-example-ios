import SwiftUI
import syzygy_ui_ios

@Observable
final class ErrorViewShowcase {
    var isRetryable = true
    private(set) var retries = 0

    var error: UIShowcaseError { isRetryable ? .timeout : .notFound }

    func retry() { retries += 1 }
}

struct UIErrorViewEntry: View {
    @State private var demo = ErrorViewShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Error view: ErrorStateView(error:)",
            detail: "Shows the error's message. Retry appears only for errors worth retrying."
        ) {
            Toggle("Retryable error", isOn: $demo.isRetryable)
            ErrorStateView(error: demo.error, retryAction: demo.retry)
                .buttonStyle(.borderless)
                .frame(maxWidth: .infinity)
            Text("Retries: \(demo.retries)")
        }
    }
}
