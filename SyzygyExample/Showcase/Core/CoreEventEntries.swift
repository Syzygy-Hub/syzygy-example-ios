import SwiftUI
import SyzygyCore

private nonisolated struct Ping: Sendable {
    let number: Int
}

struct CoreEventEntries: View {
    @State private var bus = EventBus()
    @State private var token: SubscriptionToken?
    @State private var received = ShowcaseLines()
    @State private var sent = 0

    var body: some View {
        ShowcaseEntry(
            title: "EventBus / SubscriptionToken",
            detail: "Typed publish and subscribe, delivered in order until the token is cancelled."
        ) {
            Button("Subscribe") {
                token?.cancel()
                token = bus.subscribe(to: Ping.self) { [received] ping in
                    await received.add("Received ping \(ping.number)")
                }
            }
            Button("Publish") {
                sent += 1
                bus.publish(Ping(number: sent))
            }
            Button("Cancel subscription") {
                token?.cancel()
                token = nil
            }
            Text("Subscribed: \(token == nil ? "no" : "yes"), published: \(sent)")
            Text(received.text)
        }
    }
}
