import SwiftUI
import SyzygyCore
import SyzygyFoundation

/// One entry per public SyzygyCore feature. Fakes stand in for clocks and app events.
struct CoreShowcaseView: View {
    var body: some View {
        List {
            CoreErrorEntries()
            CoreConfigurationEntries()
            CoreContainerEntries()
            CoreEventEntries()
            CoreFeatureFlagEntries()
            CoreLifecycleEntries()
            CoreLoggingEntries()
            CoreNavigationEntries()
            CoreSchedulingEntries()
            CoreStateEntries()
            CoreValidationEntries()
            ShowcaseEntry(title: "SyzygyCoreVersion", detail: "The version of the library in this app.") {
                Text(SyzygyCoreVersion.current.description)
            }
        }
        .navigationTitle("Core")
        .navigationBarTitleDisplayMode(.inline)
    }
}
