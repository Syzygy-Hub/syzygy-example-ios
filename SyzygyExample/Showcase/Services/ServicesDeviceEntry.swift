import SwiftUI
import SyzygyServices
import syzygy_ui_ios

@Observable
final class DeviceShowcase {
    private(set) var text = "Not read yet"

    private let device: any DeviceProvider

    init(device: any DeviceProvider = PlatformDeviceProvider()) {
        self.device = device
    }

    func read() {
        text = """
        ID: \(device.deviceId)
        Platform: \(device.platform), \(device.osVersion)
        App version: \(device.appVersion)
        Simulator: \(device.isSimulator ? "yes" : "no")
        """
    }
}

struct ServicesDeviceEntry: ShowcaseItem {
    static let title = "Device"
    static let detail = "DeviceProvider and PlatformDeviceProvider: an installation ID kept in the Keychain, "
        + "and the OS and app versions."

    @State private var demo = DeviceShowcase()

    var content: some View {
        SecondaryButton("Read device details") { demo.read() }
        ResultText(demo.text)
    }
}
