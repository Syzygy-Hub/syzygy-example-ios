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
                RootView()
                    .environment(themeSettings)
                    .preferredColorScheme(themeSettings.choice.colorScheme)
            }
        }
    }
}
