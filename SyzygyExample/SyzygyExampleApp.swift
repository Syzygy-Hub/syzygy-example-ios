import Foundation
import SwiftUI
import syzygy_ui_ios

@main
struct SyzygyExampleApp: App {
    @State private var themeSettings = ThemeSettings()

    var body: some Scene {
        WindowGroup {
            // Follows the system light/dark appearance until another choice is made on Features.
            SyzygyThemeProvider(
                theme: themeSettings.choice.theme,
                lightTheme: themeSettings.choice.lightTheme,
                darkTheme: themeSettings.choice.darkTheme
            ) { _ in
                root
                    .environment(themeSettings)
                    .preferredColorScheme(themeSettings.choice.colorScheme)
            }
        }
    }

    @ViewBuilder private var root: some View {
        #if DEBUG
        // `-showcase-foundation` opens the showcase page without signing in.
        if ProcessInfo.processInfo.arguments.contains("-showcase-foundation") {
            NavigationStack { FoundationShowcaseView() }
        } else {
            RootView()
        }
        #else
        RootView()
        #endif
    }
}
