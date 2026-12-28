import Foundation
import SwiftUI
import SyzygyFoundation
import Testing
import syzygy_ui_ios
import UIKit
@testable import SyzygyExample

@MainActor
struct UIShowcaseTests {

    private func eventually(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<500 {
            if condition() { return true }
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        return false
    }

    @Test func formListsEveryMessageOnSubmit() {
        let demo = FormShowcase()
        demo.submit()
        #expect(demo.showErrors)
        #expect(demo.result == "Fix: Add an @ sign, Use at least 6 characters")
        demo.email = "me@example.com"
        demo.submit()
        #expect(demo.result == "Accepted")
    }

    @Test func errorViewSwitchesBetweenErrors() {
        let demo = ErrorViewShowcase()
        #expect(demo.error.isRetryable)
        demo.isRetryable = false
        #expect(!demo.error.isRetryable)
        demo.retry()
        #expect(demo.retries == 1)
    }

    @Test func offlineSwitchReportsToTheDetector() {
        let demo = OfflineBannerShowcase()
        #expect(demo.detector.state == .connected)
        demo.isOffline = true
        #expect(demo.detector.state == .disconnected)
        demo.isOffline = false
        #expect(demo.detector.state == .connected)
    }

    @Test func loadStateChoicesCoverEveryState() {
        let demo = LoadStateShowcase()
        #expect(demo.state.isLoading)
        demo.choice = .stale
        #expect(demo.state.value == "Two orders")
        #expect(demo.state.error != nil)
        demo.choice = .failed
        #expect(demo.state.value == nil)
        demo.retry()
        #expect(demo.state == .loaded(value: "Three orders"))
    }

    @Test func datesFollowTheLocale() {
        let demo = DatesShowcase(now: SyzygyTimestamp(millisecondsSinceEpoch: 1_798_468_200_000))
        #expect(demo.text(.relative) == "2 hours ago")
        #expect(demo.text(.medium).contains("2026"))
        demo.localeName = "hi_IN"
        #expect(demo.text(.relative) != "2 hours ago")
    }

    @Test func pagesAreJoinedAndAFailureCanBeRetried() async {
        let demo = PagedListShowcase(delay: .zero)
        await demo.loadNext().value
        #expect(demo.state.value?.items.count == 8)
        demo.failNextRequest = true
        await demo.loadNext().value
        #expect(demo.state.error != nil)
        #expect(demo.state.value?.items.count == 8)
        await demo.loadNext().value
        await demo.loadNext().value
        #expect(demo.state.value?.items.count == 24)
        #expect(demo.state.value?.hasNextPage == false)
        #expect(demo.requests == 4)
    }

    @Test func recorderWritesLogsAndEvents() async {
        let demo = TrackingShowcase()
        let recorder = demo.recorder
        recorder.info("Button tapped", metadata: ["button": "a"])
        recorder.track(AnalyticsEvent(name: "button_tap", properties: ["button": "a"]))
        #expect(await eventually { demo.lines.count == 2 })
        #expect(demo.lines == ["Log: Button tapped button=a", "Track: button_tap button=a"])
    }

    /// Loads over real HTTP from the server inside the app, through `LazyImageView`.
    @Test func imagesLoadFromTheAppAndFailuresAreRecorded() async throws {
        let demo = ImagesShowcase()
        await demo.start()
        #expect(demo.addresses.map(\.name) == ["Loads", "Missing", "Refused"])
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: VStack {
            ForEach(demo.addresses, id: \.name) { address in
                LazyImageView(url: address.url, logger: demo.recorder).frame(width: 80, height: 80)
            }
        })
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        // The missing picture gets a 404 from the server, so plain HTTP on loopback is allowed;
        // the file address is refused; the real picture records nothing.
        #expect(await eventually { demo.lines.count == 2 })
        try await Task.sleep(nanoseconds: 300_000_000)
        #expect(demo.lines.sorted() == [
            "Log: Image load failed host= reason=unsupported_address",
            "Log: Image load failed host=127.0.0.1 reason=http_status"
        ])
    }

    @Test func phoneIsGroupedForTheCountry() {
        let demo = PhoneShowcase()
        #expect(demo.formatted == "20 7946 0958")
        demo.country = PhoneCountry.defaultCountries[0]
        #expect(demo.formatted == "(207) 946 - 0958")
    }
}
