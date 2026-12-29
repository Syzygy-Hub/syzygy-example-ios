import SwiftUI
import SyzygyCore
import SyzygyFoundation
import syzygy_ui_ios

private nonisolated struct Ping: Sendable {
    let number: Int
}

struct CoreEventBusEntry: ShowcaseItem {
    static let title = "Event bus"
    static let detail = "EventBus and SubscriptionToken: typed events, delivered in order until the token is cancelled."

    @State private var bus = EventBus()
    @State private var token: SubscriptionToken?
    @State private var received = ShowcaseLines()
    @State private var sent = 0

    var content: some View {
        SecondaryButton("Subscribe") {
            token?.cancel()
            token = bus.subscribe(to: Ping.self) { [received] ping in
                await received.add("Received ping \(ping.number)")
            }
        }
        SecondaryButton("Publish") {
            sent += 1
            bus.publish(Ping(number: sent))
        }
        SecondaryButton("Cancel the subscription") {
            token?.cancel()
            token = nil
        }
        ResultText("Subscribed: \(token == nil ? "no" : "yes"), published: \(sent)\n\(received.text)")
    }
}

private nonisolated final class Observer: AppLifecycleObserver, @unchecked Sendable {
    private let lock = NSLock()
    private var states: [AppLifecycleState] = []

    var lines: String { lock.withLock { states.map { "\($0)" }.joined(separator: ", ") } }

    func lifecycleDidChange(to state: AppLifecycleState) { lock.withLock { states.append(state) } }
}

struct CoreLifecycleEntry: ShowcaseItem {
    static let title = "Lifecycle"
    static let detail = "AppLifecycleTracker, AppLifecycleObserver and AppLifecycleState. "
        + "The first two buttons fake the system's events."

    @State private var tracker = AppLifecycleTracker()
    @State private var observer = Observer()
    @State private var text = "active, no changes"

    var content: some View {
        SecondaryButton("Go to the background") { move(to: .background) }
        SecondaryButton("Come back") { move(to: .active) }
        SecondaryButton("Stop observing") {
            tracker.removeObserver(observer)
            text = "The observer hears no more changes"
        }
        SecondaryButton("Read the real app state") {
            text = "This app is \(AppLifecycleTracker.fromNotificationCenter().currentState)"
        }
        ResultText(text)
            .onAppear { tracker.addObserver(observer) }
    }

    private func move(to state: AppLifecycleState) {
        tracker.transition(to: state)
        let changed = tracker.lastTransitionAt.map { $0.date.formatted(date: .omitted, time: .standard) }
        text = "\(tracker.currentState), changed at \(changed ?? "never")\nObserved: \(observer.lines)"
    }
}

struct CoreLoggingEntry: ShowcaseItem {
    static let title = "Logging"
    static let detail = "Logger, LogDestination and ConsoleLogDestination: levelled logging to any destination. "
        + "This screen keeps warnings and up; Xcode's console gets every level."

    @State private var demo = LoggingDemo()
    @State private var text = "Nothing logged yet"

    var content: some View {
        SecondaryButton("Log a warning") { log(.warning, "Something is off") }
        SecondaryButton("Log an error") { log(.error, "Something failed") }
        SecondaryButton("Log info (filtered out)") { log(.info, "Just so you know") }
        ResultText(text)
    }

    private func log(_ level: LogLevel, _ message: String) {
        demo.clock.advance(seconds: 1)
        demo.logger.log(level, message)
        let lines = demo.screen.lines.suffix(4)
        text = lines.isEmpty ? "Below this screen's minimum level" : lines.joined(separator: "\n")
    }
}

private struct LoggingDemo {
    let clock = ShowcaseClock()
    let screen = ShowcaseLogDestination()
    let logger: Logger

    init() {
        logger = Logger(timeProvider: clock)
        logger.addDestination(screen, minLevel: .warning)
        logger.addDestination(ConsoleLogDestination())
    }
}

struct CoreSchedulingEntry: ShowcaseItem {
    static let title = "Scheduling"
    static let detail = "SchedulerProtocol, DefaultScheduler, CancellableTask, TaskHandle, Debouncer and Throttler."

    @State private var clock = ShowcaseClock()
    @State private var pending: (any CancellableTask)?
    @State private var debouncer = Debouncer(delay: .milliseconds(500))
    @State private var throttler = Throttler(interval: .seconds(2))
    @State private var output = ShowcaseLines()

    var content: some View {
        SecondaryButton("Run after 1 second") { schedule(on: DefaultScheduler(), after: .seconds(1)) }
        SecondaryButton("Run after 60 seconds of a fake clock") {
            schedule(on: DefaultScheduler(timeProvider: clock), after: .seconds(60))
        }
        SecondaryButton("Move the fake clock 30 seconds") { clock.advance(seconds: 30) }
        SecondaryButton("Cancel") {
            pending?.cancel()
            output.add("Cancelled: \((pending as? TaskHandle)?.isCancelled == true ? "yes" : "nothing to cancel")")
        }
        SecondaryButton("Debounced tap: runs once you stop") {
            debouncer.call { [output] in Task { @MainActor in output.add("Debounced action ran") } }
        }
        SecondaryButton("Throttled tap: at most once in 2 seconds") {
            throttler.call { [output] in Task { @MainActor in output.add("Throttled action ran") } }
        }
        ResultText(output.text)
    }

    private func schedule(on scheduler: any SchedulerProtocol, after delay: Duration) {
        pending?.cancel()
        output.add("Scheduled")
        pending = scheduler.schedule(after: delay) { [output] in
            Task { @MainActor in output.add("Ran") }
        }
    }
}

private nonisolated struct Tally: StateReducer, Sendable {
    func reduce(state: Int, action: Int) -> Int { state + action }
}

struct CoreStateEntry: ShowcaseItem {
    static let title = "State"
    static let detail = "StateStore and StateReducer: state changed only through actions. "
        + "Observe all of it, or select a part."

    @State private var store = StateStore<Int, Int>(initial: 0, reducer: Tally())
    @State private var count = 0
    @State private var isEven = true
    @State private var generation = 0

    var content: some View {
        SecondaryButton("Add 1") { store.dispatch(1) }
        SecondaryButton("Add 2") { store.dispatch(2) }
        SecondaryButton("Dispose: later actions are ignored") { store.dispose() }
        SecondaryButton("New store") {
            store = StateStore(initial: 0, reducer: Tally())
            generation += 1
        }
        ResultText("Observed: \(count)")
            .task(id: generation) {
                for await value in store.observe() { count = value }
            }
        ResultText("Selected: \(isEven ? "even" : "odd")")
            .task(id: generation) {
                for await value in store.select({ $0.isMultiple(of: 2) }) { isEven = value }
            }
    }
}
