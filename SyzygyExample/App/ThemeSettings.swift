import Observation
import SwiftUI
import syzygy_ui_ios

/// The themes offered on the Features screen.
nonisolated enum ThemeChoice: String, CaseIterable, Sendable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"
    /// A custom light and dark pair that follows the system.
    case ocean = "Ocean"

    var theme: SyzygyTheme {
        switch self {
        case .system, .ocean: .default
        case .light: .light
        case .dark: .dark
        }
    }

    var lightTheme: SyzygyTheme {
        guard self == .ocean else { return .light }
        var colors = SyzygyColors.light
        colors.primary = Color(red: 0.0, green: 0.42, blue: 0.51)
        colors.onPrimary = .white
        colors.background = Color(red: 0.92, green: 0.97, blue: 0.98)
        return SyzygyTheme.light.with(colors: colors)
    }

    var darkTheme: SyzygyTheme {
        guard self == .ocean else { return .dark }
        var colors = SyzygyColors.dark
        colors.primary = Color(red: 0.36, green: 0.84, blue: 0.90)
        colors.onPrimary = .black
        colors.background = Color(red: 0.02, green: 0.11, blue: 0.15)
        colors.surface = Color(red: 0.05, green: 0.18, blue: 0.23)
        return SyzygyTheme.dark.with(colors: colors)
    }

    /// For the system bars and controls. `nil` follows the device.
    var colorScheme: ColorScheme? {
        switch self {
        case .system, .ocean: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

/// The current choice. It lasts until the app is closed.
@Observable
final class ThemeSettings {
    var choice = ThemeChoice.system
}
