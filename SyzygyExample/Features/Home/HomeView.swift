import SwiftUI
import syzygy_ui_ios

/// The first screen after signing in.
struct HomeView: View {
    @Environment(\.syzygyTheme) private var theme
    let session: SessionModel
    let demos: FeatureDemos
    @State private var showsSettings = false
    @State private var showsFeatures = false
    @State private var showsFoundation = false
    @State private var showsCore = false
    @State private var showsServices = false
    @State private var showsUI = false
    @State private var showsAI = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: theme.spacing.md) {
                    CardView {
                        Text("You are signed in.")
                            .font(theme.typography.headline)
                            .foregroundStyle(theme.colors.textPrimary)
                            .frame(maxWidth: .infinity)
                    }
                    ListRow(title: "Features", systemImage: "square.grid.2x2") {
                        showsFeatures = true
                    }
                    ListRow(title: "Foundation", systemImage: "cube") {
                        showsFoundation = true
                    }
                    ListRow(title: "Core", systemImage: "cpu") {
                        showsCore = true
                    }
                    ListRow(title: "Services", systemImage: "network") {
                        showsServices = true
                    }
                    ListRow(title: "UI", systemImage: "paintbrush") {
                        showsUI = true
                    }
                    ListRow(title: "AI", systemImage: "sparkles") {
                        showsAI = true
                    }
                    ListRow(title: "Settings", systemImage: "gearshape") {
                        showsSettings = true
                    }
                }
                .padding(theme.spacing.md)
            }
            .background(theme.colors.background.ignoresSafeArea())
            .navigationTitle("Home")
            .navigationDestination(isPresented: $showsSettings) {
                SettingsView(session: session)
            }
            .navigationDestination(isPresented: $showsFoundation) {
                FoundationShowcaseView()
            }
            .navigationDestination(isPresented: $showsCore) {
                CoreShowcaseView()
            }
            .navigationDestination(isPresented: $showsServices) {
                ServicesShowcaseView()
            }
            .navigationDestination(isPresented: $showsUI) {
                UIShowcaseView()
            }
            .navigationDestination(isPresented: $showsAI) {
                AIShowcaseView()
            }
            .navigationDestination(isPresented: $showsFeatures) {
                FeaturesView(demos: demos)
            }
        }
    }
}
