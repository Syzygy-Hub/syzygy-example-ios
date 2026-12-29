import Foundation
import SyzygyFoundation
import Testing
@testable import SyzygyExample

/// Home and Activity, against the demo backend and against a scripted server.
@MainActor
struct DataTests {

    @Test func activityLoadsEveryPage() async throws {
        let runtime = try await TestApp().launch()
        try await runtime.signIn()
        let model = try #require(runtime.session?.user).activity
        #expect(model.state.isLoading)

        model.start()
        model.start()
        await model.wait()
        #expect(model.state.value?.items.count == 20)
        #expect(model.state.value?.items.first?.title == "Activity 1")

        model.loadNext()
        model.loadNext()
        await model.wait()
        #expect(model.state.value?.items.map(\.id) == (1...45).map(String.init))
        #expect(model.state.value?.hasNextPage == false)

        await model.refresh()
        #expect(model.state.value?.items.count == 20)
        #expect(model.refreshError == nil)
    }

    @Test func emptyActivity() async throws {
        let (model, _) = try await activity(.json(#"{"items":[],"page":1,"page_size":20,"total":0}"#))
        #expect(model.state == .empty)
    }

    @Test func aFailedFirstPageCanBeRetried() async throws {
        let (model, server) = try await activity(.offline)
        #expect(model.state.error?.code == .networkUnavailable)
        #expect(model.state.error?.isRetryable == true)

        server.set(.json(Self.onePage), for: "/items")
        model.loadNext()
        await model.wait()

        #expect(model.state.value?.items.map(\.title) == ["Signed in"])
        #expect(server.requests.last?.url == "https://api.example.test/items?page=1&page_size=20")
    }

    @Test func aFailedRefreshKeepsTheList() async throws {
        let (model, server) = try await activity(.json(Self.onePage))

        server.set(.status(500), for: "/items")
        await model.refresh()
        #expect(model.refreshError == .server)
        #expect(model.state.value?.items.count == 1 && model.state.error == nil)

        server.set(.json(Self.onePage), for: "/items")
        await model.refresh()
        #expect(model.refreshError == nil)
    }

    @Test(arguments: ["2026-12-30T10:00:00Z", "2026-12-30T10:00:00.250Z", "2026-12-30T11:00:00+01:00"])
    func datesAreReadWithAndWithoutFractions(text: String) async throws {
        let (model, _) = try await activity(.json(Self.onePage.replacingOccurrences(
            of: "2026-12-30T09:00:00Z", with: text
        )))
        let item = try #require(model.state.value?.items.first)
        #expect(Int(item.createdAt.timeIntervalSince1970) == 1_798_624_800)
    }

    @Test func anUnreadableAnswerIsReported() async throws {
        let (model, _) = try await activity(.json(#"{"items":"?"}"#))
        #expect(model.state.error?.code == .decodingFailed)
    }

    @Test func greetingUsesTheNameAndAFailureCanBeRetried() async throws {
        let (user, server) = try await signedIn(["/me": .status(500)])
        #expect(user.home.greeting == "Hello")

        user.home.start()
        await user.home.wait()
        #expect(user.home.profile.error?.message == "The server had a problem. Please try again later.")

        server.set(.json(#"{"name":"Ada","email":"ada@example.test"}"#), for: "/me")
        user.home.load()
        await user.home.wait()
        #expect(user.home.greeting == "Hello, Ada")
        #expect(user.home.profile.error == nil)
    }

    // MARK: - Set-up

    private static let onePage = #"{"items":[{"id":"7","title":"Signed in","created_at":"2026-12-30T09:00:00Z"}],"#
        + #""page":1,"page_size":20,"total":1}"#

    private func signedIn(
        _ replies: [String: ScriptedServer.Reply]
    ) async throws -> (SignedInUser, ScriptedServer) {
        let server = ScriptedServer(replies.merging(["/auth/login": .tokens()]) { $1 })
        let runtime = try await TestApp(demoMode: false, server: server).launch()
        try await runtime.signIn()
        return (try #require(runtime.session?.user), server)
    }

    /// The activity list after its first page was asked for.
    private func activity(_ reply: ScriptedServer.Reply) async throws -> (ActivityModel, ScriptedServer) {
        let (user, server) = try await signedIn(["/items": reply])
        user.activity.start()
        await user.activity.wait()
        return (user.activity, server)
    }
}
