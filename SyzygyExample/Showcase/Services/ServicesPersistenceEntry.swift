import SwiftUI
import SyzygyFoundation
import SyzygyServices

@Observable
final class PersistenceShowcase {
    private(set) var text = "Nothing read yet"

    private let key = StorageKey<String>(identifier: "showcase.note")
    private let settings: any StorageProvider
    private let secure: any StorageProvider

    init(
        settings: any StorageProvider = UserDefaultsStorageProvider(
            defaults: UserDefaults(suiteName: "showcase.services") ?? .standard
        ),
        secure: any StorageProvider = KeychainStorageProvider(service: "dev.syzygy.example.showcase")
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

struct ServicesPersistenceEntry: View {
    @State private var demo = PersistenceShowcase()
    @State private var note = "Hello"

    var body: some View {
        ShowcaseEntry(
            title: "Persistence: UserDefaults and Keychain storage",
            detail: "Saves a value in both, on this device. Clear removes only what these two wrote."
        ) {
            TextField("Value", text: $note)
            Button("Save") { Task { await demo.save(note) } }
            Button("Read") { Task { await demo.read() } }
            Button("Clear") { Task { await demo.clear() } }
            Text(demo.text)
        }
    }
}
