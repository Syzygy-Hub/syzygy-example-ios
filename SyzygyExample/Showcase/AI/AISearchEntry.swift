import SwiftUI
import SyzygyAI
import syzygy_ui_ios

/// A tiny stand-in for a real embedding service: how often each vowel occurs.
nonisolated struct VowelEmbeddings: EmbeddingProvider {
    func embed(_ text: String) async throws -> Embedding {
        let values = "aeiou".map { vowel in Float(text.lowercased().filter { $0 == vowel }.count) }
        return Embedding(values: values, dimensions: values.count)
    }
}

@Observable
final class SearchShowcase {
    var question = "brewed tea"
    var bestOnly = false
    private(set) var found: [String] = []
    private(set) var embedding = "Not made yet"

    private let documents = InMemoryRAGProvider()

    func search() async {
        await documents.add(id: "tea", text: "Green tea is brewed below boiling.")
        await documents.add(id: "coffee", text: "Coffee is brewed just below boiling.")
        await documents.add(id: "sky", text: "A syzygy is an alignment of three bodies.")
        let provider: any RAGProvider = documents
        let options = RAGOptions(scoreThreshold: bestOnly ? 0.9 : nil, maxResults: 3)
        let chunks: [RAGChunk] = (try? await provider.retrieve(question, options: options)) ?? []
        found = chunks.map { "\($0.id ?? "") \(Int(($0.score * 100).rounded()))%" }
    }

    func embed() async {
        let provider: any EmbeddingProvider = VowelEmbeddings()
        guard let result = try? await provider.embed(question) else { return }
        embedding = "\(result.dimensions) numbers: " + result.values.map { "\(Int($0))" }.joined(separator: ", ")
    }
}

struct AISearchEntry: ShowcaseItem {
    static let title = "Search"
    static let detail = "RAGProvider, InMemoryRAGProvider, RAGOptions and RAGChunk search three built-in documents; "
        + "EmbeddingProvider and Embedding, with a stand-in service."

    @State private var demo = SearchShowcase()

    var content: some View {
        TextInput(label: "Question", text: $demo.question)
        SecondaryButton("Search") { Task { await demo.search() } }
        ToggleSwitch(label: "Best matches only", isOn: $demo.bestOnly)
        ResultText("Found: \(demo.found.isEmpty ? "nothing yet" : demo.found.joined(separator: ", "))")
        SecondaryButton("Turn the question into an embedding") { Task { await demo.embed() } }
        ResultText("Embedding: \(demo.embedding)")
    }
}
