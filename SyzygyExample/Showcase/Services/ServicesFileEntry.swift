import SwiftUI
import SyzygyServices
import syzygy_ui_ios

@Observable
final class FileShowcase {
    private(set) var text = "No file yet"

    private let files: any FileProvider = FileManagerFileProvider()
    private let url: URL

    init() {
        url = ShowcaseStorage.files
            .appendingPathComponent(UUID().uuidString)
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
            text = files.exists(at: url) ? String(bytes: try files.read(from: url), encoding: .utf8) ?? "" : "No file"
        } catch {
            text = "Failed: \(error.localizedDescription)"
        }
    }
}

struct ServicesFileEntry: ShowcaseItem {
    static let title = "Files"
    static let detail = "FileProvider and FileManagerFileProvider: writes, reads and deletes a file in the "
        + "temporary directory."

    @State private var demo = FileShowcase()

    var content: some View {
        SecondaryButton("Write file") { demo.write() }
        SecondaryButton("Read file") { demo.read() }
        SecondaryButton("Delete file") { demo.delete() }
        ResultText(demo.text)
    }
}
