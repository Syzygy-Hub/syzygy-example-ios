import SwiftUI
import syzygy_ui_ios

struct UIButtonsEntry: ShowcaseItem {
    static let title = "Buttons"
    static let detail = "PrimaryButton, SecondaryButton, GhostButton, DestructiveButton, IconButton and "
        + "FloatingActionButton, enabled, disabled and loading."

    @Environment(\.syzygyTheme) private var theme
    @State private var lastTapped = "none"
    @State private var isDisabled = false
    @State private var isLoading = false

    var content: some View {
        Group {
            PrimaryButton("Primary", isLoading: isLoading) { lastTapped = "Primary" }
            SecondaryButton("Secondary") { lastTapped = "Secondary" }
            GhostButton("Ghost") { lastTapped = "Ghost" }
            DestructiveButton("Destructive") { lastTapped = "Destructive" }
            HStack(spacing: theme.spacing.lg) {
                IconButton(systemImage: "heart", accessibilityLabel: "Icon") { lastTapped = "Icon" }
                FloatingActionButton(systemName: "plus", accessibilityLabel: "Floating") { lastTapped = "Floating" }
            }
        }
        .disabled(isDisabled)
        ToggleSwitch(label: "Disabled", isOn: $isDisabled)
        ToggleSwitch(label: "Primary is loading", isOn: $isLoading)
        ResultText("Last tapped: \(lastTapped)")
    }
}
