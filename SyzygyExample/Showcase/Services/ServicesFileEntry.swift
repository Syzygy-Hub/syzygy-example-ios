import SwiftUI
import SyzygyServices

@Observable
final class FileShowcase {
    private(set) var text = "No file yet"

    private let files = FileManagerFileProvider()
    private let url: URL

    init() {
        url = files.temporaryDirectory
            .appendingPathComponent("showcase-\(UUID().uuidString)")
            .appendingPathComponent("note.txt")
    }

    func write() {
        run { try files.write(Data("Written by the showcase".utf8), to: url) }
    }

    func read() {
        run {}
    }

    func delete() {
        run { try files.delete(at: url) }
    }

    private func run(_ work: () throws -> Void) {
        do {
            try work()
            text = files.exists(at: url) ? String(decoding: try files.read(from: url), as: UTF8.self) : "No file"
        } catch {
            text = "Failed: \(error.localizedDescription)"
        }
    }
}

struct ServicesFileEntry: View {
    @State private var demo = FileShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "FileManagement: FileManagerFileProvider",
            detail: "Writes, reads and deletes a file in the temporary directory."
        ) {
            Button("Write file") { demo.write() }
            Button("Read file") { demo.read() }
            Button("Delete file") { demo.delete() }
            Text(demo.text)
        }
    }
}
