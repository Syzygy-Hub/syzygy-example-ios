import SwiftUI
import SyzygyCore
import SyzygyFoundation

private nonisolated final class Observer: AppLifecycleObserver, @unchecked Sendable {
    private let lock = NSLock()
    private var states: [AppLifecycleState] = []

    var lines: String { lock.withLock { states.map { "\($0)" }.joined(separator: ", ") } }

    func lifecycleDidChange(to state: AppLifecycleState) { lock.withLock { states.append(state) } }
}

struct CoreLifecycleEntries: View {
    @State private var tracker = AppLifecycleTracker()
    @State private var observer = Observer()
    @State private var appTracker: AppLifecycleTracker?
    @State private var text = "active, no changes"

    var body: some View {
        ShowcaseEntry(
            title: "AppLifecycleTracker / AppLifecycleObserver",
            detail: "Tracks the app state and tells observers. The buttons fake the system's events."
        ) {
            Button("Go to background") { move(to: .background) }
            Button("Come back") { move(to: .active) }
            Button("Stop observing") { tracker.removeObserver(observer) }
            Text(text)
            Button("Read the real app state") { appTracker = AppLifecycleTracker.fromNotificationCenter() }
            if let appTracker {
                Text("This app is \("\(appTracker.currentState)")")
            }
        }
        .onAppear { tracker.addObserver(observer) }
    }

    private func move(to state: AppLifecycleState) {
        tracker.transition(to: state)
        let changed = tracker.lastTransitionAt.map { $0.date.formatted(date: .omitted, time: .standard) }
        text = "\(tracker.currentState), changed at \(changed ?? "never")\nObserved: \(observer.lines)"
    }
}
