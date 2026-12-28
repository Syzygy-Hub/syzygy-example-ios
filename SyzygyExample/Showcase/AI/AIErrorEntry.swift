import SwiftUI
import SyzygyAI
import SyzygyFoundation
import syzygy_ui_ios

@Observable
final class AIErrorShowcase {
    var code = AIError.Code.rateLimited
    private(set) var error: AIError?
    private(set) var attempts = 0

    func run() async {
        attempts += 1
        let provider = FakeLLMProvider(delayMs: 0, failWith: code)
        do {
            _ = try await provider.complete(LLMRequest(messages: [], model: "demo"))
            error = nil
        } catch let failure {
            error = failure as? AIError
        }
    }
}

struct AIErrorEntry: View {
    @State private var demo = AIErrorShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Errors: AIError in ErrorStateView",
            detail: "The fake provider fails with the code you choose. AIError is a SyzygyError, "
                + "so the error view takes it and offers Retry when it is worth it."
        ) {
            Picker("Code", selection: $demo.code) {
                ForEach(AIError.Code.allCases, id: \.self) { code in
                    Text(code.rawValue).tag(code)
                }
            }
            Button("Fail a request") { Task { await demo.run() } }
                .buttonStyle(.borderless)
            if let error = demo.error {
                ErrorStateView(error: error) { Task { await demo.run() } }
                    .buttonStyle(.borderless)
                    .frame(maxWidth: .infinity)
                Text("Foundation code: \(error.foundationCode.rawValue)")
                Text("Requests: \(demo.attempts)")
            }
        }
    }
}
