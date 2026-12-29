import SwiftUI
import syzygy_ui_ios

struct UILayoutEntry: ShowcaseItem {
    static let title = "Layout"
    static let detail = "AdaptiveStack, FlowLayout, LabeledDivider, StickyHeader, KeyboardAvoidingScrollView and "
        + "SafeAreaWrapper."

    @Environment(\.syzygyTheme) private var theme
    @State private var count = 4
    @State private var isNarrow = true
    @State private var text = ""

    var content: some View {
        SecondaryButton("Add a box") { count = count == 12 ? 1 : count + 1 }
        ResultText("Boxes: \(count), AdaptiveStack: \(isNarrow ? "below" : "above") its breakpoint")
        LabeledDivider("FlowLayout wraps")
        FlowLayout {
            ForEach(1...count, id: \.self) { box("Box \($0)") }
        }
        LabeledDivider("AdaptiveStack", alignment: .leading)
        ToggleSwitch(label: "Narrower than the breakpoint", isOn: $isNarrow)
        AdaptiveStack(breakpoint: isNarrow ? 2000 : 1) {
            box("First")
            box("Second")
        }
        .frame(height: 100)
        LabeledDivider("StickyHeader stays on top", alignment: .trailing)
        StickyHeader {
            Text("Header")
                .font(theme.typography.headline)
                .foregroundStyle(theme.colors.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(theme.colors.surface)
        } content: {
            ForEach(1...10, id: \.self) { ListRow(title: "Row \($0)") }
        }
        .frame(height: 180)
        LabeledDivider("KeyboardAvoidingScrollView")
        KeyboardAvoidingScrollView {
            TextInput(label: "Stays above the keyboard", text: $text)
        }
        .frame(height: 100)
        LabeledDivider("SafeAreaWrapper")
        SafeAreaWrapper(edges: [.leading, .trailing]) {
            Text("Keeps clear of the sides only")
                .foregroundStyle(theme.colors.textPrimary)
        }
        .frame(height: 60)
    }

    private func box(_ name: String) -> some View {
        Text(name)
            .font(theme.typography.footnote)
            .foregroundStyle(theme.colors.textPrimary)
            .padding(theme.spacing.sm)
            .background(theme.colors.primaryMuted)
            .clipShape(RoundedRectangle(cornerRadius: theme.radius.sm))
    }
}
