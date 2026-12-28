import SwiftUI
import SyzygyCore
import SyzygyFoundation

private func describe(_ result: ValidationResult) -> String {
    switch result {
    case .valid: return "valid"
    case .invalid(let messages): return messages.joined(separator: ", ")
    }
}

struct CoreValidationEntries: View {
    var body: some View {
        EmailEntry()
        PipelineEntry()
    }
}

private struct EmailEntry: View {
    @State private var email = "demo@syzygy.dev"
    @State private var strict = false

    var body: some View {
        ShowcaseEntry(title: "EmailValidator", detail: "Checks the shape of an address; strict adds dot rules.") {
            TextField("Email", text: $email)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Toggle("Strict", isOn: $strict)
            Text(describe(EmailValidator(strict: strict).validate(email)))
        }
    }
}

private struct PipelineEntry: View {
    @State private var name = "A!"
    @State private var collectAll = true

    private var result: ValidationResult {
        ValidationPipeline<String>(
            validators: [
                RequiredValidator(),
                MinLengthValidator(3),
                MaxLengthValidator(12),
                RegexValidator(pattern: "[a-z0-9_]+", message: "Only a to z, 0 to 9 and _")
            ],
            mode: collectAll ? .collectAll : .shortCircuit
        ).validate(name)
    }

    var body: some View {
        ShowcaseEntry(
            title: "ValidationPipeline and built-in rules",
            detail: "Required, MinLength(3), MaxLength(12) and Regex, chained."
        ) {
            TextField("Username", text: $name)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Toggle("Collect every failure", isOn: $collectAll)
            Text(describe(result))
        }
    }
}
