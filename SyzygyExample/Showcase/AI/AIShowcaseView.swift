import SwiftUI

/// One entry per SyzygyAI feature added in 3.5.7. Everything runs against the library's fake
/// provider or a made-up server reply inside the app; no key is used and nothing leaves the device.
struct AIShowcaseView: View {
    var body: some View {
        List {
            AIChatEntry()
            AIErrorEntry()
            AIMemoryEntry()
            AIConnectorsEntry()
        }
        .navigationTitle("AI")
        .navigationBarTitleDisplayMode(.inline)
    }
}
