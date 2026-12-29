import SwiftUI
import SyzygyCore
import syzygy_ui_ios

private nonisolated struct ShowcaseRoute: Route {
    let path: String
    var parameters: [String: String] = [:]
}

private nonisolated final class SignInGuard: RouteGuard, @unchecked Sendable {
    private let lock = NSLock()
    private var signedIn = true

    var isSignedIn: Bool {
        get { lock.withLock { signedIn } }
        set { lock.withLock { signedIn = newValue } }
    }

    func canNavigate(to route: any Route) -> Bool { isSignedIn || route.path == "/login" }
}

struct CoreNavigationEntry: ShowcaseItem {
    static let title = "Navigation and deep links"
    static let detail = "Router, Route, RouteGuard and DeepLinkParser: a stack that guards can block, "
        + "and links turned into routes."

    @State private var router = Router()
    @State private var signInGuard = SignInGuard()
    @State private var isSignedIn = true
    @State private var text = "Empty stack"
    @State private var link = "myapp://app/user/42?ref=mail"

    var content: some View {
        SecondaryButton("Push a page") { show(router.push(ShowcaseRoute(path: "/page\(router.stackDepth + 1)"))) }
        SecondaryButton("Replace with /login") { show(router.replace(with: ShowcaseRoute(path: "/login"))) }
        SecondaryButton("Pop") {
            router.pop()
            show(true)
        }
        SecondaryButton("Pop to root") {
            router.popToRoot()
            show(true)
        }
        ToggleSwitch(label: "Signed in (a guard blocks pages without it)", isOn: $isSignedIn)
            .onChange(of: isSignedIn) { signInGuard.isSignedIn = isSignedIn }
        ResultText(text)
            .onAppear {
                // A guard is added once: the router keeps every one it is given.
                if router.stackDepth == 0 { router.addGuard(signInGuard) }
            }
        DividerLine()
        TextInput(label: "Link", text: $link)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        SecondaryButton("Open the link") { open() }
    }

    private func show(_ allowed: Bool) {
        let current = router.currentRoute?.path ?? "none"
        text = "\(allowed ? "" : "Blocked. ")Top: \(current), depth: \(router.stackDepth)"
    }

    private func open() {
        var parser = DeepLinkParser(ignoredHosts: ["app"])
        parser.register(pattern: "/user/:id") { ShowcaseRoute(path: "/user/\($0["id"] ?? "")", parameters: $0) }
        guard let route = parser.parse(link) else {
            text = "No route matches the link"
            return
        }
        show(router.push(route))
    }
}
