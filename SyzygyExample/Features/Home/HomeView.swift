import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

/// The first screen after signing in.
struct HomeView: View {
    @Environment(\.syzygyTheme) private var theme
    @Environment(Navigator.self) private var navigator
    let model: HomeModel

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                Text(model.greeting)
                    .font(theme.typography.title)
                    .foregroundStyle(theme.colors.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                if let error = model.profile.error {
                    InlineAlert(message: error.message, variant: .error)
                    SecondaryButton("Retry", action: model.load)
                }
                ListRow(title: "Activity", systemImage: "clock") { navigator.open(.activity) }
                ListRow(title: "Assistant", systemImage: "sparkles") { navigator.open(.assistant) }
                ListRow(title: "Showcase", systemImage: "square.grid.2x2") { navigator.open(.showcase) }
                ListRow(title: "Settings", systemImage: "gearshape") { navigator.open(.settings) }
            }
            .padding(theme.spacing.md)
        }
        .navigationTitle("Home")
        .onAppear(perform: model.start)
    }
}
