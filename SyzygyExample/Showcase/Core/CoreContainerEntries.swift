import SwiftUI
import SyzygyCore

private nonisolated struct Ticket: Sendable {
    let id = String(UUID().uuidString.prefix(4))
}

struct CoreContainerEntries: View {
    @State private var container = Container()
    @State private var lifetime = Lifetime.singleton
    @State private var text = "Nothing resolved yet"

    var body: some View {
        ShowcaseEntry(
            title: "Container / Lifetime",
            detail: "Dependency injection with singleton, scoped and transient lifetimes and child containers."
        ) {
            Picker("Lifetime", selection: $lifetime) {
                Text("singleton").tag(Lifetime.singleton)
                Text("scoped").tag(Lifetime.scoped)
                Text("transient").tag(Lifetime.transient)
            }
            .pickerStyle(.segmented)
            Button("Register and resolve") { Task { await resolve() } }
            Button("Dispose, then resolve") { Task { await dispose() } }
            Text(text)
        }
    }

    private func resolve() async {
        await container.register(Ticket.self, lifetime: lifetime) { _ in Ticket() }
        let child = await container.createChildContainer()
        do {
            let first = try await container.resolve(Ticket.self)
            let second = try await container.resolve(Ticket.self)
            let inChild = try await child.resolve(Ticket.self)
            text = "parent: \(first.id), again: \(second.id), child: \(inChild.id)"
        } catch {
            text = "\(error)"
        }
    }

    private func dispose() async {
        await container.dispose()
        do {
            _ = try await container.resolve(Ticket.self)
        } catch {
            text = "After dispose: \(error)"
        }
    }
}
