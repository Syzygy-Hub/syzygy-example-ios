import Observation
import SyzygyCore
import SyzygyFoundation
import SyzygyServices

/// One set of dependencies. It is replaced as a whole when Demo mode changes.
struct RunningApp {
    let container: Container
    let mode: AppMode
    let environment: SyzygyEnvironment
    let navigator: Navigator
    let session: SessionModel
    let assistant: AssistantConfiguration
}

/// The app as it runs: the dependencies of the current mode, and the settings that outlive them.
@Observable
final class AppRuntime {
    /// `nil` while the app starts and while Demo mode changes.
    private(set) var running: RunningApp?
    private(set) var startupFailed = false
    /// Set when the new value could not be saved, so the app stayed in its old mode.
    var switchFailed = false
    private(set) var appearance = Appearance.system

    @ObservationIgnored private var isBusy = false
    @ObservationIgnored private var lastSave: Task<Void, Never>?
    private let preferences: AppPreferences
    private let makeContainer: MakeContainer

    typealias SetAppearance = @MainActor @Sendable (Appearance) -> Void
    typealias MakeContainer = (_ demoMode: Bool, _ setAppearance: @escaping SetAppearance) async -> Container

    init(preferences: AppPreferences, makeContainer: @escaping MakeContainer) {
        self.preferences = preferences
        self.makeContainer = makeContainer
    }

    convenience init() {
        let storage = UserDefaultsStorageProvider()
        self.init(preferences: AppPreferences(storage: storage)) { demoMode, setAppearance in
            await AppDependencies.makeContainer(options: AppDependencies.Options(
                demoMode: demoMode, preferences: storage, setAppearance: setAppearance
            ))
        }
    }

    func start() async {
        guard running == nil, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        appearance = await preferences.appearance()
        await run(await newContainer(demoMode: await preferences.demoMode()))
    }

    /// Changes the mode and builds the dependencies again.
    ///
    /// When it is turned off, the demo session is gone before the new value is saved. If the app is
    /// closed part-way, it starts either in Demo mode or without a demo session, never in between.
    /// When the value cannot be saved, the app stays in its old mode and `switchFailed` is set.
    func setDemoMode(_ isOn: Bool) async {
        guard let old = running, !isBusy, isOn != (old.mode == .demo) else { return }
        isBusy = true
        defer { isBusy = false }
        switchFailed = false

        // Closes every screen, which stops its work.
        running = nil
        old.session.stop()
        if !isOn {
            await old.session.signOut()
            // Signing out removed the tokens; this makes sure nothing else is left either.
            await clearSecureStorage(of: old.container)
            switchFailed = await !save(demoMode: false)
        }
        try? await old.container.resolve((any NetworkClientProtocol).self).dispose()
        await old.container.dispose()

        // After a failed save this is the old mode again.
        var container = await newContainer(demoMode: isOn != switchFailed)
        if isOn {
            // In case removing the last demo session failed when Demo mode was turned off.
            await clearSecureStorage(of: container)
            switchFailed = await !save(demoMode: true)
            if switchFailed { container = await newContainer(demoMode: false) }
        }
        await run(container)
    }

    private func save(demoMode: Bool) async -> Bool {
        do {
            try await preferences.setDemoMode(demoMode)
            return true
        } catch {
            return false
        }
    }

    func setAppearance(_ newValue: Appearance) {
        appearance = newValue
        // One after the other, so that the last choice is the one kept.
        lastSave = Task { [preferences, lastSave] in
            await lastSave?.value
            try? await preferences.setAppearance(newValue)
        }
    }

    /// Waits until the chosen appearance has been saved.
    func waitForSave() async {
        await lastSave?.value
    }

    private func newContainer(demoMode: Bool) async -> Container {
        await makeContainer(demoMode) { [weak self] in self?.setAppearance($0) }
    }

    private func clearSecureStorage(of container: Container) async {
        try? await container.resolve((any StorageProvider).self).clear()
    }

    private func run(_ container: Container) async {
        do {
            let session = try await container.resolve(SessionModel.self)
            await session.start()
            running = RunningApp(
                container: container,
                mode: session.repository.mode,
                environment: try await container.resolve(ConfigRegistry.self).environment,
                navigator: try await container.resolve(Navigator.self),
                session: session,
                assistant: try await container.resolve(AssistantConfiguration.self)
            )
        } catch {
            startupFailed = true
        }
    }
}
