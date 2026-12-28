import SwiftUI
import SyzygyCore

private let checkoutFlag = FeatureFlag(key: "new_checkout", defaultValue: false, description: "The new checkout")

struct CoreFeatureFlagEntries: View {
    @State private var flags = InMemoryFeatureFlagProvider()
    @State private var isOn = false

    var body: some View {
        ShowcaseEntry(
            title: "FeatureFlag / InMemoryFeatureFlagProvider",
            detail: "Typed flags: an override wins over the base value, which wins over the default."
        ) {
            Button("Set base value on") {
                flags.setValue(true, for: checkoutFlag)
                read()
            }
            Button("Override off") {
                flags.setOverride(false, for: checkoutFlag)
                read()
            }
            Button("Clear override") {
                flags.clearOverride(for: checkoutFlag)
                read()
            }
            Text("\(checkoutFlag.description): \(isOn ? "on" : "off")")
        }
    }

    private func read() {
        let provider: any FeatureFlagProvider = flags
        isOn = (try? provider.value(for: checkoutFlag)) ?? checkoutFlag.defaultValue
    }
}
