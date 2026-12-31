import SwiftUI
import SyzygyServices
import syzygy_ui_ios

@Observable
final class PushShowcase {
    private(set) var text = "Nothing received yet"

    private let push: any PushProvider
    private var subscriptions: [PushSubscription] = []
    private let received = ShowcaseLineStore()

    init() {
        push = SyzygyPushProvider(permission: { true })
        let received = received
        subscriptions = [
            push.onToken { token in received.add("Token: \(token ?? "removed")") },
            push.onNotification { payload in received.add("Received: \(payload.title ?? "no title")") },
            push.onNotificationTap { (payload: NotificationPayload) in
                received.add("Tapped: open \(payload.route ?? "/")")
            }
        ]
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
        _ = push.handleNotification(Self.sample)
        show()
    }

    func tap() {
        _ = push.handleNotificationTap(Self.sample)
        show()
    }

    func stopListening() {
        subscriptions.forEach { $0.cancel() }
        received.add("Stopped listening")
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

struct ServicesPushEntry: ShowcaseItem {
    static let title = "Push notifications"
    static let detail = "PushProvider, SyzygyPushProvider, PushSubscription and NotificationPayload. "
        + "The permission, token and notification are fakes."

    @State private var demo = PushShowcase()

    var content: some View {
        SecondaryButton("Ask permission") { Task { await demo.requestPermission() } }
        SecondaryButton("Register token") { demo.register() }
        SecondaryButton("Receive notification") { demo.receive() }
        SecondaryButton("Tap notification") { demo.tap() }
        SecondaryButton("Stop listening") { demo.stopListening() }
        SecondaryButton("Unregister") { demo.unregister() }
        ResultText(demo.text)
    }
}
