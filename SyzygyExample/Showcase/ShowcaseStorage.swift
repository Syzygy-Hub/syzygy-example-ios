import Foundation
import SyzygyServices

/// Where the storage and file entries keep what you save in them.
nonisolated enum ShowcaseStorage {
    static let settings = UserDefaultsStorageProvider(
        defaults: UserDefaults(suiteName: "showcase.services") ?? .standard
    )
    static let secure = KeychainStorageProvider(
        service: "dev.syzygy.example.showcase",
        accessibility: KeychainAccessibility.whenUnlockedThisDeviceOnly
    )
    static let files = FileManagerFileProvider().temporaryDirectory.appendingPathComponent("showcase")

    /// Called at sign-out. Each part is cleared even if another one fails.
    static func clear() async {
        try? await settings.clear()
        try? await secure.clear()
        try? FileManager.default.removeItem(at: files)
    }
}
