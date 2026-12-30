import SwiftUI
import SyzygyAI
import SyzygyFoundation
import syzygy_ui_ios

@Observable
final class MemoryShowcase {
    var note = "I like green tea"
    var query = "tea"
    var namespace = "home"
    private(set) var text = "Nothing remembered yet"

    private let memory: any NamespacedMemoryManager = InMemoryMemoryManager()
    private var count = 0

    func remember() async {
        guard !note.isEmpty else { return }
        count += 1
        let turn = ConversationTurn(role: .user, content: note, timestamp: .now())
        let entry = MemoryEntry(
            id: "note-\(count)", content: turn.content, timestamp: turn.timestamp, type: turn.role.rawValue
        )
        try? await memory.addToNamespace(entry: entry, namespace: namespace)
        await recall("")
    }

    /// The short form of the protocol, which always uses the default namespace.
    func countDefault() async {
        let basic: any MemoryManager = memory
        let entries = (try? await basic.retrieve(query: "", limit: 100)) ?? []
        text = "In the default namespace: \(entries.count) notes"
    }

    func search() async {
        await recall(query)
    }

    func forget() async {
        try? await memory.clearNamespace(namespace: namespace)
        await recall("")
    }

    private func recall(_ words: String) async {
        let found = (try? await memory.retrieveFromNamespace(query: words, namespace: namespace, limit: 5)) ?? []
        text = "In \(namespace): " + (found.isEmpty ? "nothing" : found.map(\.content).joined(separator: "; "))
    }
}

struct AIMemoryEntry: ShowcaseItem {
    static let title = "Memory"
    static let detail = "MemoryManager, NamespacedMemoryManager, InMemoryMemoryManager, MemoryEntry and "
        + "ConversationTurn: notes kept in memory, apart for each namespace."

    @State private var demo = MemoryShowcase()

    var content: some View {
        TextInput(label: "Note", text: $demo.note)
        SecondaryButton("Remember") { Task { await demo.remember() } }
        TextInput(label: "Search for", text: $demo.query)
        SecondaryButton("Search") { Task { await demo.search() } }
        SecondaryButton("Count the default namespace") { Task { await demo.countDefault() } }
        SecondaryButton("Forget this namespace") { Task { await demo.forget() } }
        ChoicePicker("Namespace", options: ["home", "work"], selection: $demo.namespace) { $0.capitalized }
        ResultText(demo.text)
    }
}
