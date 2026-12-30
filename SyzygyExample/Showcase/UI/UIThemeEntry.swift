import SwiftUI
import syzygy_ui_ios

struct UIThemeEntry: ShowcaseItem {
    static let title = "Theme and tokens"
    static let detail = "SyzygyTheme with its colours, typography, spacing, radius, elevation, animation and strings, "
        + "in light, dark, high contrast and a custom theme. Only the panel changes."

    private enum Choice: String, CaseIterable {
        case light = "Light", dark = "Dark", contrast = "High contrast", custom = "Custom"

        var theme: SyzygyTheme {
            switch self {
            case .light: .light
            case .dark: .dark
            case .contrast: .highContrast
            case .custom: Self.customTheme
            }
        }

        /// Every part of a theme can be replaced on its own.
        private static var customTheme: SyzygyTheme {
            var colors = SyzygyColors.light
            colors.primary = .teal
            var strings = SyzygyStrings.default
            strings.retry = "Once more"
            return SyzygyTheme.light.with(
                colors: colors,
                radius: SyzygyRadius(xs: 4, sm: 8, md: 16, lg: 24, xl: 32, full: 9999),
                typography: SyzygyTypography.highContrast,
                spacing: SyzygySpacing(xxs: 4, xs: 8, sm: 12, md: 20, lg: 28, xl: 36, xxl: 52, xxxl: 68),
                elevation: SyzygyElevation(none: 0, sm: 8, md: 16, lg: 24),
                animation: SyzygyAnimation(duration: SyzygyAnimationDuration(fast: 0.3, normal: 0.6, slow: 1)),
                strings: strings
            )
        }
    }

    @State private var choice = Choice.light

    var content: some View {
        ChoicePicker("Theme", options: Choice.allCases, selection: $choice) { $0.rawValue }
        ResultText("Theme: \(choice.rawValue), library \(SyzygyUI.version)")
        ThemePanel()
            .syzygyTheme(choice.theme)
            .environment(\.colorScheme, choice == .dark ? .dark : .light)
        TokenList()
    }
}

private struct ThemePanel: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var isWide = false

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            Text("Title").font(theme.typography.title)
            Text("Body text").font(theme.typography.body)
            Text("Caption").font(theme.typography.caption).foregroundStyle(theme.colors.textSecondary)
            HStack(spacing: theme.spacing.sm) {
                ForEach(Array([
                    theme.colors.primary, theme.colors.success, theme.colors.warning, theme.colors.destructive
                ].enumerated()), id: \.0) { ColorSwatch(color: $0.1) }
            }
            SecondaryButton("Animate") {
                withAnimation(theme.animation.spring(theme.animation.duration.slow)) { isWide.toggle() }
            }
            RoundedRectangle(cornerRadius: theme.radius.md)
                .fill(theme.colors.primaryMuted)
                .frame(width: isWide ? 240 : 80, height: 44)
                .themedElevation(theme.elevation.md)
            Text("The word for retry: \(theme.strings.retry)")
        }
        .foregroundStyle(theme.colors.textPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(theme.spacing.md)
        .background(theme.colors.background)
        .clipShape(RoundedRectangle(cornerRadius: theme.radius.lg))
    }
}

/// The fixed token values, for use outside a theme.
private struct TokenList: View {
    private let duration = UIAnimation.Duration.normal

    var body: some View {
        VStack(alignment: .leading, spacing: UISpacing.sm) {
            Text("Fixed tokens")
                .font(UIFontToken.headline)
            Label("UIIconSize", systemImage: "star.fill")
                .font(.system(size: UIIconSize.lg))
                .foregroundStyle(UIColorToken.primary)
            Text("UIOpacity: secondary")
                .opacity(UIOpacity.secondary)
            Text("UIBorderWidth, UIRadius and UIElevation")
                .padding(UISpacing.md)
                .background(UIColorToken.surface)
                .clipShape(RoundedRectangle(cornerRadius: UIRadius.md))
                .overlay(
                    RoundedRectangle(cornerRadius: UIRadius.md)
                        .stroke(UIColorToken.border, lineWidth: UIBorderWidth.thick)
                )
                .elevation(UIElevation.md)
            Text("UIAnimation: \(duration, specifier: "%.1f") s")
        }
        .font(UIFontToken.body)
        .foregroundStyle(UIColorToken.textPrimary)
    }
}
