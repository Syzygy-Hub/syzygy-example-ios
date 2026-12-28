import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

@Observable
final class LoadStateShowcase {
    enum Choice: String, CaseIterable {
        case loading = "Loading"
        case loaded = "Loaded"
        case empty = "Empty"
        case failed = "Failed"
        case stale = "Failed refresh"
    }

    var choice = Choice.loading
    private(set) var retries = 0

    var state: LoadState<String> {
        switch choice {
        case .loading: LoadState()
        case .loaded: .loaded(value: "Three orders")
        case .empty: .empty
        case .failed: .failed(error: UIShowcaseError.timeout, previous: nil)
        case .stale: .failed(error: UIShowcaseError.timeout, previous: "Two orders")
        }
    }

    func retry() {
        retries += 1
        choice = .loaded
    }
}

struct UILoadStateEntry: View {
    @State private var demo = LoadStateShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Screen state: LoadStateView",
            detail: "One view for a Foundation LoadState. A failed refresh keeps the last value."
        ) {
            Picker("State", selection: $demo.choice) {
                ForEach(LoadStateShowcase.Choice.allCases, id: \.self) { Text($0.rawValue) }
            }
            LoadStateView(demo.state, retry: demo.retry) { value in
                Text(value)
            }
            .buttonStyle(.borderless)
            .frame(maxWidth: .infinity)
            Text("Retries: \(demo.retries)")
        }
    }
}
