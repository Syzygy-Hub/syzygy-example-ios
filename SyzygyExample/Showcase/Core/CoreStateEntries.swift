import SwiftUI
import SyzygyCore

private nonisolated struct Tally: StateReducer, Sendable {
    func reduce(state: Int, action: Int) -> Int { state + action }
}

struct CoreStateEntries: View {
    @State private var store = StateStore<Int, Int>(initial: 0, reducer: Tally())
    @State private var count = 0
    @State private var isEven = true
    @State private var generation = 0

    var body: some View {
        ShowcaseEntry(
            title: "StateStore / StateReducer",
            detail: "State changed only through actions; observe it all or select a part."
        ) {
            Button("Add 1") { store.dispatch(1) }
            Button("Add 2") { store.dispatch(2) }
            Button("Dispose (ignores actions)") { store.dispose() }
            Button("New store") {
                store = StateStore(initial: 0, reducer: Tally())
                generation += 1
            }
            Text("observe: \(count)")
            Text("select: \(isEven ? "even" : "odd")")
        }
        .task(id: generation) {
            for await value in store.observe() { count = value }
        }
        .task(id: generation) {
            for await value in store.select({ $0.isMultiple(of: 2) }) { isEven = value }
        }
    }
}
