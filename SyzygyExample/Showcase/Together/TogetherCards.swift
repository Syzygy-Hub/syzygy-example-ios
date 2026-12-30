import SwiftUI
import SyzygyCore
import syzygy_ui_ios

struct NetworkCard: ShowcaseItem {
    static let title = "Networking"
    static let detail = "Services: URLSessionNetworkClient against a server inside the app."

    @State private var demo = NetworkDemo()

    var content: some View {
        PrimaryButton("Send Request", isLoading: demo.outcome == .loading) {
            Task { await demo.loadGreeting() }
        }
        SecondaryButton("Send Failing Request") {
            Task { await demo.loadReport() }
        }
        switch demo.outcome {
        case .success(let message):
            InlineAlert(message: message, variant: .success)
        case .failure(let message):
            InlineAlert(message: message, variant: .error)
            SecondaryButton("Retry") {
                Task { await demo.retry() }
            }
        case .idle, .loading:
            EmptyView()
        }
    }
}

struct TokenRefreshCard: ShowcaseItem {
    static let title = "Token refresh"
    static let detail = "Services: AuthenticatedNetworkClient and SyzygyAuthProvider share one refresh "
        + "between requests."

    @State private var demo = TokenRefreshDemo()

    var content: some View {
        SecondaryButton("Expire Access Token") { demo.expireToken() }
        PrimaryButton("Send \(TokenRefreshDemo.requestCount) Requests", isLoading: demo.isRunning) {
            Task { await demo.sendRequests() }
        }
        if demo.isExpired {
            InlineAlert(message: "The access token has expired.", variant: .warning)
        }
        if let result = demo.result {
            InlineAlert(
                message: "\(result.succeeded) of \(TokenRefreshDemo.requestCount) requests succeeded. "
                    + "Refreshes: \(result.refreshes).",
                variant: result.succeeded == TokenRefreshDemo.requestCount ? .success : .error
            )
        }
    }
}

struct EventsCard: ShowcaseItem {
    static let title = "Events"
    static let detail = "Core: publish on the EventBus; a subscriber lists what arrives."

    @Environment(\.syzygyTheme) private var theme
    @State private var demo = EventsDemo(bus: EventBus())

    var content: some View {
        PrimaryButton("Publish Event") { demo.publish() }
        Text(received)
            .font(theme.typography.body)
            .foregroundStyle(theme.colors.textPrimary)
    }

    private var received: String {
        demo.received.isEmpty
            ? "Nothing received yet"
            : "Received: " + demo.received.map { "#\($0.number)" }.joined(separator: ", ")
    }
}

struct CounterCard: ShowcaseItem {
    static let title = "State"
    static let detail = "Core: a StateStore counter."

    @Environment(\.syzygyTheme) private var theme
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var demo = CounterDemo()

    var content: some View {
        Text("Count: \(demo.count)")
            .font(theme.typography.title)
            .foregroundStyle(theme.colors.textPrimary)
        // Below each other when the text is too large to fit side by side.
        if textSize.isAccessibilitySize {
            VStack(spacing: theme.spacing.sm) { buttons }
        } else {
            HStack(spacing: theme.spacing.sm) { buttons }
        }
    }

    @ViewBuilder private var buttons: some View {
        SecondaryButton("Minus") { demo.send(.decrement) }
        SecondaryButton("Reset") { demo.send(.reset) }
        PrimaryButton("Plus") { demo.send(.increment) }
    }
}

struct StreamingCard: ShowcaseItem {
    static let title = "Streaming"
    static let detail = "AI: OpenAICompatibleProvider with a fake AITransport."

    @Environment(\.syzygyTheme) private var theme
    @State private var demo = StreamingDemo()

    var content: some View {
        PrimaryButton("Start Stream") { demo.start() }
            .disabled(demo.status == .streaming)
        if demo.status == .streaming {
            SecondaryButton("Cancel") { demo.cancel() }
        }
        if !demo.text.isEmpty {
            Text(demo.text)
                .font(theme.typography.body)
                .foregroundStyle(theme.colors.textPrimary)
        }
        switch demo.status {
        case .finished:
            InlineAlert(message: "Finished", variant: .success)
        case .cancelled:
            InlineAlert(message: "Cancelled", variant: .warning)
        case .failed(let message):
            InlineAlert(message: message, variant: .error)
        case .idle, .streaming:
            EmptyView()
        }
    }
}

struct ThemeCard: ShowcaseItem {
    static let title = "Theme"
    static let detail = "UI: a SyzygyThemeProvider panel in system, light, dark, or a custom light and dark pair."

    @Environment(\.colorScheme) private var appScheme
    @State private var choice = ThemeChoice.system

    var content: some View {
        ChoicePicker("Theme", options: ThemeChoice.allCases, selection: $choice) { $0.rawValue }
        SyzygyThemeProvider(theme: choice.theme, lightTheme: choice.lightTheme, darkTheme: choice.darkTheme) { _ in
            ThemePreview(name: choice.rawValue)
        }
        .environment(\.colorScheme, choice.colorScheme ?? appScheme)
    }
}

private struct ThemePreview: View {
    @Environment(\.syzygyTheme) private var theme
    let name: String

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            Badge(name, style: .primary)
            Text("Text, badge and notice take their colours from this theme.")
                .font(theme.typography.body)
                .foregroundStyle(theme.colors.textPrimary)
            InlineAlert(message: "Notice", variant: .info)
        }
        .padding(theme.spacing.md)
        .background(theme.colors.background)
        .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
    }
}
