import SwiftUI
import syzygy_ui_ios

/// The navigation shell: builds the dependencies, then shows the current route.
struct RootView: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var app = AppRuntime()

    var body: some View {
        VStack(spacing: 0) {
            if app.running?.mode == .demo {
                DemoBadge()
            }
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(theme.colors.background.ignoresSafeArea())
        .tint(theme.colors.primary)
        .preferredColorScheme(app.appearance.colorScheme)
        .environment(app)
        .alert("Demo mode could not be changed. Please try again.", isPresented: Binding(
            get: { app.running != nil && app.switchFailed }, set: { app.switchFailed = $0 }
        )) {}
        .task { await app.start() }
    }

    @ViewBuilder private var content: some View {
        if let running = app.running {
            let navigator = running.navigator
            NavigationStack(path: Binding(get: { navigator.path }, set: { navigator.show($0) })) {
                screen(.start, in: running)
                    .navigationDestination(for: AppRoute.self) { screen($0, in: running) }
            }
            .environment(navigator)
        } else if app.startupFailed {
            InlineAlert(message: "The app could not start.", variant: .error)
                .padding(theme.spacing.md)
        } else {
            LoadingView()
        }
    }

    private func screen(_ route: AppRoute, in running: RunningApp) -> some View {
        ZStack {
            theme.colors.background.ignoresSafeArea()
            switch route {
            case .start: startScreen(in: running)
            case .activity:
                if let user = running.session.user {
                    ActivityView(model: user.activity)
                }
            case .assistant:
                if let user = running.session.user {
                    AssistantView(model: user.assistant, configuration: running.assistant)
                }
            case .settings: SettingsView(running: running)
            case .aiSettings: AISettingsView(configuration: running.assistant)
            case .showcase: ShowcaseView()
            case .showcasePage(let page): ShowcasePageView(page: page)
            case .showcaseEntry(let page, let title): page.screen(titled: title)
            }
        }
    }

    @ViewBuilder private func startScreen(in running: RunningApp) -> some View {
        if let user = running.session.user {
            HomeView(model: user.home)
        } else {
            LoginView(repository: running.session.repository)
        }
    }
}
