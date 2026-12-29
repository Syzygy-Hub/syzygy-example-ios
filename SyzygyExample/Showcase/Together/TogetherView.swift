import SwiftUI
import syzygy_ui_ios

/// Cards that use several libraries together. Everything works offline, with no keys.
struct TogetherView: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var demos = TogetherDemos()

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                NetworkCard(demo: demos.network)
                TokenRefreshCard(demo: demos.tokens)
                EventsCard(demo: demos.events)
                CounterCard(demo: demos.counter)
                StreamingCard(demo: demos.streaming)
                ThemeCard()
            }
            .padding(theme.spacing.md)
        }
        .navigationTitle("Together")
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
