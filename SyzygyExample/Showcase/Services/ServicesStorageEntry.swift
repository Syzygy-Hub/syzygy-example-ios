import SwiftUI
import SyzygyFoundation
import SyzygyServices
import syzygy_ui_ios

@Observable
final class PersistenceShowcase {
    private(set) var text = "Nothing read yet"

    private let key = StorageKey<String>(identifier: "showcase.note")
    private let settings: any StorageProvider
    private let secure: any StorageProvider

    init(
        settings: any StorageProvider = ShowcaseStorage.settings,
        secure: any StorageProvider = ShowcaseStorage.secure
    ) {
        self.settings = settings
        self.secure = secure
    }

    func save(_ value: String) async {
        await run("Saved") {
            try await settings.set(value, for: key)
            try await secure.set(value, for: key)
        }
    }

    func read() async {
        do {
            let plain = try await settings.get(key) ?? "nothing"
            let secret = try await secure.get(key) ?? "nothing"
            text = "Defaults: \(plain)\nKeychain: \(secret)"
        } catch {
            text = message(error)
        }
    }

    /// The note is text, so reading it as a number fails and says why.
    func readAsNumber() async {
        do {
            _ = try await settings.get(StorageKey<Int>(identifier: key.identifier))
            text = "Save something first"
        } catch SyzygyStorageError.decodingFailed(let cause as StorageServiceError) {
            text = "\(cause.code.rawValue): \(cause.message)"
        } catch {
            text = message(error)
        }
    }

    func clear() async {
        await run("Cleared") {
            try await settings.clear()
            try await secure.clear()
        }
    }

    private func run(_ done: String, _ work: () async throws -> Void) async {
        do {
            try await work()
            text = done
        } catch {
            text = message(error)
        }
    }

    private func message(_ error: any Error) -> String {
        "Failed: \((error as? any SyzygyError)?.message ?? error.localizedDescription)"
    }
}

struct ServicesStorageEntry: ShowcaseItem {
    static let title = "Storage"
    static let detail = "UserDefaultsStorageProvider, KeychainStorageProvider, KeychainAccessibility and "
        + "StorageServiceError. Clear removes only what these two wrote."

    @State private var demo = PersistenceShowcase()
    @State private var note = "Hello"

    var content: some View {
        TextInput(label: "Value", text: $note)
        SecondaryButton("Save") { Task { await demo.save(note) } }
        SecondaryButton("Read") { Task { await demo.read() } }
        SecondaryButton("Read as a number") { Task { await demo.readAsNumber() } }
        SecondaryButton("Clear") { Task { await demo.clear() } }
        ResultText(demo.text)
    }
}
