import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

/// Three pages from a fake server, joined with Foundation's `appendPage`.
@Observable
final class PagedListShowcase {
    static let pageSize = 8
    static let total = 24

    private(set) var state = LoadState<Page<String>>()
    var failNextRequest = false
    private(set) var requests = 0

    private let delay: Duration

    init(delay: Duration = .milliseconds(400)) {
        self.delay = delay
    }

    @discardableResult
    func loadNext() -> Task<Void, Never> {
        let number = (state.value?.pageNumber ?? 0) + 1
        state = state.startLoading()
        return Task { await load(page: number) }
    }

    func reset() {
        state = LoadState()
        requests = 0
        loadNext()
    }

    private func load(page number: Int) async {
        requests += 1
        try? await Task.sleep(for: delay)
        if failNextRequest {
            failNextRequest = false
            state = state.fail(UIShowcaseError.timeout)
            return
        }
        let first = (number - 1) * Self.pageSize + 1
        let last = min(number * Self.pageSize, Self.total)
        let items = first <= last ? (first...last).map { "Item \($0)" } : []
        let page = Page(items: items, totalCount: Self.total, pageNumber: number, pageSize: Self.pageSize)
        state = appendPage(current: state, next: page)
    }
}

struct UIPagedListEntry: View {
    @State private var demo = PagedListShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Paged list: PagedList",
            detail: "Asks a fake server for the next of three pages when you reach the last row."
        ) {
            Toggle("Fail the next request", isOn: $demo.failNextRequest)
            PagedList(
                demo.state,
                id: \.self,
                loadNext: { demo.loadNext() },
                retry: { demo.loadNext() },
                row: { item in
                    Text(item)
                        .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                }
            )
            .buttonStyle(.borderless)
            .frame(height: 220)
            Text("Items: \(demo.state.value?.items.count ?? 0). Requests: \(demo.requests)")
            Button("Start again") { demo.reset() }
        }
        .task {
            if demo.requests == 0 { demo.loadNext() }
        }
    }
}
