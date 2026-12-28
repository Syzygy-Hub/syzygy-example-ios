import SwiftUI
import SyzygyServices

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

struct ServicesDeviceEntry: View {
    @State private var demo = DeviceShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "DeviceServices: PlatformDeviceProvider",
            detail: "An installation ID kept in the Keychain, and the OS and app versions."
        ) {
            Button("Read device details") { demo.read() }
            Text(demo.text)
        }
    }
}
