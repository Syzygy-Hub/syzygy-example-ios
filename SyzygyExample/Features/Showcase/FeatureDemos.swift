import Observation
import SyzygyCore

/// The logic behind the Features screen, built once at launch.
@Observable
final class FeatureDemos {
    let network = NetworkDemo()
    let tokens = TokenRefreshDemo()
    let events: EventsDemo
    let counter = CounterDemo()
    let streaming = StreamingDemo()

    init(eventBus: EventBus) {
        events = EventsDemo(bus: eventBus)
    }
}
