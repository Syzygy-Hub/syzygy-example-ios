import SwiftUI

/// One entry per item SyzygyUI 3.5.7 adds. Everything runs against the app's own fakes or a
/// server inside the app; no request leaves the device.
struct UIShowcaseView: View {
    var body: some View {
        List {
            UIFormsEntry()
            UIErrorViewEntry()
            UIOfflineBannerEntry()
            UILoadStateEntry()
            UIDatesEntry()
            UIPagedListEntry()
            UITrackingEntry()
            UIImagesEntry()
            UIPhoneEntry()
        }
        .navigationTitle("UI")
        .navigationBarTitleDisplayMode(.inline)
    }
}
