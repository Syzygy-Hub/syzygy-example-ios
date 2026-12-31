import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

struct LoadStateEntry: ShowcaseItem {
    static let title = "Load state"
    static let detail = "LoadState: the state of a screen. It keeps the last value during a refresh."

    @State private var state = LoadState<Int>()

    var content: some View {
        SecondaryButton("Succeed") { state = state.succeed((state.value ?? 0) + 1) }
        SecondaryButton("Start loading") { state = state.startLoading() }
        SecondaryButton("Fail") { state = state.fail(SyzygyFoundationError.timeout) }
        SecondaryButton("Succeed with nothing") { state = state.succeed(0, isEmpty: true) }
        ResultText("\(describe(state))\nMapped: \(describe(state.map { "item \($0)" }))")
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
}

struct PagingEntry: ShowcaseItem {
    static let title = "Paging"
    static let detail = "Page, PaginationRequest and appendPage: joins the next page on and ignores a repeated one."

    @State private var state = LoadState<Page<Int>>()

    var content: some View {
        SecondaryButton("Load the next page") {
            load(PaginationRequest(pageNumber: (state.value?.pageNumber ?? 0) + 1, pageSize: 2))
        }
        .disabled(state.value.map { !$0.hasNextPage } ?? false)
        SecondaryButton("Deliver the same page again") {
            load(PaginationRequest(pageNumber: state.value?.pageNumber ?? 1, pageSize: 2))
        }
        SecondaryButton("Reload from page 1") { load(PaginationRequest(pageSize: 2)) }
        ResultText(state.value.map { page in
            "Page \(page.pageNumber) of \(page.totalPages): " + page.items.map(String.init).joined(separator: ", ")
        } ?? "No page yet")
    }

    private func load(_ request: PaginationRequest) {
        let last = request.pageNumber * request.pageSize
        state = appendPage(current: state, next: Page(
            items: Array((last - request.pageSize + 1)...last),
            totalCount: 6, pageNumber: request.pageNumber, pageSize: request.pageSize
        ))
    }
}

struct DateFormattingEntry: ShowcaseItem {
    static let title = "Date formatting"
    static let detail = "DateFormatting and SyzygyDateStyle: a contract for display dates. "
        + "This one uses the platform's formatters."

    @State private var hoursAgo = 2

    var content: some View {
        SecondaryButton("One hour earlier") { hoursAgo += 1 }
        SecondaryButton("One week earlier") { hoursAgo += 7 * 24 }
        ResultText(SyzygyDateStyle.allCases.map { "\($0): \(text($0))" }.joined(separator: "\n"))
    }

    private func text(_ style: SyzygyDateStyle) -> String {
        let formatter: any DateFormatting = ShowcaseDateFormatter()
        let now = SyzygyTimestamp.now()
        let then = SyzygyTimestamp(millisecondsSinceEpoch: now.millisecondsSinceEpoch - Int64(hoursAgo) * 3_600_000)
        return formatter.format(timestamp: then, style: style, now: now)
    }
}

nonisolated private struct MinimumLengthRule: ValidationRule {
    let length: Int

    func validate(_ value: String) -> ValidationResult {
        value.count >= length ? .valid : .invalid(messages: ["Use at least \(length) characters."])
    }
}

struct ValidationContractEntry: ShowcaseItem {
    static let title = "Validation contract"
    static let detail = "ValidationRule and ValidationResult: a typed rule and its outcome."

    @State private var text = "abc"

    var content: some View {
        TextInput(label: "Password", text: $text)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        SecondaryButton("Add a letter") { text += "x" }
        let result = MinimumLengthRule(length: 6).validate(text)
        ResultText("\(text.count) characters. " + (result.isValid ? "Valid" : result.messages.joined(separator: " ")))
    }
}
