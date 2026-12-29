import SwiftUI
import syzygy_ui_ios

struct NetworkCard: View {
    let demo: NetworkDemo

    var body: some View {
        DemoCard(title: "Networking", detail: "URLSessionNetworkClient against a server inside the app") {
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
}

struct TokenRefreshCard: View {
    let demo: TokenRefreshDemo

    var body: some View {
        DemoCard(title: "Token refresh", detail: "AuthenticatedNetworkClient with its own demo session") {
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
}

struct EventsCard: View {
    @Environment(\.syzygyTheme) private var theme
    let demo: EventsDemo

    var body: some View {
        DemoCard(title: "Events", detail: "Publish on the Core EventBus; a subscriber lists what arrives") {
            PrimaryButton("Publish Event") { demo.publish() }
            Text(received)
                .font(theme.typography.body)
                .foregroundStyle(theme.colors.textPrimary)
        }
    }

    private var received: String {
        demo.received.isEmpty
            ? "Nothing received yet"
            : "Received: " + demo.received.map { "#\($0.number)" }.joined(separator: ", ")
    }
}

struct CounterCard: View {
    @Environment(\.syzygyTheme) private var theme
    let demo: CounterDemo

    var body: some View {
        DemoCard(title: "State", detail: "A Core StateStore counter") {
            Text("Count: \(demo.count)")
                .font(theme.typography.title)
                .foregroundStyle(theme.colors.textPrimary)
            HStack(spacing: theme.spacing.sm) {
                SecondaryButton("Minus") { demo.send(.decrement) }
                SecondaryButton("Reset") { demo.send(.reset) }
                PrimaryButton("Plus") { demo.send(.increment) }
            }
        }
    }
}

struct StreamingCard: View {
    @Environment(\.syzygyTheme) private var theme
    let demo: StreamingDemo

    var body: some View {
        DemoCard(title: "Streaming", detail: "OpenAICompatibleProvider with a fake transport") {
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
}

struct ThemeCard: View {
    @Environment(\.colorScheme) private var appScheme
    @State private var choice = ThemeChoice.system

    var body: some View {
        DemoCard(title: "Theme", detail: "A panel in system, light, dark, or a custom light and dark pair") {
            SegmentedControl(options: ThemeChoice.allCases, selection: $choice) { $0.rawValue }
            SyzygyThemeProvider(theme: choice.theme, lightTheme: choice.lightTheme, darkTheme: choice.darkTheme) { _ in
                ThemePreview(name: choice.rawValue)
            }
            .environment(\.colorScheme, choice.colorScheme ?? appScheme)
        }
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
