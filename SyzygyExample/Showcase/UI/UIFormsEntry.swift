import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

nonisolated struct ShowcaseEmailRule: ValidationRule {
    func validate(_ value: String) -> ValidationResult {
        var messages: [String] = []
        if !value.contains("@") { messages.append("Add an @ sign") }
        if value.count < 6 { messages.append("Use at least 6 characters") }
        return messages.isEmpty ? .valid : .invalid(messages: messages)
    }
}

@Observable
final class FormShowcase {
    let rules: [any ValidationRule<String>] = [ShowcaseEmailRule()]
    var email = ""
    private(set) var showErrors = false
    private(set) var result = "Not submitted"

    var messages: [String] { FormValidation.messages(for: email, rules: rules) }

    func submit() {
        showErrors = true
        result = messages.isEmpty ? "Accepted" : "Fix: \(messages.joined(separator: ", "))"
    }
}

struct UIFormsEntry: View {
    @State private var demo = FormShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Forms: FormField with rules, FormValidation",
            detail: "The first message shows once you type, or when you submit. Submit lists every message."
        ) {
            FormField(label: "Email", value: demo.email, rules: demo.rules, showErrors: demo.showErrors) {
                TextField("you@example.com", text: $demo.email)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
            }
            Button("Submit") { demo.submit() }
            Text(demo.result)
        }
    }
}
