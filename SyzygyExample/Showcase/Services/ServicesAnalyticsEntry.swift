import SwiftUI
import SyzygyFoundation

struct ServicesAnalyticsEntry: View {
    @State private var analytics = FakeAnalytics()
    @State private var text = "Nothing tracked yet"

    var body: some View {
        ShowcaseEntry(
            title: "Analytics: AnalyticsProvider",
            detail: "Services' console provider is in SyzygyServicesTesting, which the app does not link. "
                + "This is the app's own fake; nothing is sent."
        ) {
            Button("Track screen view") {
                analytics.track(AnalyticsEvent(name: "screen_view", properties: ["screen_name": "Services"]))
                text = analytics.lines.suffix(3).joined(separator: "\n")
            }
            Text(text)
        }
    }
}
