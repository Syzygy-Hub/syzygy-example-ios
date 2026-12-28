import SwiftUI

/// One entry per public SyzygyFoundation feature. Fakes stand in for servers and hardware.
///
/// `SyzygyFoundationTesting` has no entries: it is for test targets and is not linked into the app.
struct FoundationShowcaseView: View {
    var body: some View {
        List {
            StateEntries()
            PrimitiveEntries()
            ErrorEntries()
            ContractEntries()
            ServiceEntries()
            SharedTypeEntries()
        }
        .navigationTitle("Foundation")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The shared look of one entry: title, what it does, then its control and result.
struct ShowcaseEntry<Content: View>: View {
    let title: String
    let detail: String
    @ViewBuilder let content: Content

    var body: some View {
        Section {
            Text(detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
            content
        } header: {
            Text(title)
                .textCase(nil)
        }
    }
}
