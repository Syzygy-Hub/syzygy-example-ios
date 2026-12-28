import SwiftUI
import SyzygyFoundation

struct PrimitiveEntries: View {
    var body: some View {
        IDEntry()
        PaginationEntry()
        TimeEntry()
        DurationEntry()
        ValidationEntry()
    }
}

private enum Order {}

private struct IDEntry: View {
    @State private var id = SyzygyID<Order>.generate()

    var body: some View {
        ShowcaseEntry(title: "SyzygyID", detail: "A typed identifier, so IDs of different kinds cannot be mixed.") {
            Button("Generate") { id = .generate() }
            Text(id.description).font(.footnote.monospaced())
        }
    }
}

private struct PaginationEntry: View {
    @State private var request = PaginationRequest()

    var body: some View {
        ShowcaseEntry(title: "Page / PaginationRequest", detail: "A page of results and the request for it.") {
            Stepper("Request page \(request.pageNumber)", value: $request.pageNumber, in: 1...3)
            Text("Total pages: \(page.totalPages), previous: \(String(page.hasPreviousPage)), "
                + "next: \(String(page.hasNextPage))")
        }
    }

    private var page: Page<Int> {
        Page(items: [], totalCount: 55, pageNumber: request.pageNumber, pageSize: request.pageSize)
    }
}

private struct TimeEntry: View {
    @State private var start = SystemTimeProvider().now()
    @State private var elapsed = SyzygyDuration.milliseconds(0)

    var body: some View {
        ShowcaseEntry(
            title: "SyzygyTimestamp / TimeProvider",
            detail: "Epoch milliseconds, read through SystemTimeProvider."
        ) {
            Button("Measure time since start") { elapsed = SystemTimeProvider().since(start) }
            Button("Restart") {
                start = SystemTimeProvider().now()
                elapsed = .milliseconds(0)
            }
            Text("Start: \(start.millisecondsSinceEpoch)")
            Text("Elapsed: \(elapsed.seconds, specifier: "%.1f") s")
        }
    }
}

private struct DurationEntry: View {
    @State private var minutes = 90

    var body: some View {
        ShowcaseEntry(title: "SyzygyDuration", detail: "A duration with a unit, not a bare number.") {
            Stepper("\(minutes) minutes", value: $minutes, in: 0...600, step: 15)
            Text("\(SyzygyDuration.minutes(Double(minutes)).hours, specifier: "%.2f") hours")
        }
    }
}

nonisolated private struct MinimumLengthRule: ValidationRule {
    let length: Int

    func validate(_ value: String) -> ValidationResult {
        value.count >= length ? .valid : .invalid(messages: ["Use at least \(length) characters."])
    }
}

private struct ValidationEntry: View {
    @State private var text = "abc"

    var body: some View {
        ShowcaseEntry(title: "ValidationRule / ValidationResult", detail: "A typed rule and its outcome.") {
            TextField("Password", text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            let result = MinimumLengthRule(length: 6).validate(text)
            Text(result.isValid ? "Valid" : result.messages.joined(separator: " "))
        }
    }
}
