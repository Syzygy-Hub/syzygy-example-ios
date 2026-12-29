import SwiftUI
import SyzygyFoundation
import SyzygyServices
import syzygy_ui_ios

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

    /// Without a token there is nothing to refresh, which is an `AuthProviderError`.
    func refreshSignedOut() async {
        auth.signOut()
        do {
            try await auth.refresh()
        } catch let error as AuthProviderError {
            text = "\(error.code.rawValue): \(error.message)"
        } catch {
            text = "Refresh failed"
        }
    }

    func readDeviceBiometrics() {
        let device: any BiometricAuthenticator = LocalBiometricAuthenticator()
        text = "Face ID or Touch ID is \(device.isAvailable() ? "ready" : "not set up") on this device"
    }

    func signOut() {
        auth.signOut()
        text = "Signed out"
    }
}

struct ServicesAuthEntry: ShowcaseItem {
    static let title = "Authentication"
    static let detail = "SyzygyAuthProvider, TokenRefreshConfig, AuthProviderError, BiometricAuthenticator and "
        + "LocalBiometricAuthenticator, with a server inside the app and a fake clock."

    @Environment(\.syzygyTheme) private var theme
    @State private var demo = AuthShowcase()

    var content: some View {
        SecondaryButton("Sign in") { Task { await demo.signIn() } }
        SecondaryButton("Load profile") { Task { await demo.loadProfile() } }
        SecondaryButton("Move clock 2 hours") { demo.advanceTwoHours() }
        SecondaryButton("Refresh while signed out") { Task { await demo.refreshSignedOut() } }
        SecondaryButton("Read this device's biometrics") { demo.readDeviceBiometrics() }
        SecondaryButton("Biometric check") { Task { await demo.unlock() } }
        SecondaryButton("Sign out") { demo.signOut() }
        ResultText(demo.text)
        Text("A biometric check is only a yes/no answer inside the app. It does not protect the stored token, "
            + "a modified app can bypass it, and the server must verify anything sensitive.")
            .font(theme.typography.footnote)
            .foregroundStyle(theme.colors.textSecondary)
    }
}
