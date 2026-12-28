import SwiftUI
import SyzygyCore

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

struct CoreNavigationEntries: View {
    var body: some View {
        RouterEntry()
        DeepLinkEntry()
    }
}

private struct RouterEntry: View {
    @State private var router = Router()
    @State private var signInGuard = SignInGuard()
    @State private var isSignedIn = true
    @State private var text = "Empty stack"

    var body: some View {
        ShowcaseEntry(title: "Router / Route / RouteGuard", detail: "A navigation stack that guards can block.") {
            Toggle("Signed in", isOn: $isSignedIn)
                .onChange(of: isSignedIn) { signInGuard.isSignedIn = isSignedIn }
            Button("Push /page") { show(router.push(ShowcaseRoute(path: "/page\(router.stackDepth + 1)"))) }
            Button("Replace with /login") { show(router.replace(with: ShowcaseRoute(path: "/login"))) }
            Button("Pop") {
                router.pop()
                show(true)
            }
            Button("Pop to root") {
                router.popToRoot()
                show(true)
            }
            Text(text)
        }
        .onAppear {
            // A guard is added once: the router keeps every one it is given.
            if router.stackDepth == 0 { router.addGuard(signInGuard) }
        }
    }

    private func show(_ allowed: Bool) {
        let current = router.currentRoute?.path ?? "none"
        text = "\(allowed ? "" : "Blocked. ")Top: \(current), depth: \(router.stackDepth)"
    }
}

private struct DeepLinkEntry: View {
    @State private var link = "myapp://app/user/42?ref=mail"

    private var result: String {
        var parser = DeepLinkParser(ignoredHosts: ["app"])
        parser.register(pattern: "/user/:id") { ShowcaseRoute(path: "/user", parameters: $0) }
        guard let route = parser.parse(link) else { return "No match" }
        return "\(route.path), id: \(route.parameters["id"] ?? "")"
    }

    var body: some View {
        ShowcaseEntry(title: "DeepLinkParser", detail: "Turns a URL into a route, here using /user/:id.") {
            TextField("Link", text: $link)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Text(result)
        }
    }
}
