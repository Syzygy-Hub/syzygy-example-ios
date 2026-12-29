import Foundation
import SyzygyAI
import SyzygyCore
import SyzygyFoundation
import SyzygyServices
import Testing
@testable import SyzygyExample

@MainActor
struct AISettingsTests {
    /// Made up. No real service is called.
    nonisolated private static let key = "made-up-key-1234"

    @Test(arguments: AssistantProvider.allCases, [true, false])
    func providerChoice(provider: AssistantProvider, hasKey: Bool) {
        var settings = AISettings()
        settings.provider = provider
        settings[provider].model = "m1"
        let keys: Set<AssistantProvider> = hasKey ? [provider] : []

        let demo = AssistantChoice(isDemoMode: true, settings: settings, savedKeys: keys)
        #expect(demo.provider == .demo && demo.label == "Using: Demo assistant")

        let real = AssistantChoice(isDemoMode: false, settings: settings, savedKeys: keys)
        if hasKey, provider != .demo {
            #expect(real.provider == provider)
            #expect(real.label == "Using: \(provider.title), m1")
        } else {
            #expect(real.provider == .demo)
        }
    }

    @Test func startingValues() {
        let settings = AISettings()
        #expect(settings.provider == .demo)
        #expect(settings[.openAI] == .init(address: "https://api.openai.com/v1", model: ""))
        #expect(settings[.claude] == .init(address: "", model: "claude-opus-5-6"))
        #expect(settings[.custom] == .init())
        #expect(AssistantProvider.allCases.map(\.title) == ["Demo", "OpenAI-style", "Claude", "Custom"])
    }

    @Test func addresses() {
        for good in ["https://h.test/v1", "HTTPS://h.test", "http://localhost:80/v1", "http://127.0.0.1", "http://[::1]/x"] {
            #expect(AISettings.isValidAddress(good), "\(good)")
        }
        for bad in ["", "h.test", "http://h.test", "https://", "ftp://h.test", "https://u:p@h.test", "https://h .test"] {
            #expect(!AISettings.isValidAddress(bad), "\(bad)")
        }
    }

    @Test func savingNeedsAModelAndAnAddress() async throws {
        let app = try await TestApp(demoMode: false)
        let configuration = try #require(await app.launch().running).assistant
        let form = AISettingsForm(configuration: configuration)
        form.provider = .custom
        form.key = Self.key

        await form.save()
        #expect(form.modelError == "Enter a model.")
        #expect(form.addressError == "Enter a valid https address.")
        #expect(configuration.settings == AISettings() && configuration.savedKeys.isEmpty)

        form.address = " https://h.test/chat "
        form.model = " m1 "
        await form.save()
        #expect(form.notice == .saved)
        #expect(configuration.settings[.custom] == .init(address: "https://h.test/chat", model: "m1"))
        #expect(configuration.choice.label == "Using: Custom, m1")
    }

    @Test func theKeyIsKeptInSecureStorageOnlyAndNeverShown() async throws {
        let app = try await TestApp(demoMode: false)
        let runtime = await app.launch()
        let configuration = try #require(runtime.running).assistant
        let form = AISettingsForm(configuration: configuration)
        form.provider = .claude
        form.key = Self.key
        await form.save()

        #expect(form.key.isEmpty)
        #expect(form.hasSavedKey)
        #expect(try await app.keyStorage.get(AISettingsStore.keyEntry(for: .claude)) == Self.key)
        #expect(try await app.keyStorage.get(AISettingsStore.keyEntry(for: .openAI)) == nil)
        let plain = try #require(try await app.settings.get(AISettingsStore.settingsKey))
        #expect(!String(describing: plain).contains(Self.key))
        #expect(!String(reflecting: configuration.settings).contains(Self.key))
        #expect(!configuration.choice.label.contains(Self.key))

        // It is still there after a restart, and a new save without a key keeps it.
        let later = try #require(await app.launch().running).assistant
        #expect(later.choice.provider == .claude)
        let second = AISettingsForm(configuration: later)
        #expect(second.key.isEmpty && second.hasSavedKey)
        second.model = "m2"
        await second.save()
        #expect(later.choice.label == "Using: Claude, m2")
        #expect(try await app.keyStorage.get(AISettingsStore.keyEntry(for: .claude)) == Self.key)
    }

    @Test func eachProviderKeepsItsOwnValuesAndATypedKeyIsNotCarriedOver() async throws {
        let app = try await TestApp(demoMode: false)
        let configuration = try #require(await app.launch().running).assistant
        let form = AISettingsForm(configuration: configuration)
        form.provider = .openAI
        form.model = "m1"
        form.key = Self.key
        await form.save()

        form.provider = .claude
        form.key = "typed"
        form.provider = .openAI

        #expect(form.key.isEmpty)
        #expect(form.model == "m1" && form.address == "https://api.openai.com/v1")
        form.provider = .claude
        #expect(form.model == "claude-opus-5-6" && !form.hasSavedKey)
    }

    @Test func removingTheKeyGoesBackToTheDemoAssistant() async throws {
        let app = try await TestApp(demoMode: false)
        let configuration = try #require(await app.launch().running).assistant
        let form = try await saveClaude(in: configuration)

        await form.removeKey()

        #expect(!form.hasSavedKey)
        #expect(configuration.choice.provider == .demo)
        #expect(try await app.keyStorage.get(AISettingsStore.keyEntry(for: .claude)) == nil)
    }

    @Test func aFailingKeychainSavesNothing() async throws {
        let app = try await TestApp(demoMode: false, keyStorage: BrokenStorage())
        let configuration = try #require(await app.launch().running).assistant
        let form = try await saveClaude(in: configuration)

        #expect(form.notice == .failed("The key could not be saved, so nothing was saved."))
        #expect(configuration.settings == AISettings() && configuration.savedKeys.isEmpty)
        #expect(try await app.settings.get(AISettingsStore.settingsKey) == nil)
    }

    @Test func whenOnlyTheSettingsFailTheKeyIsKeptAndTheMessageSaysSo() async throws {
        let secure = MemoryStorage()
        let configuration = AssistantConfiguration(
            isDemoMode: false, store: AISettingsStore(plain: BrokenStorage(), secure: secure),
            demoProvider: FakeLLMProvider(delayMs: 0), transport: ScriptedTransport()
        )
        let form = try await saveClaude(in: configuration)

        #expect(form.notice == .failed("The settings could not be saved. Please try again."))
        #expect(form.key.isEmpty && form.hasSavedKey)
        #expect(try await secure.get(AISettingsStore.keyEntry(for: .claude)) == Self.key)
        #expect(configuration.settings == AISettings())
    }

    @Test func changingTheProviderClearsTheChatButANewModelDoesNot() async throws {
        let app = try await TestApp(demoMode: false, server: ScriptedServer(["/auth/login": .tokens()]))
        let runtime = await app.launch()
        try await runtime.signIn()
        let model = try #require(runtime.session?.user).assistant
        let configuration = try #require(runtime.running).assistant
        model.input = "hi"
        model.send()
        await model.wait()
        #expect(model.messages.count == 2)

        let form = try await saveClaude(in: configuration)
        #expect(model.messages.isEmpty)

        model.input = "hi"
        model.send()
        await model.wait()
        form.model = "m2"
        await form.save()
        #expect(model.messages.count == 1)
        await form.removeKey()
        #expect(model.messages.isEmpty)
    }

    /// Even with a key saved, nothing may leave the device.
    @Test func demoModeNeverUsesARealProvider() async throws {
        let app = try await TestApp()
        let runtime = await app.launch()
        try await runtime.signIn()
        let form = try await saveClaude(in: try #require(runtime.running).assistant)
        #expect(form.notice == .saved)
        let model = try #require(runtime.session?.user).assistant
        model.input = "hi"
        model.send()
        await model.wait()

        #expect(model.messages.last?.text == "This is a demo reply. No AI service is connected.")
        #expect(app.aiTransport.requests.isEmpty)
        await runtime.session?.signOut()
        await runtime.setDemoMode(false)
        #expect(runtime.running?.assistant.choice.provider == .claude)
    }

    @Test(arguments: [
        (AssistantProvider.openAI, "https://h.test/v1/chat/completions", "Authorization", "Bearer "),
        (.claude, "https://api.anthropic.com/v1/messages", "x-api-key", ""),
        (.custom, "https://h.test/v1", "Authorization", "Bearer ")
    ])
    func anErrorNeverShowsTheKey(
        provider: AssistantProvider, url: String, header: String, scheme: String
    ) async throws {
        let transport = ScriptedTransport(status: 401, #"{"error":{"message":"Bad key \#(Self.key)"}}"#)
        let (model, logs) = try await chat(provider, transport)
        #expect(!logs.lines.isEmpty)

        let request = try #require(transport.requests.first)
        #expect(request.url.absoluteString == url)
        #expect(request.headers[header] == scheme + Self.key)
        #expect(String(bytes: request.body, encoding: .utf8)?.contains(Self.key) == false)
        let error = try #require(model.error)
        #expect(error.code == .authentication)
        #expect(!error.message.contains(Self.key) && !String(describing: error).contains(Self.key))
        #expect(!logs.lines.joined().contains(Self.key))
    }

    @Test func theCustomTemplateSpeaksItsFormat() async throws {
        let transport = ScriptedTransport(status: 200, """
            data: {"text":"Hello "}

            data: {"text":"there."}

            data: [DONE]


            """)
        let (model, _) = try await chat(.custom, transport)

        #expect(model.error == nil)
        #expect(model.messages.map(\.text) == ["hi", "Hello there."])
        let body = try #require(transport.requests.first).body
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(Set(json.keys) == ["model", "messages", "stream"])
        #expect(json["model"] as? String == "m1" && json["stream"] as? Bool == true)
        #expect(json["messages"] as? [[String: String]] == [["role": "user", "content": "hi"]])
    }

    @Test func theCustomTemplateReadsAWholeReply() async throws {
        let spec = CustomLLMSpec.template(url: "https://h.test") { Self.key }
        #expect(try spec.parseResponse(Data(#"{"text":"Hi"}"#.utf8)).content == "Hi")
    }

    @Test(.enabled("The Keychain needs a signed build") { await keychainIsAvailable() })
    func keysWorkWithTheRealKeychain() async throws {
        let store = AISettingsStore(
            plain: MemoryStorage(), secure: KeychainStorageProvider(service: "test-\(UUID().uuidString)")
        )
        try await store.saveKey(Self.key, for: .claude)
        #expect(try await store.key(for: .claude) == Self.key)
        try await store.removeKey(for: .claude)
        #expect(try await store.key(for: .claude) == nil)
    }

    // MARK: - Set-up

    @discardableResult
    private func saveClaude(in configuration: AssistantConfiguration) async throws -> AISettingsForm {
        let form = AISettingsForm(configuration: configuration)
        form.provider = .claude
        form.key = Self.key
        await form.save()
        return form
    }

    /// Saves a key for a real provider, asks "hi", and returns the chat and what the app logged.
    private func chat(
        _ provider: AssistantProvider, _ transport: ScriptedTransport
    ) async throws -> (AssistantModel, LogRecorder) {
        let server = ScriptedServer(["/auth/login": .tokens()])
        let app = try await TestApp(demoMode: false, server: server, aiTransport: transport)
        let runtime = await app.launch()
        let running = try #require(runtime.running)
        let logs = LogRecorder()
        let logger = try await running.container.resolve(Logger.self)
        logger.addDestination(logs, minLevel: .debug)
        logger.log(.debug, "recording")
        try await runtime.signIn()

        let form = AISettingsForm(configuration: running.assistant)
        form.provider = provider
        form.address = "https://h.test/v1"
        form.model = "m1"
        form.key = Self.key
        await form.save()
        let model = try #require(runtime.session?.user).assistant
        model.input = "hi"
        model.send()
        await model.wait()
        return (model, logs)
    }
}

/// Keeps everything the app's logger writes.
nonisolated private final class LogRecorder: LogDestination, @unchecked Sendable {
    private let lock = NSLock()
    private var written: [String] = []

    var lines: [String] { lock.withLock { written } }

    func write(
        message: String, level: LogLevel, metadata: [String: String],
        timestamp: SyzygyTimestamp?, error: (any Error)?
    ) {
        lock.withLock { written.append("\(message) \(metadata) \(String(describing: error))") }
    }
}
