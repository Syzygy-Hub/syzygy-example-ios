import Observation
import SyzygyCore

nonisolated enum CounterAction: Sendable {
    case increment, decrement, reset
}

/// A Core `StateStore` driving the UI: actions go in, the observed state comes out.
@Observable
final class CounterDemo {

    private(set) var count = 0

    private let store = StateStore<Int, CounterAction>(initial: 0) { count, action in
        switch action {
        case .increment: count + 1
        case .decrement: count - 1
        case .reset: 0
        }
    }

    init() {
        let states = store.observe()
        Task { [weak self] in
            for await state in states {
                self?.count = state
            }
        }
    }

    isolated deinit {
        store.dispose()
    }

    func send(_ action: CounterAction) {
        store.dispatch(action)
    }
}
