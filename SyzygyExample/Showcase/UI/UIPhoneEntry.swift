import SwiftUI
import syzygy_ui_ios

@Observable
final class PhoneShowcase {
    var country = PhoneCountry.defaultCountries[2]
    var digits = "2079460958"

    var formatted: String { PhoneNumberParser.format(digits, dialCode: country.dialCode) }
}

struct UIPhoneEntry: ShowcaseItem {
    static let title = "Phone numbers"
    static let detail = "PhoneInput, PhoneCountry and PhoneNumberParser: grouped for the country when you leave the "
        + "field. No digit is dropped."

    @State private var demo = PhoneShowcase()

    private let countries = PhoneCountry.defaultCountries.filter { ["+44", "+61", "+91"].contains($0.dialCode) }

    var content: some View {
        ChoicePicker("Country", options: countries, selection: $demo.country) { "\($0.flag) \($0.dialCode)" }
        PhoneInput(label: "Phone", selectedCountry: $demo.country, digits: $demo.digits)
        ResultText("Formatted for \(demo.country.name): \(demo.formatted)")
    }
}
