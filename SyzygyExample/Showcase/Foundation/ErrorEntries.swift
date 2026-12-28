import SwiftUI
import SyzygyFoundation

struct ErrorEntries: View {
    var body: some View {
        FoundationErrorEntry()
        ContractErrorEntry()
    }
}

private func summary(_ error: any SyzygyError) -> String {
    "\(error.code.rawValue) (\(error.severity)): \(error.message)"
}

private struct FoundationErrorEntry: View {
    @State private var index = 0

    private let errors: [SyzygyFoundationError] = [
        .network(underlying: nil), .authentication(underlying: nil), .notFound,
        .timeout, .cancelled, .unknown(underlying: nil)
    ]

    var body: some View {
        ShowcaseEntry(
            title: "SyzygyError / SyzygyFoundationError",
            detail: "Every error has a code, a message and a severity."
        ) {
            Button("Next error") { index = (index + 1) % errors.count }
            Text(summary(errors[index]))
        }
    }
}

private struct ContractErrorEntry: View {
    @State private var text = "Nothing raised yet"

    var body: some View {
        ShowcaseEntry(
            title: "SyzygyStorageError / WebSocketError",
            detail: "The errors of the storage and WebSocket contracts."
        ) {
            Button("Show storage error") { text = summary(SyzygyStorageError.decodingFailed(underlying: nil)) }
            Button("Show WebSocket error") { text = summary(WebSocketError.notConnected) }
            Text(text)
        }
    }
}
