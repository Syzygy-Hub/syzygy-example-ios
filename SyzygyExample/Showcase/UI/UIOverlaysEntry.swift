import SwiftUI
import syzygy_ui_ios

struct UIOverlaysEntry: ShowcaseItem {
    static let title = "Overlays"
    static let detail = "ModalDialog, BottomSheet, ActionSheetAction, and the confirm dialog, popover and tooltip "
        + "modifiers. Each closes with a button, a tap outside or a swipe."

    private enum Overlay: String {
        case dialog = "Dialog", own = "Dialog in a cover", confirm = "Confirm", sheet = "Bottom sheet",
             actions = "Action sheet", popover = "Popover"
    }

    @Environment(\.syzygyTheme) private var theme
    @State private var open: Overlay?
    @State private var result = "Nothing opened yet"

    var content: some View {
        opener(.dialog)
            .modal(isPresented: isOpen(.dialog)) { panel("ModalDialog") }
        opener(.own)
            .fullScreenCover(isPresented: isOpen(.own)) {
                ModalDialog(onDismissBackground: { open = nil }, content: { panel("ModalDialog in your own cover") })
                    .presentationBackground(.clear)
            }
        opener(.confirm)
            .confirmDialog(
                isPresented: isOpen(.confirm), title: "Delete the draft?", message: "This is only a demo.",
                confirmLabel: "Delete", isDestructive: true
            ) { result = "Confirm dialog: confirmed" }
        opener(.sheet)
            .bottomSheet(isPresented: isOpen(.sheet)) { panel("BottomSheet") }
        opener(.actions)
            .actionSheet(isPresented: isOpen(.actions), actions: [
                ActionSheetAction(label: "Share") { result = "Action sheet: share" },
                ActionSheetAction(label: "Delete", isDestructive: true) { result = "Action sheet: delete" }
            ])
        opener(.popover)
            .styledPopover(isPresented: isOpen(.popover)) { panel("Popover") }
        Text("Touch and hold me for a tooltip")
            .foregroundStyle(theme.colors.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .tooltip("Tooltip: a short hint")
        BottomSheet {
            Text("BottomSheet placed in a page")
                .foregroundStyle(theme.colors.textPrimary)
                .padding(.bottom, theme.spacing.md)
        }
        ResultText(result)
    }

    private func opener(_ overlay: Overlay) -> some View {
        SecondaryButton(overlay.rawValue) {
            result = "\(overlay.rawValue): opened"
            open = overlay
        }
    }

    private func isOpen(_ overlay: Overlay) -> Binding<Bool> {
        Binding(get: { open == overlay }, set: { open = $0 ? overlay : nil })
    }

    private func panel(_ name: String) -> some View {
        VStack(spacing: theme.spacing.md) {
            Text(name)
                .font(theme.typography.headline)
                .foregroundStyle(theme.colors.textPrimary)
            PrimaryButton("Close") { open = nil }
        }
        .padding(theme.spacing.md)
    }
}
