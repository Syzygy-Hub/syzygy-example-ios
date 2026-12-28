import SwiftUI
import SyzygyFoundation
import SyzygyServices

/// Says yes without showing a prompt.
nonisolated struct ShowcaseBiometrics: BiometricAuthenticator {
    func isAvailable() -> Bool { true }
    func authenticate(reason: String) async -> Bool { true }
}

/// Its own auth provider with in-memory storage, so the app's real session is never touched.
@Observable
final class AuthShowcase {
    private(set) var text = "Signed out"

    private let server: DemoServer
    private let clock = ShowcaseClock()
    private let auth: SyzygyAuthProvider
    private let api: AuthenticatedNetworkClient

    init(server: DemoServer = DemoServer()) {
        self.server = server
        let base = URLSessionNetworkClient(session: server.makeSession(), maxRetries: 0)
        auth = SyzygyAuthProvider(
            storage: DemoStorage(),
            refreshConfig: TokenRefreshConfig(endpoint: server.url("/auth/refresh")),
            networkClient: base,
            biometricAuthenticator: ShowcaseBiometrics(),
            timeProvider: clock
        )
        api = AuthenticatedNetworkClient(base: base, auth: auth, allowedHosts: [server.host])
    }

    func signIn() async {
        auth.authenticate(token: AuthToken(accessToken: "first", refreshToken: "refresh"))
        do {
            try await auth.refresh()
            text = "Signed in. Token valid for 1 hour of the fake clock."
        } catch {
            text = "Sign-in failed"
        }
    }

    func loadProfile() async {
        guard auth.state.token != nil else {
            text = "Sign in first"
            return
        }
        let request = NetworkRequest(url: server.url("/profile"), method: .get)
        let succeeded = (try? await api.execute(request))?.isSuccess == true
        text = "Profile \(succeeded ? "loaded" : "failed"). Tokens issued: \(server.refreshCount)"
    }

    func advanceTwoHours() {
        clock.advance(seconds: 7200)
        text = "Fake clock moved 2 hours"
    }

    func unlock() async {
        let passed = await auth.authenticateWithBiometric(reason: "Unlock the demo")
        text = passed ? "Biometric check passed (fake)" : "Biometric check failed"
    }

    func signOut() {
        auth.signOut()
        text = "Signed out"
    }
}

struct ServicesAuthEntry: View {
    @State private var demo = AuthShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Auth: SyzygyAuthProvider / AuthenticatedNetworkClient",
            detail: "Sign-in, token refresh and biometrics, with a demo server, a fake clock and fake biometrics."
        ) {
            Button("Sign in") { Task { await demo.signIn() } }
            Button("Load profile") { Task { await demo.loadProfile() } }
            Button("Move clock 2 hours") { demo.advanceTwoHours() }
            Button("Biometric check") { Task { await demo.unlock() } }
            Button("Sign out") { demo.signOut() }
            Text(demo.text)
            Text("A biometric check is only a yes/no answer inside the app. It does not protect the stored token, "
                + "a modified app can bypass it, and the server must verify anything sensitive.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
