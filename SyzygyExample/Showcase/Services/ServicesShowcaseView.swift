import SwiftUI

/// One entry per SyzygyServices module, plus redaction and online/offline. Everything runs against
/// the app's own fakes or a demo server inside the app; no request leaves the device.
///
/// `SyzygyServicesTesting` is for test targets and is not linked into the app.
struct ServicesShowcaseView: View {
    var body: some View {
        List {
            ServicesConnectivityEntry()
            ServicesNetworkingEntry()
            ServicesRedactionEntry()
            ServicesAuthEntry()
            ServicesPersistenceEntry()
            ServicesFileEntry()
            ServicesDeviceEntry()
            ServicesPushEntry()
            ServicesRemoteConfigEntry()
            ServicesAnalyticsEntry()
            ServicesCrashEntry()
            ServicesWebSocketEntry()
        }
        .navigationTitle("Services")
        .navigationBarTitleDisplayMode(.inline)
    }
}
