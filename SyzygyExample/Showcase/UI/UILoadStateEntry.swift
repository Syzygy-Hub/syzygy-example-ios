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
        case stale = "Stale"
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

struct UILoadStateEntry: ShowcaseItem {
    static let title = "Screen state"
    static let detail = "LoadStateView: one view for a Foundation LoadState. A failed refresh keeps the last value."

    @State private var demo = LoadStateShowcase()

    var content: some View {
        ChoicePicker("State", options: LoadStateShowcase.Choice.allCases, selection: $demo.choice) { $0.rawValue }
        LoadStateView(demo.state, retry: demo.retry) { value in
            ResultText(value)
        }
        .frame(maxWidth: .infinity)
        ResultText("Shown: \(demo.choice.rawValue). Retries: \(demo.retries)")
    }
}
