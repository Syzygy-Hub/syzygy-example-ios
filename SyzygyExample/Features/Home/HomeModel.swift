import Observation
import SyzygyFoundation

/// The answer of `GET /me`.
nonisolated struct Profile: Decodable, Equatable, Sendable {
    let name: String
    let email: String
}

@Observable
final class HomeModel {
    private(set) var profile = LoadState<Profile>()

    private let api: APIClient
    @ObservationIgnored private var task: Task<Void, Never>?

    init(api: APIClient) {
        self.api = api
    }

    var greeting: String {
        profile.value.map { "Hello, \($0.name)" } ?? "Hello"
    }

    /// Loads the profile the first time Home is shown.
    func start() {
        if task == nil { load() }
    }

    func load() {
        profile = profile.startLoading()
        task = Task { [weak self, api] in
            do {
                let loaded: Profile = try await api.get("me")
                self?.finish { $0.succeed(loaded) }
            } catch {
                self?.finish { $0.fail(APIError(error)) }
            }
        }
    }

    func stop() {
        task?.cancel()
    }

    /// Waits until the current load is over.
    func wait() async {
        await task?.value
    }

    private func finish(_ change: (LoadState<Profile>) -> LoadState<Profile>) {
        profile = change(profile)
    }
}
