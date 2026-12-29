import Foundation
import SyzygyFoundation

/// The services the assistant can use.
nonisolated enum AssistantProvider: String, CaseIterable, Codable, Sendable {
    case demo, openAI, claude, custom

    var title: String {
        switch self {
        case .demo: "Demo"
        case .openAI: "OpenAI-style"
        case .claude: "Claude"
        case .custom: "Custom"
        }
    }

    /// What the address field is called, or `nil` when there is none.
    var addressLabel: String? {
        switch self {
        case .openAI: "Base URL"
        case .custom: "URL"
        case .demo, .claude: nil
        }
    }
}

/// The values of "AI Settings" that are not secret. Each provider keeps its own.
nonisolated struct AISettings: Codable, Equatable, Sendable {
    struct Values: Codable, Equatable, Sendable {
        var address = ""
        var model = ""
    }

    var provider = AssistantProvider.demo
    private var openAI = Values(address: "https://api.openai.com/v1")
    private var claude = Values(model: "claude-opus-5-6")
    private var custom = Values()

    subscript(provider: AssistantProvider) -> Values {
        get {
            switch provider {
            case .demo: Values()
            case .openAI: openAI
            case .claude: claude
            case .custom: custom
            }
        }
        set {
            switch provider {
            case .demo: break
            case .openAI: openAI = newValue
            case .claude: claude = newValue
            case .custom: custom = newValue
            }
        }
    }

    /// `https`, or `http` to this device only.
    static func isValidAddress(_ text: String) -> Bool {
        guard !text.contains(where: \.isWhitespace), let url = URL(string: text),
              let host = url.host?.lowercased(), !host.isEmpty,
              url.user == nil, url.password == nil else { return false }
        switch url.scheme?.lowercased() {
        case "https": return true
        case "http": return ["localhost", "127.0.0.1", "::1", "[::1]"].contains(host)
        default: return false
        }
    }
}

/// Keeps the settings in ordinary storage and the keys in secure storage, one entry per provider.
nonisolated struct AISettingsStore: Sendable {
    static let settingsKey = StorageKey<AISettings>(identifier: "ai_settings")

    let plain: any StorageProvider
    let secure: any StorageProvider

    static func keyEntry(for provider: AssistantProvider) -> StorageKey<String> {
        StorageKey(identifier: "api_key.\(provider.rawValue)")
    }

    func settings() async -> AISettings {
        (try? await plain.get(Self.settingsKey)) ?? AISettings()
    }

    func key(for provider: AssistantProvider) async throws -> String? {
        try await secure.get(Self.keyEntry(for: provider))
    }

    /// Saves the key first: when that fails, nothing else is saved.
    func save(_ settings: AISettings, key: String?) async throws {
        if let key {
            try await secure.set(key, for: Self.keyEntry(for: settings.provider))
        }
        try await plain.set(settings, for: Self.settingsKey)
    }

    func removeKey(for provider: AssistantProvider) async throws {
        try await secure.remove(Self.keyEntry(for: provider))
    }
}
