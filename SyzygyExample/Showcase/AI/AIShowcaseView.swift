import SwiftUI
import syzygy_ui_ios

/// One entry per SyzygyAI feature added in 3.5.7. Everything runs against the library's fake
/// provider or a made-up server reply inside the app; no key is used and nothing leaves the device.
struct AIShowcaseView: View {
    @Environment(\.colorScheme) private var deviceScheme
    /// Held here because its tool call changes the theme of this whole page.
    @State private var chat = ChatShowcase()

    var body: some View {
        List {
            AIChatEntry(demo: chat)
            AIErrorEntry()
            AIMemoryEntry()
            AIConnectorsEntry()
        }
        .environment(\.colorScheme, chat.theme?.colorScheme ?? deviceScheme)
        .transformEnvironment(\.syzygyTheme) { theme in
            if let chosen = chat.theme { theme = chosen.theme }
        }
        .navigationTitle("AI")
        .navigationBarTitleDisplayMode(.inline)
        // The bar keeps the device's colours, so the title follows the chosen theme by hand.
        // (`toolbarColorScheme` here left the app looping in layout.)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("AI")
                    .font(.headline)
                    .foregroundStyle(chat.theme?.theme.colors.textPrimary ?? Color.primary)
            }
        }
    }
}
