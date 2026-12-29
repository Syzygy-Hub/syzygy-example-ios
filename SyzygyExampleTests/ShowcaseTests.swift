import SwiftUI
import Testing
import UIKit
@testable import SyzygyExample

/// Opens every entry the way a person using VoiceOver would, and uses its first control.
@MainActor
@Suite(.serialized)
struct ShowcaseTests {

    @Test func titlesAreUniqueWithinAPage() {
        for page in ShowcasePage.allCases {
            let titles = page.entries.map { $0.title }
            #expect(Set(titles).count == titles.count)
        }
    }

    @Test func everyFixtureHelperWorks() async {
        #expect(await TestFixturesEntry.run() == [
            "FixtureProvider: fixture-access-token", "FixedTimeProvider: 3000 ms", "MockLogger: 1 warning",
            "SpyAnalyticsProvider: 1 event", "MockNetworkClient: 200, then noResponseQueued",
            "MockStorageProvider: 42", "MockAuthProvider: 1 refresh", "MockConnectivityProvider: disconnected",
            "MockWebSocketProvider: 1 message"
        ])
    }

    @Test(arguments: ShowcasePage.allCases)
    func everyFirstControlGivesAResult(page: ShowcasePage) async throws {
        for entry in page.entries {
            let screen = try HostedScreen(page.screen(titled: entry.title))
            defer { screen.close() }
            guard await eventually({ screen.firstControl != nil }), let control = screen.firstControl else {
                Issue.record("\(page.title) > \(entry.title): no control found")
                continue
            }
            try await Task.sleep(for: .milliseconds(100))
            let before = screen.words

            #expect(HostedScreen.use(control))

            let hasChanged = await eventually { screen.words != before }
            #expect(hasChanged, "\(page.title) > \(entry.title): \(control.accessibilityLabel ?? "") changed nothing")
        }
    }
}

/// A view in a window of its own, read through its accessibility elements.
@MainActor
private final class HostedScreen {
    private let window: UIWindow

    init(_ view: AnyView) throws {
        Self.turnOnAccessibility
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        window = UIWindow(windowScene: scene)
        // Tall enough that nothing is left out for being off screen.
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 4000)
        window.rootViewController = UIHostingController(rootView: NavigationStack { view })
        window.makeKeyAndVisible()
    }

    func close() {
        window.rootViewController?.presentedViewController?.dismiss(animated: false)
        window.isHidden = true
        window.rootViewController = nil
    }

    /// SwiftUI builds accessibility elements only when something reads them, as a UI test does.
    private static let turnOnAccessibility: Void = {
        let root = ProcessInfo.processInfo.environment["SIMULATOR_ROOT"] ?? ""
        guard let library = dlopen(root + "/usr/lib/libAccessibility.dylib", RTLD_LOCAL),
              let symbol = dlsym(library, "_AXSSetAutomationEnabled") else { return }
        typealias SetEnabled = @convention(c) (Int32) -> Void
        unsafeBitCast(symbol, to: SetEnabled.self)(1)
    }()

    /// Everything VoiceOver would read.
    var words: [String] {
        elements.map { "\($0.accessibilityLabel ?? "")=\($0.accessibilityValue ?? "")" }
    }

    /// Text fields are not counted: they are what the first control works with.
    var firstControl: NSObject? {
        elements.first { element in
            let traits = element.accessibilityTraits
            return (traits.contains(.button) || traits.contains(.adjustable))
                && !traits.contains(.selected) && !traits.contains(.notEnabled)
        }
    }

    static func use(_ control: NSObject) -> Bool {
        if control.accessibilityTraits.contains(.adjustable) {
            control.accessibilityIncrement()
            return true
        }
        return control.accessibilityActivate()
    }

    private var elements: [NSObject] {
        window.layoutIfNeeded()
        return Self.leaves(of: window)
    }

    private static func leaves(of object: NSObject) -> [NSObject] {
        if object.isAccessibilityElement { return [object] }
        if (object as? UIView)?.isHidden == true { return [] }
        if let children = object.accessibilityElements as? [NSObject], !children.isEmpty {
            return children.flatMap(leaves)
        }
        let count = object.accessibilityElementCount()
        if count != NSNotFound, count > 0 {
            return (0..<count).compactMap { object.accessibilityElement(at: $0) as? NSObject }.flatMap(leaves)
        }
        return (object as? UIView)?.subviews.flatMap(leaves) ?? []
    }
}
