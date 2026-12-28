import SwiftUI
import SyzygyCore
import SyzygyFoundation

private let timeoutKey = ConfigKey(name: "timeout", defaultValue: 30)

struct CoreConfigurationEntries: View {
    @State private var config = ConfigRegistry()
    @State private var environment = SyzygyEnvironment.production
    @State private var value = 30

    var body: some View {
        ShowcaseEntry(
            title: "ConfigRegistry / ConfigKey",
            detail: "Typed settings: the environment's value, else the global one, else the default."
        ) {
            Picker("Environment", selection: $environment) {
                Text("debug").tag(SyzygyEnvironment.debug)
                Text("staging").tag(SyzygyEnvironment.staging)
                Text("production").tag(SyzygyEnvironment.production)
            }
            .onChange(of: environment) {
                config.switchEnvironment(to: environment)
                read()
            }
            Button("Set 60 for every environment") {
                config.set(timeoutKey, value: 60)
                read()
            }
            Button("Set 10 for staging only") {
                config.set(timeoutKey, value: 10, for: .staging)
                read()
            }
            Text("timeout in \(config.environment.rawValue): \(value)")
        }
    }

    private func read() {
        value = (try? config.get(timeoutKey)) ?? timeoutKey.defaultValue
    }
}
