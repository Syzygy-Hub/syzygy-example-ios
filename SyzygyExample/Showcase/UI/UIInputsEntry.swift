import SwiftUI
import syzygy_ui_ios

struct UIInputsEntry: ShowcaseItem {
    static let title = "Inputs"
    static let detail = "Every input of the library, with its value. Text, choices, numbers, codes, dates and tags."

    var content: some View {
        ChoiceInputs()
        TextInputs()
        NumberInputs()
        CodeInputs()
    }
}

private struct ChoiceInputs: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var isOn = false
    @State private var isChecked = false
    @State private var size = "Small"
    @State private var fruit = "Apple"
    @State private var days: Set<String> = ["Mon"]

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            SectionHeader("Choices")
            ToggleSwitch(label: "ToggleSwitch", isOn: $isOn)
            CheckboxInput(label: "CheckboxInput", isChecked: $isChecked)
            ForEach(["Small", "Large"], id: \.self) { option in
                RadioButtonInput(label: "RadioButtonInput: \(option)", isSelected: size == option) { size = option }
            }
            SegmentedControl(options: ["Mon", "Tue", "Wed"], selections: $days) { $0 }
            Dropdown(label: "Dropdown", selection: $fruit, options: ["Apple", "Banana", "Cherry"]) { $0 }
            Dropdown(
                label: "Dropdown with search", selection: $fruit,
                options: ["Apple", "Banana", "Cherry"], searchable: true
            ) { $0 }
            ResultText("Switch \(isOn ? "on" : "off"), box \(isChecked ? "checked" : "empty"), \(size), "
                + "\(fruit), days: \(days.sorted().joined(separator: ", "))")
        }
    }
}

private struct TextInputs: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var name = ""
    @State private var note = ""
    @State private var password = "abc"
    @State private var query = ""
    @State private var searched = ""
    @State private var tags = ["swift"]

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            SectionHeader("Text")
            TextInput(
                label: "TextInput, 3 letters or more", text: $name, placeholder: "Name",
                errorMessage: name.isEmpty || name.count > 2 ? nil : "Too short", maxLength: 20
            )
            TextArea(label: "TextArea", text: $note, placeholder: "Several lines")
            SecureInput(label: "SecureInput", text: $password)
            PasswordStrengthIndicator(password: password)
            SearchInput(text: $query, placeholder: "SearchInput") { searched = $0 }
            TagInput(tags: $tags, placeholder: "TagInput: add a tag")
            ResultText("Name: \(name)\nNote: \(note)\nSearched for: \(searched)\nTags: \(tags.joined(separator: ", "))")
        }
    }
}

private struct NumberInputs: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var volume = 0.4
    @State private var quantity = 1
    @State private var price: Double? = 1234.5
    @State private var suffixAmount: Double?

    private let locale = Locale(identifier: "en_US")

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            SectionHeader("Numbers")
            SliderInput(label: "SliderInput", value: $volume, step: 0.1)
            Text("QuantityStepper")
                .foregroundStyle(theme.colors.textPrimary)
            QuantityStepper(value: $quantity, range: 1...5)
            CurrencyInput(label: "CurrencyInput", value: $price, currencyCode: "USD", locale: locale)
            CurrencyInput(
                label: "CurrencyInput with the symbol after", value: $suffixAmount, symbol: "€",
                symbolPosition: CurrencySymbolPosition.suffix, locale: locale
            )
            ResultText("Volume \(Int((volume * 100).rounded()))%, quantity \(quantity), "
                + "price \(CurrencyParser.format(price, locale: locale))")
        }
    }
}

private struct CodeInputs: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var isEnteringCode = false
    @State private var code = ""
    @State private var time = Date(timeIntervalSince1970: 1_800_000_000)
    @State private var date = Date(timeIntervalSince1970: 1_800_000_000)

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            SectionHeader("Codes and times")
            if isEnteringCode {
                OTPInput(length: 6, code: $code)
            } else {
                // The input takes the keyboard as soon as it appears, so it waits to be asked for.
                SecondaryButton("Show OTPInput") { isEnteringCode = true }
            }
            SecondaryButton("Paste \"12-34 56\"") { code = OneTimeCode.sanitize("12-34 56", length: 6) }
            TimePickerField(label: "TimePickerField", time: $time)
            DatePickerField(label: "DatePickerField", date: $date)
            ResultText("OTPInput with OneTimeCode: \(code.isEmpty ? "empty" : code)\n"
                + "Time: \(time.formatted(date: .omitted, time: .shortened)), "
                + "date: \(date.formatted(date: .abbreviated, time: .omitted))")
        }
    }
}
