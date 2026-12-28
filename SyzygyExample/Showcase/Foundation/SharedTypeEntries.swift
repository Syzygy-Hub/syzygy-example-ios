import SwiftUI
import SyzygyFoundation

struct SharedTypeEntries: View {
    var body: some View {
        ConfigurationEntry()
        VersionEntry()
    }
}

nonisolated private struct ShowcaseConfiguration: SyzygyConfiguration {
    let environment: SyzygyEnvironment
    let baseURL = "https://fake.invalid"
    let buildInfo = SyzygyBuildInfo(
        appName: "SyzygyExample", bundleId: "com.syzygyhub.example", buildNumber: "1", version: "3.5.7"
    )
    let version = SyzygyVersion.current
}

private struct ConfigurationEntry: View {
    @State private var environment = SyzygyEnvironment.debug

    var body: some View {
        ShowcaseEntry(
            title: "SyzygyConfiguration / SyzygyEnvironment / SyzygyBuildInfo",
            detail: "What an app tells the libraries about itself. Sample values."
        ) {
            Picker("Environment", selection: $environment) {
                ForEach([SyzygyEnvironment.debug, .staging, .production], id: \.self) {
                    Text($0.description).tag($0)
                }
            }
            let configuration = ShowcaseConfiguration(environment: environment)
            Text("\(configuration.buildInfo.appName) \(configuration.buildInfo.version), "
                + "production: \(String(configuration.environment.isProduction))")
        }
    }
}

private struct VersionEntry: View {
    @State private var minor = 0

    var body: some View {
        ShowcaseEntry(title: "SyzygyVersion", detail: "A comparable semantic version.") {
            Stepper("Compare with 3.\(minor).0", value: $minor, in: 0...9)
            let other = SyzygyVersion(3, minor, 0)
            Text("Foundation \(SyzygyVersion.current.description) is "
                + (SyzygyVersion.current < other ? "older" : "newer"))
        }
    }
}
