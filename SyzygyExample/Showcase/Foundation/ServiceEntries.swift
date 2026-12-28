import SwiftUI
import SyzygyFoundation

/// Connectivity, logging and analytics, each against a fake.
struct ServiceEntries: View {
    var body: some View {
        ConnectivityEntry()
        LoggerEntry()
        AnalyticsEntry()
    }
}

private struct ConnectivityEntry: View {
    @State private var provider = FakeConnectivity()
    @State private var state = ConnectivityState.connected

    var body: some View {
        ShowcaseEntry(
            title: "ConnectivityProvider",
            detail: "Whether the device is online. Uses a fake; the radio is not read."
        ) {
            Toggle("Online", isOn: Binding(
                get: { state.isConnected },
                set: { provider.set($0 ? .connected : .disconnected) }
            ))
            Text("State: \(String(describing: state))")
                .onReceive(provider.statePublisher) { state = $0 }
        }
    }
}

private struct LoggerEntry: View {
    @State private var logger = FakeLogger()
    @State private var lines: [String] = []

    var body: some View {
        ShowcaseEntry(
            title: "LoggerProtocol / LogEntry / LogLevel",
            detail: "Levelled log entries. Uses a fake that keeps them in memory."
        ) {
            Button("Log info") {
                logger.info("Screen opened")
                lines = logger.lines
            }
            Button("Log warning") {
                logger.warning("Low disk space")
                lines = logger.lines
            }
            Text(lines.isEmpty ? "Nothing logged yet" : lines.suffix(3).joined(separator: "\n"))
        }
    }
}

private struct AnalyticsEntry: View {
    @State private var analytics = FakeAnalytics()
    @State private var lines: [String] = []

    var body: some View {
        ShowcaseEntry(
            title: "AnalyticsProvider / AnalyticsEvent / AnalyticsValue",
            detail: "Events with typed properties. Uses a fake; nothing is sent."
        ) {
            Button("Track event") {
                analytics.track(AnalyticsEvent(name: "checkout", properties: ["total": 9.99, "items": 2]))
                lines = analytics.lines
            }
            Button("Identify") {
                analytics.identify(userId: "demo", traits: ["plan": "free"])
                lines = analytics.lines
            }
            Button("Reset") {
                analytics.reset()
                lines = analytics.lines
            }
            Text(lines.isEmpty ? "Nothing tracked yet" : lines.suffix(3).joined(separator: "\n"))
        }
    }
}
