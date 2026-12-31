import SwiftUI
import SyzygyAI
import SyzygyFoundation
import syzygy_ui_ios

@Observable
final class AIErrorShowcase {
    /// The failures on offer, by the name of their button.
    static let choices: [(name: String, code: AIError.Code)] = [
        ("Bad key", .authentication), ("Rate limited", .rateLimited), ("No network", .network), ("Timeout", .timeout)
    ]

    private(set) var error: AIError?
    private(set) var text = "Nothing called yet"

    func fail(with code: AIError.Code) async {
        await call(FakeLLMProvider(delayMs: 0, failWith: code))
    }

    /// The same call again. This time the provider answers.
    func retry() async {
        await call(FakeLLMProvider(delayMs: 0))
    }

    private func call(_ provider: any LLMProvider) async {
        do {
            let request = LLMRequest(messages: [LLMMessage(role: .user, content: "Hello")], model: "demo")
            let response = try await provider.complete(request)
            error = nil
            text = "Answered: \(response.content)"
        } catch let failure as AIError {
            error = failure
            let common: AIFoundationError = failure.toSyzygyError()
            text = "AIError code: \(failure.code.rawValue)\nFoundation code: \(common.code.rawValue)"
        } catch {
            text = error.localizedDescription
        }
    }
}

struct AIErrorsEntry: ShowcaseItem {
    static let title = "Errors"
    static let detail = "AIError and AIFoundationError in the UI library's ErrorStateView. "
        + "Retry is offered when it is worth it, and then succeeds."

    @State private var demo = AIErrorShowcase()

    var content: some View {
        ForEach(AIErrorShowcase.choices, id: \.name) { choice in
            SecondaryButton(choice.name) { Task { await demo.fail(with: choice.code) } }
        }
        if let error = demo.error {
            ErrorStateView(error: error) { Task { await demo.retry() } }
                .frame(maxWidth: .infinity)
        }
        ResultText(demo.text)
    }
}
