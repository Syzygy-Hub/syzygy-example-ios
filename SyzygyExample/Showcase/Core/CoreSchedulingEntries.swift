import SwiftUI
import SyzygyCore

struct CoreSchedulingEntries: View {
    var body: some View {
        SchedulerEntry()
        DebounceThrottleEntry()
    }
}

private struct SchedulerEntry: View {
    @State private var clock = ShowcaseClock()
    @State private var pending: (any CancellableTask)?
    @State private var output = ShowcaseLines()

    var body: some View {
        ShowcaseEntry(
            title: "DefaultScheduler / CancellableTask",
            detail: "Runs an action after a delay. The second button uses a fake clock that you move."
        ) {
            Button("Run after 1 second") { schedule(on: DefaultScheduler(), after: .seconds(1)) }
            Button("Run after 60 fake seconds") {
                schedule(on: DefaultScheduler(timeProvider: clock), after: .seconds(60))
            }
            Button("Move fake clock 30 seconds") { clock.advance(seconds: 30) }
            Button("Cancel") {
                pending?.cancel()
                output.add("Cancelled")
            }
            Text(output.text)
        }
    }

    private func schedule(on scheduler: any SchedulerProtocol, after delay: Duration) {
        pending?.cancel()
        output.add("Scheduled")
        pending = scheduler.schedule(after: delay) { [output] in
            Task { @MainActor in output.add("Ran") }
        }
    }
}

private struct DebounceThrottleEntry: View {
    @State private var debouncer = Debouncer(delay: .milliseconds(500))
    @State private var throttler = Throttler(interval: .seconds(2))
    @State private var output = ShowcaseLines()

    var body: some View {
        ShowcaseEntry(
            title: "Debouncer / Throttler",
            detail: "Tap quickly: debounce runs after you stop, throttle at most once in 2 seconds."
        ) {
            Button("Debounced tap") {
                debouncer.call { [output] in Task { @MainActor in output.add("Debounced action ran") } }
            }
            Button("Cancel debounce") { debouncer.cancel() }
            Button("Throttled tap") {
                throttler.call { [output] in Task { @MainActor in output.add("Throttled action ran") } }
            }
            Text(output.text)
        }
    }
}
