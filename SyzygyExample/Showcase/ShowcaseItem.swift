import SwiftUI
import syzygy_ui_ios

/// One entry of the showcase: a title, a line that names what it shows, then its controls and result.
protocol ShowcaseItem: View where Body == ShowcaseScreen<Content> {
    associatedtype Content: View

    static var title: String { get }
    static var detail: String { get }

    init()

    @ViewBuilder var content: Content { get }
}

extension ShowcaseItem {
    var body: ShowcaseScreen<Content> {
        ShowcaseScreen(title: Self.title, detail: Self.detail) { content }
    }
}

/// The shared look of an entry.
struct ShowcaseScreen<Content: View>: View {
    @Environment(\.syzygyTheme) private var theme
    let title: String
    let detail: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                Text(detail)
                    .font(theme.typography.subheadline)
                    .foregroundStyle(theme.colors.textSecondary)
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(theme.spacing.md)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// What a control led to.
struct ResultText: View {
    @Environment(\.syzygyTheme) private var theme
    private let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(theme.typography.body)
            .foregroundStyle(theme.colors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(theme.spacing.sm)
            .background(theme.colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
    }
}
