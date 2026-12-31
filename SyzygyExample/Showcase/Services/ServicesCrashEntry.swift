import SwiftUI
import SyzygyFoundation
import SyzygyServices
import SyzygyServicesTesting
import syzygy_ui_ios

@Observable
final class CrashShowcase {
    private(set) var text = "Nothing recorded yet"

    private let clock = ShowcaseClock()
    private let reporter: ConsoleCrashReporter

    init() {
        reporter = ConsoleCrashReporter(timeProvider: clock)
    }

    func leaveBreadcrumb() {
        clock.advance(seconds: 1)
        reporter.leaveBreadcrumb(message: "Opened checkout")
        show()
    }

    func setMetadata() {
        reporter.setMetadata(key: "cart", value: "3 items")
        reporter.setMetadata(key: "password", value: "demo-secret")
        show()
    }

    func recordError() {
        let hook: any CrashReporter = reporter
        hook.recordError(SyzygyFoundationError.authentication(underlying: nil), metadata: [:])
        text = "Recorded with \(reporter.currentBreadcrumbs().count) breadcrumb(s). "
            + "The report is in Xcode's console."
    }

    private func show() {
        let crumbs = reporter.currentBreadcrumbs().map(describe)
        let metadata = reporter.currentMetadata().sorted { $0.key < $1.key }.map { "\($0.key) = \($0.value)" }
        text = (crumbs.suffix(4) + metadata).joined(separator: "\n")
    }

    private func describe(_ crumb: Breadcrumb) -> String {
        "\(Int(crumb.timestamp.timeIntervalSince1970)) s: \(crumb.message)"
    }
}

struct ServicesCrashEntry: ShowcaseItem {
    static let title = "Crash reporting"
    static let detail = "CrashReporter, Breadcrumb and ConsoleCrashReporter: errors and what led to them, "
        + "on a fake clock. Nothing is sent."

    @State private var demo = CrashShowcase()

    var content: some View {
        SecondaryButton("Leave breadcrumb") { demo.leaveBreadcrumb() }
        SecondaryButton("Add details (one is a secret)") { demo.setMetadata() }
        SecondaryButton("Record error") { demo.recordError() }
        ResultText(demo.text)
    }
}
