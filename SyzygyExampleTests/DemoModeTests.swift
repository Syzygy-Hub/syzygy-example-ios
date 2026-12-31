import Foundation
import SyzygyCore
import SyzygyFoundation
import SyzygyServices
import Testing
@testable import SyzygyExample

@MainActor
struct DemoModeTests {

    @Test func isOnAtTheFirstStart() async throws {
        let app = try await TestApp()
        let runtime = await app.launch()
        #expect(runtime.running?.mode == .demo)
        #expect(!runtime.isSignedIn)
    }

    @Test func anUnreadableValueMeansOn() async throws {
        let app = try await TestApp()
        try await app.settings.set("maybe", for: StorageKey<String>(identifier: "demo_mode"))
        #expect(await app.launch().running?.mode == .demo)
    }

    @Test(arguments: [true, false])
    func theValueSurvivesARestart(isOn: Bool) async throws {
        let app = try await TestApp(demoMode: !isOn)
        await app.launch().setDemoMode(isOn)
        #expect((await app.launch().running?.mode == .demo) == isOn)
    }

    @Test func theDemoAccountButtonFillsInWhatSignsIn() async throws {
        let runtime = try await TestApp().launch()
        let model = LoginViewModel(repository: try #require(runtime.session).repository)
        #expect(!model.isFormValid)

        model.fillInDemoAccount()
        #expect([model.email, model.password] == ["demo@syzygy.dev", "demo1234"])
        await model.login()

        #expect(model.error == nil)
        #expect(await eventually { runtime.isSignedIn })
    }

    @Test func aWrongPasswordIsRefused() async throws {
        let runtime = try await TestApp().launch()
        await #expect(throws: AuthError.invalidCredentials) {
            try await runtime.signIn(password: "wrong")
        }
        #expect(!runtime.isSignedIn)
    }

    @Test func theDemoSessionSurvivesARestart() async throws {
        let app = try await TestApp()
        try await app.launch().signIn()

        let second = await app.launch()
        let home = try #require(second.session?.user).home
        home.start()
        await home.wait()

        #expect(home.greeting == "Hello, Demo User")
    }

    /// A real address is set and a real server is ready to record; Demo mode must not touch it.
    @Test func noRequestLeavesTheDemoBackend() async throws {
        let app = try await TestApp(config: liveConfig)
        let runtime = await app.launch()
        try await runtime.signIn()
        let user = try #require(runtime.session?.user)
        user.home.start()
        user.activity.start()
        await user.home.wait()
        await user.activity.wait()
        let container = try #require(runtime.running).container
        try await container.resolve(SyzygyAuthProvider.self).refresh()
        let client = try await container.resolve(AuthenticatedNetworkClient.self)
        let other = try await client.execute(NetworkRequest(url: "https://api.example.test/me", method: .get))
        await runtime.session?.signOut()

        #expect(user.home.profile.value?.name == "Demo User")
        #expect(other.statusCode == 404)
        #expect(app.server.requests.isEmpty)
    }

    @Test func turningOffClearsTheDemoSessionBeforeAnythingElse() async throws {
        let app = try await TestApp()
        let runtime = await app.launch()
        try await runtime.signIn()
        #expect(await app.token(in: app.demoStorage) != nil)
        let oldSession = runtime.session

        await runtime.setDemoMode(false)

        #expect(oldSession?.user == nil)
        #expect(runtime.running?.mode == .live(baseURL: try #require(URL(string: liveConfig.apiBaseURL))))
        #expect(!runtime.isSignedIn)
        #expect(await app.token(in: app.demoStorage) == nil)
        // When the new dependencies are built, the token is gone and the value is saved.
        let last = try #require(app.builds.last)
        #expect(app.builds.count == 2)
        #expect(!last.demoMode && !last.saved && !last.hasDemoToken)
        #expect(app.server.requests.isEmpty)
    }

    @Test func aFailedSaveKeepsDemoModeOnButSignsOut() async throws {
        let app = try await TestApp()
        app.preferences = AppPreferences(storage: BrokenStorage())
        let runtime = await app.launch()
        try await runtime.signIn()

        await runtime.setDemoMode(false)

        #expect(runtime.switchFailed)
        #expect(runtime.running?.mode == .demo)
        #expect(!runtime.isSignedIn)
        #expect(await app.token(in: app.demoStorage) == nil)
    }

    @Test func aFailedSaveKeepsDemoModeOffAndTheRealSession() async throws {
        let app = try await TestApp(demoMode: false, server: ScriptedServer(["/auth/login": .tokens()]))
        app.preferences = AppPreferences(storage: OffThenBrokenStorage())
        let runtime = await app.launch()
        try await runtime.signIn()

        await runtime.setDemoMode(true)

        #expect(runtime.switchFailed)
        #expect(runtime.running?.mode == .live(baseURL: try #require(URL(string: liveConfig.apiBaseURL))))
        #expect(runtime.isSignedIn)
    }

    @Test func aRealSessionIsKeptWhileDemoModeIsOn() async throws {
        let app = try await TestApp(demoMode: false, server: ScriptedServer(["/auth/login": .tokens()]))
        let runtime = await app.launch()
        try await runtime.signIn(email: "a@b.co", password: "secret")

        await runtime.setDemoMode(true)
        #expect(!runtime.isSignedIn)
        #expect(await app.token(in: app.realStorage)?.accessToken == "a1")
        let sent = app.server.requests.count
        try await runtime.signIn()

        await runtime.setDemoMode(false)
        #expect(runtime.isSignedIn)
        #expect(app.server.requests.count == sent)
        #expect(await app.token(in: app.realStorage)?.accessToken == "a1")
    }

    @Test func withoutAnAddressSignInIsRefused() async throws {
        let app = try await TestApp(config: unconfigured)
        let runtime = await app.launch()
        await runtime.setDemoMode(false)

        #expect(runtime.running?.mode == .unconfigured)
        let model = LoginViewModel(repository: try #require(runtime.session).repository)
        #expect(model.error?.errorDescription == "API base URL not configured")
        model.email = DemoBackend.email
        model.password = DemoBackend.password
        await model.login()

        #expect(model.error == .notConfigured)
        #expect(!runtime.isSignedIn)
        #expect(app.server.requests.isEmpty)
    }

    @Test func aRealServerDecidesAboutTheDemoAccount() async throws {
        let app = try await TestApp(demoMode: false, server: ScriptedServer(["/auth/login": .status(401)]))
        let runtime = await app.launch()
        await #expect(throws: AuthError.invalidCredentials) { try await runtime.signIn() }
    }

    @Test func turningOnRemovesALeftoverDemoSession() async throws {
        let app = try await TestApp()
        try await app.launch().signIn()
        let leftover = try #require(await app.token(in: app.demoStorage))
        let runtime = await app.launch()
        await runtime.setDemoMode(false)
        try await app.demoStorage.set(leftover, for: StorageKey(identifier: SyzygyAuthProvider.tokenStorageIdentifier))

        await runtime.setDemoMode(true)

        #expect(!runtime.isSignedIn)
        #expect(await app.token(in: app.demoStorage) == nil)
        #expect(await app.preferences.demoMode())
    }

    @Test(.enabled("The Keychain needs a signed build") { await keychainIsAvailable() })
    func demoAndRealTokensUseSeparateKeychainItems() async throws {
        let key = StorageKey<String>(identifier: "test-\(UUID().uuidString)")
        var stores: [any StorageProvider] = []
        for demoMode in [true, false] {
            let container = await AppDependencies.makeContainer(options: AppDependencies.Options(demoMode: demoMode))
            stores.append(try await container.resolve((any StorageProvider).self))
        }
        try await stores[0].set("demo", for: key)
        #expect(try await stores[1].get(key) == nil)
        try await stores[0].remove(key)
    }

    @Test(arguments: Appearance.allCases)
    func appearanceSurvivesARestart(choice: Appearance) async throws {
        let app = try await TestApp()
        let runtime = await app.launch()
        #expect(runtime.appearance == .system)

        runtime.setAppearance(.light)
        runtime.setAppearance(choice)
        await runtime.waitForSave()

        #expect(await app.launch().appearance == choice)
    }
}

/// Demo mode is saved as off, and nothing more can be saved.
nonisolated private struct OffThenBrokenStorage: StorageProvider {
    private let broken = BrokenStorage()

    func get<T: Codable & Sendable>(_ key: StorageKey<T>) async throws -> T? { false as? T ?? key.defaultValue }
    func set<T: Codable & Sendable>(_ value: T, for key: StorageKey<T>) async throws {
        try await broken.set(value, for: key)
    }
    func remove<T: Codable & Sendable>(_ key: StorageKey<T>) async throws { try await broken.remove(key) }
    func clear() async throws { try await broken.clear() }
}
