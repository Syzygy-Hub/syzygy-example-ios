import SwiftUI
import SyzygyCore
import SyzygyFoundation

private nonisolated struct Unregistered: Sendable {}
private nonisolated struct SelfDependent: Sendable {}

private func summary(_ error: any Error) -> String {
    guard let error = error as? any SyzygyError else { return "\(error)" }
    return "\(error.code.rawValue) (\(error.severity)): \(error.message)"
}

struct CoreErrorEntries: View {
    @State private var text = "Nothing raised yet"

    var body: some View {
        ShowcaseEntry(
            title: "ContainerError / ConfigError / FeatureFlagError",
            detail: "Core's errors are SyzygyErrors, with a code, a message and a severity."
        ) {
            Button("Resolve an unregistered type") {
                Task {
                    do { _ = try await Container().resolve(Unregistered.self) } catch { text = summary(error) }
                }
            }
            Button("Resolve a circular dependency") {
                Task {
                    let container = Container()
                    await container.register(SelfDependent.self) { try await $0.resolve(SelfDependent.self) }
                    do { _ = try await container.resolve(SelfDependent.self) } catch { text = summary(error) }
                }
            }
            Button("Read a setting as the wrong type") {
                let config = ConfigRegistry()
                config.set(ConfigKey(name: "limit", defaultValue: ""), value: "ten")
                do { _ = try config.get(ConfigKey(name: "limit", defaultValue: 0)) } catch { text = summary(error) }
            }
            Button("Read a flag as the wrong type") {
                let flags = InMemoryFeatureFlagProvider()
                flags.setValue("yes", for: FeatureFlag(key: "beta", defaultValue: ""))
                do {
                    _ = try flags.value(for: FeatureFlag(key: "beta", defaultValue: false))
                } catch {
                    text = summary(error)
                }
            }
            Text(text)
        }
    }
}
