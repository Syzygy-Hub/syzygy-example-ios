import SwiftUI
import SyzygyCore
import SyzygyFoundation
import syzygy_ui_ios

private nonisolated struct Unregistered: Sendable {}
private nonisolated struct SelfDependent: Sendable {}

struct CoreErrorsEntry: ShowcaseItem {
    static let title = "Errors"
    static let detail = "ContainerError, ConfigError and FeatureFlagError: each is a SyzygyError, "
        + "with a code, a message and a severity."

    @State private var text = "Nothing raised yet"

    var content: some View {
        SecondaryButton("Resolve an unregistered type") {
            run { _ = try await Container().resolve(Unregistered.self) }
        }
        SecondaryButton("Resolve a circular dependency") {
            run {
                let container = Container()
                await container.register(SelfDependent.self) { try await $0.resolve(SelfDependent.self) }
                _ = try await container.resolve(SelfDependent.self)
            }
        }
        SecondaryButton("Read a setting as the wrong type") {
            run {
                let config = ConfigRegistry()
                config.set(ConfigKey(name: "limit", defaultValue: ""), value: "ten")
                _ = try config.get(ConfigKey(name: "limit", defaultValue: 0))
            }
        }
        SecondaryButton("Read a flag as the wrong type") {
            run {
                let flags = InMemoryFeatureFlagProvider()
                flags.setValue("yes", for: FeatureFlag(key: "beta", defaultValue: ""))
                _ = try flags.value(for: FeatureFlag(key: "beta", defaultValue: false))
            }
        }
        ResultText(text)
    }

    private func run(_ work: @escaping () async throws -> Void) {
        Task {
            do {
                try await work()
            } catch let error as ContainerError {
                text = summary("ContainerError", error)
            } catch let error as ConfigError {
                text = summary("ConfigError", error)
            } catch let error as FeatureFlagError {
                text = summary("FeatureFlagError", error)
            } catch {
                text = error.localizedDescription
            }
        }
    }

    private func summary(_ name: String, _ error: any SyzygyError) -> String {
        "\(name): \(error.code.rawValue) (\(error.severity))\n\(error.message)"
    }
}
