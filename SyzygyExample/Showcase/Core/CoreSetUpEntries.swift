import SwiftUI
import SyzygyCore
import SyzygyFoundation
import syzygy_ui_ios

struct CoreConfigurationEntry: ShowcaseItem {
    static let title = "Configuration"
    static let detail = "ConfigRegistry and ConfigKey: the environment's value, else the global one, else the default."

    private static let timeout = ConfigKey(name: "timeout", defaultValue: 30)

    @State private var config = ConfigRegistry()
    @State private var environment = SyzygyEnvironment.production
    @State private var value = 30

    var content: some View {
        SecondaryButton("Set 60 for every environment") {
            config.set(Self.timeout, value: 60)
            read()
        }
        SecondaryButton("Set 10 for staging only") {
            config.set(Self.timeout, value: 10, for: .staging)
            read()
        }
        ChoicePicker("Environment", options: [.debug, .staging, .production], selection: $environment) {
            $0.description.capitalized
        }
        .onChange(of: environment) {
            config.switchEnvironment(to: environment)
            read()
        }
        ResultText("Timeout in \(environment): \(value) seconds")
    }

    private func read() {
        value = (try? config.get(Self.timeout)) ?? Self.timeout.defaultValue
    }
}

private nonisolated struct Ticket: Sendable {
    let id = String(UUID().uuidString.prefix(4))
}

struct CoreContainerEntry: ShowcaseItem {
    static let title = "Dependency injection"
    static let detail = "Container and Lifetime: singleton, scoped and transient objects, and child containers."

    @State private var container = Container()
    @State private var lifetime = Lifetime.singleton
    @State private var text = "Nothing resolved yet"

    var content: some View {
        SecondaryButton("Register and resolve") { Task { await resolve() } }
        SecondaryButton("Dispose, then resolve") { Task { await dispose() } }
        ChoicePicker("Lifetime", options: [.singleton, .scoped, .transient], selection: $lifetime) {
            String(describing: $0).capitalized
        }
        ResultText(text)
    }

    private func resolve() async {
        await container.register(Ticket.self, lifetime: lifetime) { _ in Ticket() }
        let child = await container.createChildContainer()
        do {
            let first = try await container.resolve(Ticket.self)
            let second = try await container.resolve(Ticket.self)
            let inChild = try await child.resolve(Ticket.self)
            text = "Ticket: \(first.id), again: \(second.id), in a child: \(inChild.id)"
        } catch {
            text = error.localizedDescription
        }
    }

    private func dispose() async {
        await container.dispose()
        do {
            _ = try await container.resolve(Ticket.self)
        } catch {
            text = "After dispose: \((error as? any SyzygyError)?.message ?? "")"
        }
    }
}

private let checkoutFlag = FeatureFlag(key: "new_checkout", defaultValue: false, description: "The new checkout")

struct CoreFeatureFlagsEntry: ShowcaseItem {
    static let title = "Feature flags"
    static let detail = "FeatureFlag, FeatureFlagProvider and InMemoryFeatureFlagProvider: an override wins over the "
        + "base value, which wins over the default."

    @State private var flags = InMemoryFeatureFlagProvider()
    @State private var isOn = false

    var content: some View {
        SecondaryButton("Set the base value on") { change { flags.setValue(true, for: checkoutFlag) } }
        SecondaryButton("Override off") { change { flags.setOverride(false, for: checkoutFlag) } }
        SecondaryButton("Clear the override") { change { flags.clearOverride(for: checkoutFlag) } }
        ResultText("\(checkoutFlag.description): \(isOn ? "on" : "off")")
    }

    private func change(_ work: () -> Void) {
        work()
        let provider: any FeatureFlagProvider = flags
        isOn = (try? provider.value(for: checkoutFlag)) ?? checkoutFlag.defaultValue
    }
}

struct CoreVersionEntry: ShowcaseItem {
    static let title = "Version"
    static let detail = "SyzygyCoreVersion: the version of the library in this app."

    @State private var isCompared = false

    var content: some View {
        SecondaryButton("Compare with Foundation") { isCompared = true }
        ResultText("Core \(SyzygyCoreVersion.current.description)"
            + (isCompared ? ", Foundation \(SyzygyVersion.current.description)" : ""))
    }
}
