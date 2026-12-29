import SwiftUI
import SyzygyFoundation

/// The features added in 3.5.7.
struct StateEntries: View {
    var body: some View {
        LoadStateEntry()
        AppendPageEntry()
        RetryableEntry()
        DateFormattingEntry()
    }
}

private func describe<T>(_ state: LoadState<T>) -> String {
    let value = state.value.map { "\($0)" } ?? "none"
    switch state {
    case .loading: return "loading, value: \(value)"
    case .loaded: return "loaded, value: \(value)"
    case .empty: return "empty"
    case .failed: return "failed (\(state.error?.code.rawValue ?? "")), value: \(value)"
    }
}

private struct LoadStateEntry: View {
    @State private var state = LoadState<Int>()

    var body: some View {
        ShowcaseEntry(title: "LoadState", detail: "Screen state that keeps the last value during a refresh.") {
            Button("Start loading") { state = state.startLoading() }
            Button("Succeed") { state = state.succeed((state.value ?? 0) + 1) }
            Button("Succeed with nothing") { state = state.succeed(0, isEmpty: true) }
            Button("Fail") { state = state.fail(SyzygyFoundationError.timeout) }
            Text(describe(state))
            Text("map: \(describe(state.map { "item \($0)" }))")
            Text("isLoading: \(String(state.isLoading))")
        }
    }
}

private struct AppendPageEntry: View {
    @State private var state = LoadState<Page<Int>>()

    var body: some View {
        ShowcaseEntry(title: "appendPage", detail: "Joins the next page on and ignores repeated pages.") {
            Button("Load next page") { load((state.value?.pageNumber ?? 0) + 1) }
                .disabled(state.value.map { !$0.hasNextPage } ?? false)
            Button("Deliver the same page again") { load(state.value?.pageNumber ?? 1) }
            Button("Reload from page 1") { load(1) }
            Text(state.value.map { page in
                "Page \(page.pageNumber) of \(page.totalPages): "
                    + page.items.map(String.init).joined(separator: ", ")
            } ?? "No page yet")
        }
    }

    private func load(_ number: Int) {
        let items = [number * 2 - 1, number * 2]
        state = appendPage(current: state, next: Page(items: items, totalCount: 6, pageNumber: number, pageSize: 2))
    }
}

private struct RetryableEntry: View {
    @State private var code = SyzygyErrorCode.timeout

    private let codes: [SyzygyErrorCode] = [
        .timeout, .serverError, .networkUnavailable, .notFound, .unauthenticated, .cancelled, .unknown
    ]

    var body: some View {
        ShowcaseEntry(title: "isRetryable", detail: "Whether trying again may succeed, from the error code.") {
            Picker("Error code", selection: $code) {
                ForEach(codes, id: \.self) { Text($0.rawValue).tag($0) }
            }
            Text(code.isRetryable ? "Retryable" : "Not retryable")
        }
    }
}

private struct DateFormattingEntry: View {
    @State private var minutesAgo = 90

    var body: some View {
        ShowcaseEntry(
            title: "DateFormatting / SyzygyDateStyle",
            detail: "A contract for display dates; this one uses the platform formatters."
        ) {
            Stepper("\(minutesAgo) minutes ago", value: $minutesAgo, in: 0...100_000, step: 30)
            ForEach(SyzygyDateStyle.allCases, id: \.self) { style in
                LabeledContent(String(describing: style), value: text(style))
            }
        }
    }

    private func text(_ style: SyzygyDateStyle) -> String {
        let now = SyzygyTimestamp.now()
        let then = SyzygyTimestamp(millisecondsSinceEpoch: now.millisecondsSinceEpoch - Int64(minutesAgo) * 60_000)
        return ShowcaseDateFormatter().format(timestamp: then, style: style, now: now)
    }
}
