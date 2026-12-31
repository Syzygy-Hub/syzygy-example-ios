import SyzygyFoundation

/// The settings kept in ordinary app storage. A missing or unreadable value gives the default.
nonisolated struct AppPreferences: Sendable {
    static let demoModeKey = StorageKey<Bool>(identifier: "demo_mode")
    static let appearanceKey = StorageKey<Appearance>(identifier: "appearance")

    let storage: any StorageProvider

    /// On until it is turned off.
    func demoMode() async -> Bool {
        (try? await storage.get(Self.demoModeKey)) ?? true
    }

    func setDemoMode(_ isOn: Bool) async throws {
        try await storage.set(isOn, for: Self.demoModeKey)
    }

    func appearance() async -> Appearance {
        (try? await storage.get(Self.appearanceKey)) ?? .system
    }

    func setAppearance(_ appearance: Appearance) async throws {
        try await storage.set(appearance, for: Self.appearanceKey)
    }
}
