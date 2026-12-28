import SwiftUI
import syzygy_ui_ios

/// One card per library feature. Everything works offline, with no keys.
struct FeaturesView: View {
    @Environment(\.syzygyTheme) private var theme
    let demos: FeatureDemos

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                NetworkCard(demo: demos.network)
                TokenRefreshCard(demo: demos.tokens)
                EventsCard(demo: demos.events)
                CounterCard(demo: demos.counter)
                StreamingCard(demo: demos.streaming)
                ThemeCard()
                NavigationLink("Foundation showcase") { FoundationShowcaseView() }
            }
            .padding(theme.spacing.md)
        }
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle("Features")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The shared look of one demo.
struct DemoCard<Content: View>: View {
    @Environment(\.syzygyTheme) private var theme
    let title: String
    let detail: String
    @ViewBuilder let content: Content

    var body: some View {
        CardView {
            VStack(alignment: .leading, spacing: theme.spacing.sm) {
                Text(title)
                    .font(theme.typography.headline)
                    .foregroundStyle(theme.colors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(detail)
                    .font(theme.typography.footnote)
                    .foregroundStyle(theme.colors.textSecondary)
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
