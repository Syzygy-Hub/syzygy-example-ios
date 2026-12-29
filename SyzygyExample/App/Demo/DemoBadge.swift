import SwiftUI
import syzygy_ui_ios

/// A strip above every screen while Demo mode is on. It has its own space, so it covers nothing.
struct DemoBadge: View {
    @Environment(\.syzygyTheme) private var theme

    var body: some View {
        Badge("Demo", style: .warning)
            .padding(.vertical, theme.spacing.xxs)
            .frame(maxWidth: .infinity)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Demo mode is on")
            .accessibilityAddTraits(.isStaticText)
    }
}
