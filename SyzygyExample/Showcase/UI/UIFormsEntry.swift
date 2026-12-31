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

struct UIFormsEntry: ShowcaseItem {
    static let title = "Forms"
    static let detail = "FormField and FormValidation: the first message shows once you type or submit. "
        + "Submit lists every message."

    @State private var demo = FormShowcase()

    var content: some View {
        FormField(label: "Email", value: demo.email, rules: demo.rules, showErrors: demo.showErrors) {
            TextField("you@example.com", text: $demo.email)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
        }
        PrimaryButton("Submit") { demo.submit() }
        ResultText(demo.result)
    }
}
