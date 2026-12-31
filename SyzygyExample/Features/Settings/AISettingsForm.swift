import Foundation
import Observation

/// What is being edited on "AI Settings". Nothing is used until it is saved.
@Observable
final class AISettingsForm {
    enum Notice: Equatable {
        case saved
        case failed(String)
    }

    var provider: AssistantProvider {
        didSet {
            guard provider != oldValue else { return }
            // A typed key belongs to the provider it was typed for.
            key = ""
            clearMessages()
        }
    }
    var key = ""
    private(set) var modelError: String?
    private(set) var addressError: String?
    private(set) var notice: Notice?

    private var draft: AISettings
    private let configuration: AssistantConfiguration

    init(configuration: AssistantConfiguration) {
        self.configuration = configuration
        draft = configuration.settings
        provider = configuration.settings.provider
    }

    var address: String {
        get { draft[provider].address }
        set { draft[provider].address = newValue }
    }

    var model: String {
        get { draft[provider].model }
        set { draft[provider].model = newValue }
    }

    var hasSavedKey: Bool { configuration.savedKeys.contains(provider) }

    func save() async {
        clearMessages()
        // Only the provider on screen is saved; edits to another one stay in the form.
        var settings = configuration.settings
        settings.provider = provider
        settings[provider] = AISettings.Values(address: trimmed(address), model: trimmed(model))
        if provider != .demo {
            modelError = settings[provider].model.isEmpty ? "Enter a model." : nil
            let needsAddress = provider.addressLabel != nil
            addressError = needsAddress && !AISettings.isValidAddress(settings[provider].address)
                ? "Enter a valid https address." : nil
        }
        guard modelError == nil, addressError == nil else { return }

        // The key goes first: when it cannot be saved, nothing else is.
        let newKey = trimmed(key)
        if !newKey.isEmpty {
            do {
                try await configuration.saveKey(newKey, for: provider)
                key = ""
            } catch {
                notice = .failed("The key could not be saved, so nothing was saved.")
                return
            }
        }
        do {
            try await configuration.save(settings)
            notice = .saved
        } catch {
            notice = .failed("The settings could not be saved. Please try again.")
        }
    }

    func removeKey() async {
        clearMessages()
        do {
            try await configuration.removeKey(for: provider)
        } catch {
            notice = .failed("The key could not be removed.")
        }
    }

    private func clearMessages() {
        modelError = nil
        addressError = nil
        notice = nil
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
