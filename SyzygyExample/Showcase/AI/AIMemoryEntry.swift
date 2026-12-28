import SwiftUI
import SyzygyAI
import SyzygyFoundation

@Observable
final class MemoryShowcase {
    var note = "I like green tea"
    var question = "tea"
    private(set) var remembered: [String] = []
    private(set) var found: [String] = []

    private let memory = InMemoryMemoryManager()
    private let documents = InMemoryRAGProvider()
    private var count = 0

    func remember() async {
        guard !note.isEmpty else { return }
        count += 1
        let entry = MemoryEntry(id: "note-\(count)", content: note, timestamp: .now(), type: "note")
        try? await memory.add(entry)
        note = ""
    }

    func search() async {
        await documents.add(id: "tea", text: "Green tea is brewed below boiling.")
        await documents.add(id: "coffee", text: "Coffee is brewed just below boiling.")
        await documents.add(id: "sky", text: "A syzygy is an alignment of three bodies.")
        let notes = (try? await memory.retrieve(query: question, limit: 5)) ?? []
        remembered = notes.map(\.content)
        let chunks = (try? await documents.retrieve(question)) ?? []
        found = chunks.map { "\($0.id ?? "") \(Int(($0.score * 100).rounded()))%" }
    }
}

struct AIMemoryEntry: View {
    @State private var demo = MemoryShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Memory and search: InMemoryMemoryManager, InMemoryRAGProvider",
            detail: "Keeps notes and searches three built-in documents, all in memory."
        ) {
            TextField("Note", text: $demo.note)
            Button("Remember") { Task { await demo.remember() } }
                .buttonStyle(.borderless)
            TextField("Search for", text: $demo.question)
            Button("Search") { Task { await demo.search() } }
                .buttonStyle(.borderless)
            Text("Notes: \(demo.remembered.isEmpty ? "none" : demo.remembered.joined(separator: "; "))")
            Text("Documents: \(demo.found.isEmpty ? "none" : demo.found.joined(separator: ", "))")
        }
    }
}
