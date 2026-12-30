import Foundation
import SyzygyCore
import SyzygyFoundation
import SyzygyServices
import Testing
@testable import SyzygyExample

/// Signing in to a real server, with Demo mode off.
@MainActor
struct AuthTests {

    @Test func successSignsIn() async throws {
        let server = ScriptedServer(["/auth/login": .tokens()])
        let app = try await TestApp(demoMode: false, server: server)
        let runtime = await app.launch()
        #expect(!runtime.isSignedIn)

        try await runtime.signIn(email: "a@b.co", password: "secret")

        #expect(runtime.isSignedIn)
        #expect(await app.token(in: app.realStorage)?.accessToken == "a1")
        let request = try #require(server.requests.first)
        #expect(request.url == "https://api.example.test/auth/login")
        let body = try JSONDecoder().decode([String: String].self, from: try #require(request.body))
        #expect(body == ["email": "a@b.co", "password": "secret"])
    }

    @Test(arguments: [
        (ScriptedServer.Reply.status(401), AuthError.invalidCredentials),
        (.status(500), .server),
        (.offline, .offline)
    ])
    func failuresAreReported(reply: ScriptedServer.Reply, expected: AuthError) async throws {
        let app = try await TestApp(demoMode: false, server: ScriptedServer(["/auth/login": reply]))
        let runtime = await app.launch()
        let model = LoginViewModel(repository: try #require(runtime.session).repository)
        model.email = " a@b.co "
        model.password = "nope"

        await model.login()

        #expect(model.error == expected)
        #expect(!model.isLoading)
        #expect(!runtime.isSignedIn)
    }

    @Test func sessionIsRestoredAtLaunch() async throws {
        let app = try await TestApp(demoMode: false, server: ScriptedServer(["/auth/login": .tokens()]))
        try await app.launch().signIn()

        #expect(await app.launch().isSignedIn)
    }

    @Test func rejectedRefreshAtLaunchSignsOut() async throws {
        let server = ScriptedServer(["/auth/login": .tokens(expiresIn: -60), "/auth/refresh": .status(401)])
        let app = try await TestApp(demoMode: false, server: server)
        try await app.launch().signIn()

        let second = await app.launch()

        #expect(await eventually { !second.isSignedIn })
    }

    @Test func rejectedRefreshDuringARequestSignsOut() async throws {
        let server = ScriptedServer([
            "/auth/login": .tokens(), "/auth/refresh": .status(401), "/me": .status(401)
        ])
        let runtime = try await TestApp(demoMode: false, server: server).launch()
        try await runtime.signIn()
        let home = try #require(runtime.session?.user).home

        home.start()
        await home.wait()

        #expect(await eventually { !runtime.isSignedIn })
        #expect(home.profile.error?.code == .unauthenticated)
        let sent = server.requests.first { $0.url.hasSuffix("/me") }
        #expect(sent?.headers["Authorization"] == "Bearer a1")
    }

    @Test(arguments: [ScriptedServer.Reply.offline, .status(500), .status(503)])
    func unrejectedRefreshFailureKeepsTheSession(reply: ScriptedServer.Reply) async throws {
        let server = ScriptedServer(["/auth/login": .tokens(expiresIn: -60), "/auth/refresh": reply])
        let app = try await TestApp(demoMode: false, server: server)
        try await app.launch().signIn()

        let second = await app.launch()
        let provider = try #require(try await second.running?.container.resolve(SyzygyAuthProvider.self))
        await #expect(throws: NetworkServiceError.self) { try await provider.refresh() }

        #expect(second.isSignedIn)
        #expect(await app.token(in: app.realStorage) != nil)
    }

    @Test(arguments: [ScriptedServer.Reply.offline, .status(500)])
    func signOutWorksWithoutTheServer(reply: ScriptedServer.Reply) async throws {
        let server = ScriptedServer(["/auth/login": .tokens(), "/auth/logout": reply])
        let app = try await TestApp(demoMode: false, server: server)
        let runtime = await app.launch()
        try await runtime.signIn()

        await runtime.session?.signOut()

        #expect(!runtime.isSignedIn)
        #expect(await app.token(in: app.realStorage) == nil)
        #expect(server.requests.last?.headers["Authorization"] == "Bearer a1")
    }

    @Test func signOutOverHTTPDoesNotSendTheToken() async throws {
        let server = ScriptedServer(["/auth/login": .tokens(), "/auth/logout": .status(200)])
        let config = AppConfig(environment: .debug, apiBaseURL: "http://localhost:8080")
        let runtime = try await TestApp(config: config, demoMode: false, server: server).launch()
        try await runtime.signIn()

        await runtime.session?.signOut()

        let request = try #require(server.requests.last)
        #expect(request.url == "http://localhost:8080/auth/logout")
        #expect(request.headers.isEmpty)
    }

    @Test func anHTTPServerElsewhereIsNeverContacted() async throws {
        let server = ScriptedServer(["/auth/login": .tokens()])
        let config = AppConfig(environment: .debug, apiBaseURL: "http://api.example.test")
        let runtime = try await TestApp(config: config, demoMode: false, server: server).launch()
        let session = try #require(runtime.session)

        await #expect(throws: AuthError.notConfigured) {
            try await session.repository.login(email: "a@b.co", password: "secret")
        }
        await session.signOut()

        #expect(server.requests.isEmpty)
    }

    @Test func signOutClearsTheUserAndReturnsToTheFirstScreen() async throws {
        let app = try await TestApp()
        let runtime = await app.launch()
        try await runtime.signIn()
        let first = try #require(runtime.session?.user)
        first.activity.start()
        await first.activity.wait()
        runtime.running?.navigator.open(.showcase)
        runtime.running?.navigator.open(.showcasePage(.services))
        runtime.setAppearance(.dark)
        let note = StorageKey<String>(identifier: "showcase.note")
        try await ShowcaseStorage.settings.set("mine", for: note)

        await runtime.session?.signOut()

        #expect(runtime.session?.user == nil)
        #expect(runtime.running?.navigator.path == [])
        #expect(try await ShowcaseStorage.settings.get(note) == nil)
        #expect(runtime.appearance == .dark)
        #expect(runtime.running?.mode == .demo)

        try await runtime.signIn()
        let second = try #require(runtime.session?.user)
        #expect(second.activity !== first.activity)
        #expect(second.activity.state.value == nil)
        #expect(second.home.greeting == "Hello")
    }

    @Test func modeFollowsTheSwitchAndTheAddress() throws {
        let url = try #require(URL(string: "https://api.example.test/v1"))
        let config = AppConfig(environment: .production, apiBaseURL: url.absoluteString)
        #expect(AppMode(demoMode: true, config: config) == .demo)
        #expect(AppMode(demoMode: false, config: unconfigured) == .unconfigured)
        let live = AppMode(demoMode: false, config: config, isDebugBuild: false)
        #expect(live == .live(baseURL: url))
        #expect(live.url(for: "auth/login") == "https://api.example.test/v1/auth/login")
        #expect(live.url(for: "items", query: [URLQueryItem(name: "page", value: "2")])
            == "https://api.example.test/v1/items?page=2")
        #expect([AppMode.demo, live, .unconfigured].map(\.serverName)
            == ["Demo", "https://api.example.test/v1", "Not configured"])
    }
}
