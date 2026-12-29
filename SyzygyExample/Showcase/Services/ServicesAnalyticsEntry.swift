import SwiftUI
import SyzygyFoundation
import SyzygyServicesTesting
import syzygy_ui_ios

struct ServicesAnalyticsEntry: ShowcaseItem {
    static let title = "Analytics"
    static let detail = "ConsoleAnalyticsProvider, an AnalyticsProvider for development: adds the session to each "
        + "event and hides secrets. Nothing is sent."

    @State private var analytics = ConsoleAnalyticsProvider()
    @State private var text = "Nothing tracked yet"

    var content: some View {
        SecondaryButton("Track a screen view") {
            analytics.trackScreen("Services")
            show()
        }
        SecondaryButton("Track an event with a secret") {
            analytics.track(AnalyticsEvent(name: "signed_in", properties: ["plan": "free", "token": "demo-secret"]))
            show()
        }
        SecondaryButton("Reset: a new session") {
            analytics.reset()
            text = "New session \(analytics.sessionId.prefix(8))"
        }
        ResultText(text)
    }

    private func show() {
        let properties = analytics.lastTrackedProperties() ?? [:]
        text = properties.sorted { $0.key < $1.key }.map { key, value in
            guard case .string(let text) = value else { return "\(key) = \(value)" }
            return "\(key) = \(key == "session_id" ? text.prefix(8) : text[...])"
        }.joined(separator: "\n")
    }
}
