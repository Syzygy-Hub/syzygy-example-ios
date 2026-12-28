import SwiftUI
import SyzygyServices

@Observable
final class PushShowcase {
    private(set) var text = "Nothing received yet"

    private let push: SyzygyPushProvider
    private let received = ShowcaseLineStore()

    init() {
        push = SyzygyPushProvider(permission: { true })
        let received = received
        push.onToken { token in received.add("Token: \(token ?? "removed")") }
        push.onNotification { payload in received.add("Received: \(payload.title ?? "no title")") }
        push.onNotificationTap { payload in received.add("Tapped: open \(payload.route ?? "/")") }
    }

    func requestPermission() async {
        received.add(await push.requestPermission() ? "Permission granted (fake)" : "Permission refused")
        show()
    }

    func register() {
        push.registerToken("demo-device-token")
        show()
    }

    func receive() {
        push.handleNotification(Self.sample)
        show()
    }

    func tap() {
        push.handleNotificationTap(Self.sample)
        show()
    }

    func unregister() {
        push.unregister()
        show()
    }

    private static var sample: [AnyHashable: Any] {
        ["aps": ["alert": ["title": "Order shipped", "body": "On its way"]], "route": "/orders/42"]
    }

    private func show() {
        text = received.lines.suffix(4).joined(separator: "\n")
    }
}

struct ServicesPushEntry: View {
    @State private var demo = PushShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "PushNotifications: SyzygyPushProvider",
            detail: "Token, payload and tap routing. The permission, token and notification are fakes."
        ) {
            Button("Ask permission") { Task { await demo.requestPermission() } }
            Button("Register token") { demo.register() }
            Button("Receive notification") { demo.receive() }
            Button("Tap notification") { demo.tap() }
            Button("Unregister") { demo.unregister() }
            Text(demo.text)
        }
    }
}
