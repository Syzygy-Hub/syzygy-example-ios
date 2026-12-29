import Observation
import SyzygyCore

/// The logic behind the Together page, kept for as long as the page is open.
@Observable
final class TogetherDemos {
    let network = NetworkDemo()
    let tokens = TokenRefreshDemo()
    let events = EventsDemo(bus: EventBus())
    let counter = CounterDemo()
    let streaming = StreamingDemo()
}
