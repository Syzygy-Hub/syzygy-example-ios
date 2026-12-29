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
}

/// The app as it runs: the dependencies of the current mode, and the settings that outlive them.
@Observable
final class AppRuntime {
    /// `nil` while the app starts and while Demo mode changes.
    private(set) var running: RunningApp?
    private(set) var startupFailed = false
    private(set) var appearance = Appearance.system

    @ObservationIgnored private var isBusy = false
    @ObservationIgnored private var lastSave: Task<Void, Never>?
    private let preferences: AppPreferences
    private let makeContainer: (_ demoMode: Bool) async -> Container

    init(preferences: AppPreferences, makeContainer: @escaping (_ demoMode: Bool) async -> Container) {
        self.preferences = preferences
        self.makeContainer = makeContainer
    }

    convenience init() {
        let storage = UserDefaultsStorageProvider()
        self.init(preferences: AppPreferences(storage: storage)) { demoMode in
            await AppDependencies.makeContainer(demoMode: demoMode, preferences: storage)
        }
    }

    func start() async {
        guard running == nil, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        appearance = await preferences.appearance()
        await build(demoMode: await preferences.demoMode())
    }

    /// Changes the mode and builds the dependencies again.
    ///
    /// When it is turned off, the demo session is gone before the new value is saved. If the app is
    /// closed part-way, it starts either in Demo mode or without a demo session, never in between.
    func setDemoMode(_ isOn: Bool) async {
        guard let old = running, !isBusy, isOn != (old.mode == .demo) else { return }
        isBusy = true
        defer { isBusy = false }

        // Closes every screen, which stops its work.
        running = nil
        old.session.stop()
        if !isOn {
            await old.session.signOut()
            // Signing out removed the tokens; this makes sure nothing else is left either.
            try? await old.container.resolve((any StorageProvider).self).clear()
        }
        try? await preferences.setDemoMode(isOn)
        try? await old.container.resolve((any NetworkClientProtocol).self).dispose()
        await old.container.dispose()
        await build(demoMode: isOn)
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

    private func build(demoMode: Bool) async {
        do {
            let container = await makeContainer(demoMode)
            let session = try await container.resolve(SessionModel.self)
            await session.start()
            running = RunningApp(
                container: container,
                mode: session.repository.mode,
                environment: try await container.resolve(ConfigRegistry.self).environment,
                navigator: try await container.resolve(Navigator.self),
                session: session
            )
        } catch {
            startupFailed = true
        }
    }
}
