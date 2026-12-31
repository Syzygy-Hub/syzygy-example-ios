import SwiftUI
import SyzygyCore
import SyzygyFoundation
import syzygy_ui_ios

struct CoreValidationEntry: ShowcaseItem {
    static let title = "Validation"
    static let detail = "ValidationPipeline and ValidationMode with RequiredValidator, MinLengthValidator, "
        + "MaxLengthValidator and RegexValidator; and EmailValidator."

    @State private var name = "A!"
    @State private var mode = ValidationMode.shortCircuit
    @State private var email = "demo@syzygy..dev"
    @State private var strict = false

    var content: some View {
        ToggleSwitch(label: "Collect every failure", isOn: Binding(
            get: { mode == .collectAll }, set: { mode = $0 ? .collectAll : .shortCircuit }
        ))
        field("Username", $name)
        ResultText(describe(nameResult))
        DividerLine()
        field("Email", $email)
        ToggleSwitch(label: "Strict: also checks the dots", isOn: $strict)
        ResultText(describe(EmailValidator(strict: strict).validate(email)))
    }

    private var nameResult: ValidationResult {
        ValidationPipeline<String>(
            validators: [
                RequiredValidator(),
                MinLengthValidator(3),
                MaxLengthValidator(12),
                RegexValidator(pattern: "[a-z0-9_]+", message: "Only a to z, 0 to 9 and _")
            ],
            mode: mode
        ).validate(name)
    }

    private func field(_ label: String, _ text: Binding<String>) -> some View {
        TextInput(label: label, text: text)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
    }

    private func describe(_ result: ValidationResult) -> String {
        result.isValid ? "Valid" : result.messages.joined(separator: "\n")
    }
}
