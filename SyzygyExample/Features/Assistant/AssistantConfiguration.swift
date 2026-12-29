import Observation
import SyzygyAI

/// The provider in use, after Demo mode and missing keys are taken into account.
nonisolated struct AssistantChoice: Equatable, Sendable {
    let provider: AssistantProvider
    let values: AISettings.Values

    init(isDemoMode: Bool, settings: AISettings, savedKeys: Set<AssistantProvider>) {
        let usesDemo = isDemoMode || !savedKeys.contains(settings.provider)
        provider = usesDemo ? .demo : settings.provider
        values = settings[provider]
    }

    var label: String {
        provider == .demo ? "Using: Demo assistant" : "Using: \(provider.title), \(values.model)"
    }
}

/// The saved AI settings, and the provider they lead to.
@Observable
final class AssistantConfiguration {
    let isDemoMode: Bool
    private(set) var settings = AISettings()
    /// Which providers have a key. The keys themselves are read only when a request is sent.
    private(set) var savedKeys: Set<AssistantProvider> = []

    /// Called when messages would go somewhere else than before.
    @ObservationIgnored var onProviderChange: () -> Void = {}

    private let store: AISettingsStore
    private let demoProvider: any LLMProvider
    private let transport: any AITransport

    init(isDemoMode: Bool, store: AISettingsStore, demoProvider: any LLMProvider, transport: any AITransport) {
        self.isDemoMode = isDemoMode
        self.store = store
        self.demoProvider = demoProvider
        self.transport = transport
    }

    var choice: AssistantChoice {
        AssistantChoice(isDemoMode: isDemoMode, settings: settings, savedKeys: savedKeys)
    }

    func load() async {
        settings = await store.settings()
        for provider in AssistantProvider.allCases where provider != .demo {
            if let key = try? await store.key(for: provider), !key.isEmpty { savedKeys.insert(provider) }
        }
    }

    func save(_ newSettings: AISettings) async throws {
        try await store.save(newSettings)
        change { settings = newSettings }
    }

    func saveKey(_ key: String, for provider: AssistantProvider) async throws {
        try await store.saveKey(key, for: provider)
        change { savedKeys.insert(provider) }
    }

    func removeKey(for provider: AssistantProvider) async throws {
        try await store.removeKey(for: provider)
        change { savedKeys.remove(provider) }
    }

    func makeProvider() -> any LLMProvider {
        let choice = choice
        let key: @Sendable () async throws -> String? = { [store] in try await store.key(for: choice.provider) }
        switch choice.provider {
        case .demo:
            return demoProvider
        case .openAI:
            let config = OpenAICompatibleConfig(baseURL: choice.values.address, apiKey: key)
            return OpenAICompatibleProvider(config: config, transport: transport)
        case .claude:
            return ClaudeProvider(config: ClaudeConfig(apiKey: key), transport: transport)
        case .custom:
            return CustomLLMProvider(spec: .template(url: choice.values.address, key: key), transport: transport)
        }
    }

    private func change(_ work: () -> Void) {
        let old = choice
        work()
        let new = choice
        if new.provider != old.provider || new.values.address != old.values.address { onProviderChange() }
    }
}
