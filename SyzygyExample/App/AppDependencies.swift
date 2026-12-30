import Foundation
import SyzygyAI
import SyzygyCore
import SyzygyFoundation
import SyzygyServices

/// The composition root: every layer is set up here, in one order.
/// Logging and configuration, storage and networking, auth, app machinery, AI, then the features.
nonisolated enum AppDependencies {

    /// What this app adds to Base's set-up. Tests replace parts of it.
    struct Options: Sendable {
        /// Answers every request inside the app, whatever server is configured.
        var demoMode = false
        var demoBackend = DemoBackend()
        /// Plain storage, for settings.
        var preferences = UserDefaultsStorageProvider()
        /// Replaces the Keychain for the assistant's keys, for tests.
        var keyStorage: (any StorageProvider)?
        /// How the assistant reaches a real provider. Demo mode never uses it.
        var aiTransport: any AITransport = URLSessionTransport()
        /// What the assistant's theme tool calls.
        var setAppearance: @MainActor @Sendable (Appearance) -> Void = { _ in }
    }

    /// Registers everything. Await it before resolving.
    ///
    /// - Parameters:
    ///   - storage: Replaces the Keychain, for tests.
    ///   - transport: Replaces the real network, for tests. Demo mode never uses it.
    static func makeContainer(
        config: AppConfig = .current,
        isDebugBuild: Bool = AppConfig.isDebugBuild,
        options: Options = Options(),
        storage: (any StorageProvider)? = nil,
        transport: (any NetworkClientProtocol)? = nil
    ) async -> Container {
        let container = Container()
        let mode = AppMode(demoMode: options.demoMode, config: config, isDebugBuild: isDebugBuild)
        await registerInfrastructure(in: container, config: config, isDebugBuild: isDebugBuild)
        await registerData(
            in: container, mode: mode, options: options, storage: storage, transport: transport
        )
        await registerAuth(in: container, mode: mode)
        await registerAppServices(in: container)
        await registerAI(in: container)
        await registerFeatures(in: container, mode: mode, options: options)
        await start(container)
        return container
    }

    /// What has to exist from launch; everything else is created on first use.
    private static func start(_ container: Container) async {
        if let reporter = try? await container.resolve((any CrashReporter).self) {
            UncaughtExceptions.forward(to: reporter)
        }
        // Created now, so that no lifecycle change is missed.
        _ = try? await container.resolve(AppLifecycleTracker.self)
    }

    private static func registerInfrastructure(
        in container: Container,
        config: AppConfig,
        isDebugBuild: Bool
    ) async {
        await container.register(Logger.self, lifetime: .singleton) { _ in
            let logger = Logger()
            // Release builds have no destination, so nothing is printed.
            if isDebugBuild {
                logger.addDestination(ConsoleLogDestination(), minLevel: .debug)
            }
            return logger
        }
        await container.register(ConfigRegistry.self, lifetime: .singleton) { _ in
            let registry = ConfigRegistry(environment: config.environment)
            registry.set(AppConfig.apiBaseURLKey, value: config.apiBaseURL)
            return registry
        }
        await container.register((any CrashReporter).self, lifetime: .singleton) { _ in
            NoOpCrashReporter()
        }
        await container.register((any AnalyticsProvider).self, lifetime: .singleton) { resolver in
            LoggerAnalytics(logger: try await resolver.resolve(Logger.self))
        }
    }

    private static func registerData(
        in container: Container,
        mode: AppMode,
        options: Options,
        storage: (any StorageProvider)?,
        transport: (any NetworkClientProtocol)?
    ) async {
        // Secure storage, for tokens and secrets.
        await container.register((any StorageProvider).self, lifetime: .singleton) { _ in
            storage ?? KeychainStorageProvider(service: secureStorageName(mode == .demo ? "demo" : "session"))
        }
        // Plain storage, for preferences.
        await container.register(UserDefaultsStorageProvider.self, lifetime: .singleton) { _ in
            options.preferences
        }
        await container.register((any NetworkClientProtocol).self, lifetime: .singleton) { resolver in
            if mode == .demo { return options.demoBackend }
            if let transport { return transport }
            return URLSessionNetworkClient(logger: try await resolver.resolve(Logger.self))
        }
        await container.register((any ConnectivityProvider).self, lifetime: .singleton) { _ in
            NWPathConnectivityProvider()
        }
    }

    /// Demo tokens, real tokens and the assistant's keys are kept apart, so that clearing one
    /// leaves the others.
    private static func secureStorageName(_ purpose: String) -> String {
        "\(Bundle.main.bundleIdentifier ?? "app").\(purpose)"
    }

    private static func registerAuth(in container: Container, mode: AppMode) async {
        await container.register(SyzygyAuthProvider.self, lifetime: .singleton) { resolver in
            // Without an https base URL there is no endpoint, so tokens are never refreshed.
            let refresh = mode.baseURL?.isHTTPS == true
                ? mode.url(for: "auth/refresh").map { TokenRefreshConfig(endpoint: $0) }
                : nil
            return SyzygyAuthProvider(
                storage: try await resolver.resolve((any StorageProvider).self),
                refreshConfig: refresh,
                networkClient: try await resolver.resolve((any NetworkClientProtocol).self),
                logger: try await resolver.resolve(Logger.self)
            )
        }
        // Use this client for your own API calls: it adds the access token and refreshes it.
        await container.register(AuthenticatedNetworkClient.self, lifetime: .singleton) { resolver in
            AuthenticatedNetworkClient(
                base: try await resolver.resolve((any NetworkClientProtocol).self),
                auth: try await resolver.resolve(SyzygyAuthProvider.self),
                allowedHosts: mode.baseURL?.host.map { [$0] } ?? []
            )
        }
    }

    private static func registerAppServices(in container: Container) async {
        await container.register(EventBus.self, lifetime: .singleton) { _ in EventBus() }
        await container.register(Router.self, lifetime: .singleton) { _ in Router() }
        await container.register(Navigator.self, lifetime: .singleton) { resolver in
            await Navigator(router: try await resolver.resolve(Router.self))
        }
        await container.register(DefaultScheduler.self, lifetime: .singleton) { _ in DefaultScheduler() }
        await container.register(AppLifecycleTracker.self, lifetime: .singleton) { _ in
            await AppLifecycleTracker.fromNotificationCenter()
        }
        await container.register(InMemoryFeatureFlagProvider.self, lifetime: .singleton) { _ in
            InMemoryFeatureFlagProvider()
        }
    }

    private static func registerAI(in container: Container) async {
        // A stand-in that runs on the device. Nothing is sent anywhere.
        await container.register((any LLMProvider).self, lifetime: .singleton) { _ in
            FakeLLMProvider()
        }
        await container.register((any MemoryManager).self, lifetime: .singleton) { _ in
            InMemoryMemoryManager()
        }
    }

    private static func registerFeatures(in container: Container, mode: AppMode, options: Options) async {
        await container.register(AssistantConfiguration.self, lifetime: .singleton) { resolver in
            let store = AISettingsStore(
                plain: options.preferences,
                secure: options.keyStorage ?? KeychainStorageProvider(service: secureStorageName("ai"))
            )
            let configuration = await AssistantConfiguration(
                isDemoMode: mode == .demo,
                store: store,
                demoProvider: try await resolver.resolve((any LLMProvider).self),
                transport: options.aiTransport
            )
            await configuration.load()
            return configuration
        }
        await container.register(APIClient.self, lifetime: .singleton) { resolver in
            APIClient(mode: mode, network: try await resolver.resolve(AuthenticatedNetworkClient.self))
        }
        await container.register(AuthRepository.self, lifetime: .singleton) { resolver in
            AuthRepository(
                mode: mode,
                provider: try await resolver.resolve(SyzygyAuthProvider.self),
                network: try await resolver.resolve((any NetworkClientProtocol).self),
                crashReporter: try await resolver.resolve((any CrashReporter).self)
            )
        }
        await container.register(SessionModel.self, lifetime: .singleton) { resolver in
            let api = try await resolver.resolve(APIClient.self)
            let assistant = try await resolver.resolve(AssistantConfiguration.self)
            return await SessionModel(
                provider: try await resolver.resolve(SyzygyAuthProvider.self),
                repository: try await resolver.resolve(AuthRepository.self),
                navigator: try await resolver.resolve(Navigator.self),
                assistant: assistant,
                makeUser: { @MainActor in
                    SignedInUser(
                        home: HomeModel(api: api),
                        activity: ActivityModel(api: api),
                        assistant: AssistantModel(configuration: assistant, setAppearance: options.setAppearance)
                    )
                },
                clearShowcase: { await ShowcaseStorage.clear() }
            )
        }
    }
}
