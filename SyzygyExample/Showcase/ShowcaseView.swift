import SwiftUI
import syzygy_ui_ios

/// The parts of the showcase: a mix of features, then one page per library.
nonisolated enum ShowcasePage: String, CaseIterable, Sendable {
    case together, foundation, core, services, ui, ai

    var title: String {
        switch self {
        case .together: "Together"
        case .foundation: "Foundation"
        case .core: "Core"
        case .services: "Services"
        case .ui: "UI"
        case .ai: "AI"
        }
    }

    var systemImage: String {
        switch self {
        case .together: "square.grid.2x2"
        case .foundation: "cube"
        case .core: "cpu"
        case .services: "network"
        case .ui: "paintbrush"
        case .ai: "sparkles"
        }
    }

    @MainActor @ViewBuilder var screen: some View {
        switch self {
        case .together: TogetherView()
        case .foundation: FoundationShowcaseView()
        case .core: CoreShowcaseView()
        case .services: ServicesShowcaseView()
        case .ui: UIShowcaseView()
        case .ai: AIShowcaseView()
        }
    }
}

/// The list of showcase pages.
struct ShowcaseView: View {
    @Environment(\.syzygyTheme) private var theme
    @Environment(Navigator.self) private var navigator

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                ForEach(ShowcasePage.allCases, id: \.self) { page in
                    ListRow(title: page.title, systemImage: page.systemImage) {
                        navigator.open(.showcasePage(page))
                    }
                }
            }
            .padding(theme.spacing.md)
        }
        .navigationTitle("Showcase")
    }
}
