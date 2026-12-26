import Observation
import SyzygyCore

nonisolated struct DemoEvent: Sendable, Equatable {
    let number: Int
}

/// Publishes on the Core `EventBus` and lists what its subscriber receives.
@Observable
final class EventsDemo {

    private(set) var received: [DemoEvent] = []
    private var published = 0
    private let bus: EventBus
    private var subscription: SubscriptionToken?

    init(bus: EventBus) {
        self.bus = bus
        // The subscription ends when the token is released, so it is kept.
        subscription = bus.subscribe(to: DemoEvent.self) { [weak self] event in
            await self?.receive(event)
        }
    }

    func publish() {
        published += 1
        bus.publish(DemoEvent(number: published))
    }

    private func receive(_ event: DemoEvent) {
        received.append(event)
    }
}
