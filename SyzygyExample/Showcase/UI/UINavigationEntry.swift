import SwiftUI
import syzygy_ui_ios

struct UINavigationEntry: ShowcaseItem {
    static let title = "Navigation"
    static let detail = "AppBar, BackButton, TabBar, FloatingTabBar, TabBarItem, Breadcrumbs, StepIndicator and "
        + "SideMenu."

    @Environment(\.syzygyTheme) private var theme
    @State private var tab = "home"
    @State private var step = 0
    @State private var isMenuOpen = false
    @State private var isPanelMenuOpen = false
    @State private var lastTapped = "none"

    private let tabs = [
        TabBarItem(tag: "home", systemImage: "house", label: "Home"),
        TabBarItem(tag: "search", systemImage: "magnifyingglass", label: "Search"),
        TabBarItem(tag: "profile", systemImage: "person", label: "Profile")
    ]
    private let steps = ["Cart", "Address", "Payment"]

    var content: some View {
        SecondaryButton("Next step") { step = (step + 1) % steps.count }
        StepIndicator(steps: steps, currentStep: step)
        AppBar(title: "AppBar") {
            BackButton { lastTapped = "Back" }
        } trailing: {
            IconButton(systemImage: "line.3.horizontal", accessibilityLabel: "Open the menu") { isMenuOpen = true }
        }
        Breadcrumbs(items: ["Shop", "Shoes", "Trainers"].map { name in
            Breadcrumbs.Item(label: name) { lastTapped = name }
        })
        TabBar(items: tabs, selection: $tab)
        FloatingTabBar(items: tabs, selection: $tab)
        SecondaryButton("Open the side menu") { isMenuOpen = true }
            .sideMenu(isOpen: $isMenuOpen) { menu { isMenuOpen = false } }
        ToggleSwitch(label: "SideMenu inside a panel", isOn: $isPanelMenuOpen)
        SideMenu(isOpen: $isPanelMenuOpen, width: 200) { menu { isPanelMenuOpen = false } }
            .frame(height: 140)
            .background(theme.colors.surface)
            .clipped()
        ResultText("Step: \(steps[step]), tab: \(tab), last tapped: \(lastTapped)")
    }

    private func menu(close: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            Text("SideMenu")
                .font(theme.typography.headline)
                .foregroundStyle(theme.colors.textPrimary)
            ListRow(title: "Choose this") {
                lastTapped = "Side menu"
                close()
            }
        }
        .padding(theme.spacing.md)
    }
}
