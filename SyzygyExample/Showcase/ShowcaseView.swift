import SwiftUI
import syzygy_ui_ios

/// The parts of the showcase: a mix of libraries, then one page per library.
nonisolated enum ShowcasePage: String, CaseIterable, Sendable {
    case together, foundation, core, services, ui, ai

    var title: String {
        switch self {
        case .together: "Together"
        case .foundation: "Foundation"
        case .core: "Core"
        case .services: "Services"
        case .ui: "UI"
        case .ai: "AI"
        }
    }

    var systemImage: String {
        switch self {
        case .together: "square.grid.2x2"
        case .foundation: "cube"
        case .core: "cpu"
        case .services: "network"
        case .ui: "paintbrush"
        case .ai: "sparkles"
        }
    }

    /// Everything the page shows, in order. A new entry is added here.
    @MainActor var entries: [any ShowcaseItem.Type] {
        switch self {
        case .together: [
            NetworkCard.self, TokenRefreshCard.self, EventsCard.self, CounterCard.self, StreamingCard.self,
            ThemeCard.self
        ]
        case .foundation: [
            IDEntry.self, TimeEntry.self, DurationEntry.self, VersionEntry.self, ConfigurationEntry.self,
            ErrorsEntry.self, RetryableErrorsEntry.self, LoadStateEntry.self, PagingEntry.self,
            DateFormattingEntry.self, LoggingContractEntry.self, AnalyticsContractEntry.self,
            StorageContractEntry.self, NetworkContractEntry.self, WebSocketContractEntry.self,
            AuthContractEntry.self, ConnectivityContractEntry.self, ValidationContractEntry.self,
            TestFixturesEntry.self
        ]
        case .core: [
            CoreErrorsEntry.self, CoreConfigurationEntry.self, CoreContainerEntry.self, CoreEventBusEntry.self,
            CoreFeatureFlagsEntry.self, CoreLifecycleEntry.self, CoreLoggingEntry.self, CoreNavigationEntry.self,
            CoreSchedulingEntry.self, CoreStateEntry.self, CoreValidationEntry.self, CoreVersionEntry.self
        ]
        case .services: [
            ServicesNetworkingEntry.self, ServicesAuthEntry.self, ServicesStorageEntry.self,
            ServicesFileEntry.self, ServicesRemoteConfigEntry.self, ServicesWebSocketEntry.self,
            ServicesPushEntry.self, ServicesAnalyticsEntry.self, ServicesCrashEntry.self,
            ServicesDeviceEntry.self, ServicesRedactionEntry.self, ServicesConnectivityEntry.self
        ]
        case .ui: [
            UILoadStateEntry.self, UIErrorViewEntry.self, UIFormsEntry.self, UIDatesEntry.self,
            UIImagesEntry.self, UIPhoneEntry.self, UIPagedListEntry.self, UIOfflineBannerEntry.self,
            UITrackingEntry.self, UIButtonsEntry.self, UIInputsEntry.self, UIFeedbackEntry.self,
            UIDisplayEntry.self, UINavigationEntry.self, UIOverlaysEntry.self, UILayoutEntry.self,
            UIThemeEntry.self
        ]
        case .ai: [
            AIChatEntry.self, AIErrorsEntry.self, AIMemoryEntry.self, AISearchEntry.self,
            AIOpenAIEntry.self, AIClaudeEntry.self, AICustomEntry.self, AIAgentEntry.self
        ]
        }
    }

    @MainActor func screen(titled title: String) -> AnyView {
        guard let entry = entries.first(where: { $0.title == title }) else { return AnyView(EmptyView()) }
        return AnyView(entry.init())
    }
}

/// The list of showcase pages.
struct ShowcaseView: View {
    @Environment(\.syzygyTheme) private var theme
    @Environment(Navigator.self) private var navigator

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                ForEach(ShowcasePage.allCases, id: \.self) { page in
                    ListRow(title: page.title, systemImage: page.systemImage) {
                        navigator.open(.showcasePage(page))
                    }
                }
            }
            .padding(theme.spacing.md)
        }
        .navigationTitle("Showcase")
    }
}

/// The entries of one page.
struct ShowcasePageView: View {
    @Environment(\.syzygyTheme) private var theme
    @Environment(Navigator.self) private var navigator
    let page: ShowcasePage

    var body: some View {
        ScrollView {
            LazyVStack(spacing: theme.spacing.sm) {
                ForEach(page.entries.map { Row(title: $0.title, detail: $0.detail) }) { row in
                    ListRow(title: row.title, subtitle: row.detail) {
                        navigator.open(.showcaseEntry(page, title: row.title))
                    }
                }
            }
            .padding(theme.spacing.md)
        }
        .navigationTitle(page.title)
    }

    private struct Row: Identifiable {
        let title: String
        let detail: String

        var id: String { title }
    }
}
