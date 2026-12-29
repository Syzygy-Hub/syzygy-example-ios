import Observation
import SyzygyCore

/// Every screen the app can show. Add a case for each new one.
nonisolated enum AppRoute: Route, Hashable {
    /// "Home" when signed in, else "Sign in".
    case start
    case activity
    case assistant
    case settings
    case aiSettings
    case showcase
    case showcasePage(ShowcasePage)
    case showcaseEntry(ShowcasePage, title: String)

    var path: String {
        switch self {
        case .start: "start"
        case .activity: "activity"
        case .assistant: "assistant"
        case .settings: "settings"
        case .aiSettings: "settings/ai"
        case .showcase: "showcase"
        case .showcasePage(let page): "showcase/\(page.rawValue)"
        case .showcaseEntry(let page, let title): "showcase/\(page.rawValue)/\(title)"
        }
    }

    var parameters: [String: String] { [:] }
}

/// Drives the `NavigationStack` through Core's `Router`, so route guards apply to every screen.
@Observable
final class Navigator {
    /// The screens above the start screen.
    private(set) var path: [AppRoute] = []
    private let router: Router

    init(router: Router) {
        self.router = router
        router.push(AppRoute.start)
    }

    /// Shows a screen. Returns `false` when a route guard blocks it.
    @discardableResult
    func open(_ route: AppRoute) -> Bool {
        guard router.push(route) else { return false }
        path.append(route)
        return true
    }

    /// Goes back one screen. Does nothing on the start screen.
    func back() {
        guard !path.isEmpty else { return }
        router.pop()
        path.removeLast()
    }

    /// Applies a change made by the `NavigationStack`: the back button, a swipe or a link.
    func show(_ newPath: [AppRoute]) {
        let kept = zip(path, newPath).prefix { $0 == $1 }.count
        while path.count > kept {
            back()
        }
        for route in newPath.dropFirst(kept) where !open(route) {
            break
        }
    }
}
