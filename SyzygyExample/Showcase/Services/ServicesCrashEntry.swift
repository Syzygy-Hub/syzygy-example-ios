import SwiftUI
import SyzygyFoundation
import SyzygyServices

@Observable
final class CrashShowcase {
    private(set) var text = "Nothing recorded yet"

    private let clock = ShowcaseClock()
    private let reporter: ShowcaseCrashReporter

    init() {
        reporter = ShowcaseCrashReporter(timeProvider: clock)
    }

    func leaveBreadcrumb() {
        clock.advance(seconds: 1)
        reporter.leaveBreadcrumb(message: "Opened checkout", metadata: nil)
        show()
    }

    func recordError() {
        reporter.recordError(SyzygyFoundationError.authentication(underlying: nil), metadata: [:])
        show()
    }

    private func show() {
        text = reporter.store.lines.suffix(4).joined(separator: "\n")
    }
}

struct ServicesCrashEntry: View {
    @State private var demo = CrashShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "CrashReporting: CrashReporter / Breadcrumb",
            detail: "Non-fatal errors and breadcrumbs. Uses the app's own fake reporter and clock."
        ) {
            Button("Leave breadcrumb") { demo.leaveBreadcrumb() }
            Button("Record error") { demo.recordError() }
            Text(demo.text)
        }
    }
}
