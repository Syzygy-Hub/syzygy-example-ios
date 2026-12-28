import SwiftUI
import syzygy_ui_ios

@Observable
final class PhoneShowcase {
    var country = PhoneCountry.defaultCountries[2]
    var digits = "2079460958"

    var formatted: String { PhoneNumberParser.format(digits, dialCode: country.dialCode) }
}

struct UIPhoneEntry: View {
    @State private var demo = PhoneShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Phone numbers: PhoneInput by country",
            detail: "Grouped for the chosen country when you leave the field. No digit is dropped."
        ) {
            PhoneInput(label: "Phone", selectedCountry: $demo.country, digits: $demo.digits)
                .buttonStyle(.borderless)
            Text("Formatted: \(demo.formatted)")
        }
    }
}
