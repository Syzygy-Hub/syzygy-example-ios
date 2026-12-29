import Foundation
import SyzygyFoundation
import SyzygyServices
import Testing
@testable import SyzygyExample

@MainActor
struct ServicesShowcaseTests {

    private func eventually(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<200 {
            if condition() { return true }
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        return false
    }

    @Test func pretendOfflineOverridesTheDetector() async {
        let detector = FakeConnectivity()
        let demo = ConnectivityShowcase(provider: detector)
        #expect(demo.state == .connected)
        demo.pretendOffline = true
        #expect(demo.state == .disconnected)
        demo.pretendOffline = false
        detector.set(.disconnected)
        #expect(await eventually { demo.state == .disconnected })
        detector.set(.connected)
        #expect(await eventually { demo.state == .connected })
    }

    @Test func networkingShowsSuccessAndFailure() async {
        let demo = NetworkingShowcase()
        await demo.get("/greeting")
        #expect(demo.text.hasPrefix("200: "))
        await demo.get("/missing")
        #expect(demo.text == "Failed: HTTP 404 (not_found)")
    }

    @Test func redactionHidesEverySecret() async {
        let demo = RedactionShowcase()
        await demo.send()
        #expect(demo.text.contains("token=<redacted>&key=<redacted>&page=2"))
        #expect(demo.text.contains("Authorization: <redacted>"))
        for secret in RedactionShowcase.secrets {
            #expect(!demo.text.contains(secret))
        }
    }

    @Test func authRefreshesWhenTheFakeClockPassesExpiry() async {
        let demo = AuthShowcase()
        await demo.loadProfile()
        #expect(demo.text == "Sign in first")
        await demo.signIn()
        await demo.loadProfile()
        #expect(demo.text == "Profile loaded. Tokens issued: 1")
        demo.advanceTwoHours()
        await demo.loadProfile()
        #expect(demo.text == "Profile loaded. Tokens issued: 2")
        await demo.unlock()
        #expect(demo.text == "Biometric check passed (fake)")
        demo.signOut()
        await demo.loadProfile()
        #expect(demo.text == "Sign in first")
    }

    @Test func persistenceSavesReadsAndClears() async {
        let demo = PersistenceShowcase(settings: MemoryStorage(), secure: MemoryStorage())
        await demo.save("abc")
        await demo.read()
        #expect(demo.text == "Defaults: abc\nKeychain: abc")
        await demo.clear()
        await demo.read()
        #expect(demo.text == "Defaults: nothing\nKeychain: nothing")
    }

    @Test(.enabled("The Keychain needs a signed build") { await keychainIsAvailable() })
    func persistenceWorksWithTheRealStores() async {
        let demo = PersistenceShowcase()
        await demo.save("real")
        await demo.read()
        #expect(demo.text == "Defaults: real\nKeychain: real")
        await demo.clear()
        await demo.read()
        #expect(demo.text == "Defaults: nothing\nKeychain: nothing")
    }

    @Test func filesAreWrittenReadAndDeleted() {
        let demo = FileShowcase()
        demo.write()
        #expect(demo.text == "Written by the showcase")
        demo.delete()
        #expect(demo.text == "No file")
    }

    @Test func deviceDetailsAreShown() {
        let demo = DeviceShowcase()
        demo.read()
        #expect(demo.text.contains("Platform: ios"))
        #expect(demo.text.contains("Simulator: "))
    }

    @Test func pushDeliversTokenNotificationAndTap() async {
        let demo = PushShowcase()
        await demo.requestPermission()
        demo.register()
        demo.receive()
        demo.tap()
        #expect(demo.text == """
        Permission granted (fake)
        Token: demo-device-token
        Received: Order shipped
        Tapped: open /orders/42
        """)
        demo.unregister()
        #expect(demo.text.hasSuffix("Token: removed"))
    }

    @Test func remoteConfigIsCachedForAnHour() async {
        let demo = RemoteConfigShowcase()
        await demo.fetch()
        await demo.fetch()
        #expect(demo.text == "Version 1, new checkout on. Requests made: 1")
        demo.advanceOneHour()
        await demo.fetch()
        #expect(demo.text == "Version 2, new checkout off. Requests made: 2")
    }

    @Test func breadcrumbsAreStampedByTheFakeClock() {
        let demo = CrashShowcase()
        demo.leaveBreadcrumb()
        demo.leaveBreadcrumb()
        demo.recordError()
        #expect(demo.text.contains("breadcrumb at 1 s: Opened checkout\nbreadcrumb at 2 s: Opened checkout\nerror: "))
    }

    @Test func webSocketEchoesThroughTheLoopbackServer() async {
        let demo = WebSocketShowcase()
        await demo.send("early")
        #expect(demo.text == "Not connected")
        await demo.connect()
        #expect(demo.isConnected)
        await demo.send("hello")
        #expect(await eventually { demo.text == "Echo: hello" })
        await demo.disconnect()
        #expect(demo.text == "Disconnected")
    }
}
