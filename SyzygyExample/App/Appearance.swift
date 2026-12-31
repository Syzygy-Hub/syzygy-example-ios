import SwiftUI

/// The app's light or dark look, chosen in Settings.
nonisolated enum Appearance: String, CaseIterable, Codable, Sendable {
    case system, light, dark

    var title: String { rawValue.capitalized }

    /// `nil` follows the device.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
