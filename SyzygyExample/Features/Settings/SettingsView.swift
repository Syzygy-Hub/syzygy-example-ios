import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

struct SettingsView: View {
    @Environment(\.syzygyTheme) private var theme
    @Environment(AppRuntime.self) private var app
    @Environment(Navigator.self) private var navigator
    let running: RunningApp
    @State private var isAskingToTurnOff = false

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                ToggleSwitch(label: "Demo mode", isOn: demoMode)
                    .padding(.horizontal, theme.spacing.md)
                SectionHeader("Appearance")
                SegmentedControl(options: Appearance.allCases, selection: appearance) { $0.title }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Appearance")
                ListRow(
                    title: "AI Settings", subtitle: running.assistant.choice.label, systemImage: "sparkles"
                ) {
                    navigator.open(.aiSettings)
                }
                SectionHeader("About")
                ListRow(title: "Version", subtitle: version, systemImage: "info.circle")
                ListRow(title: "Environment", subtitle: running.environment.rawValue.capitalized, systemImage: "hammer")
                ListRow(title: "Server", subtitle: running.mode.serverName, systemImage: "network")
                if running.session.user != nil {
                    DestructiveButton("Sign out") {
                        Task { await running.session.signOut() }
                    }
                    .padding(.top, theme.spacing.lg)
                }
            }
            .padding(theme.spacing.md)
        }
        .navigationTitle("Settings")
        .confirmDialog(
            isPresented: $isAskingToTurnOff,
            title: "Turn off Demo mode?",
            message: "You will be signed out and the demo data is cleared.",
            confirmLabel: "Turn off",
            cancelLabel: "Cancel",
            isDestructive: true
        ) {
            Task { await app.setDemoMode(false) }
        }
    }

    /// Turning it on happens at once; turning it off asks first.
    private var demoMode: Binding<Bool> {
        Binding(
            get: { running.mode == .demo },
            set: { isOn in
                if isOn {
                    Task { await app.setDemoMode(true) }
                } else {
                    isAskingToTurnOff = true
                }
            }
        )
    }

    private var appearance: Binding<Appearance> {
        Binding(get: { app.appearance }, set: { app.setAppearance($0) })
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}
