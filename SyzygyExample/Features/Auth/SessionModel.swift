import Combine
import Foundation
import Observation
import SyzygyFoundation
import SyzygyServices

/// What belongs to the signed-in user. It is made at sign-in and dropped at sign-out, so nothing
/// of one user is left for the next.
struct SignedInUser {
    let home: HomeModel
    let activity: ActivityModel

    init(api: APIClient) {
        home = HomeModel(api: api)
        activity = ActivityModel(api: api)
    }

    func stop() {
        home.stop()
        activity.stop()
    }
}

/// Who is signed in. The first screen follows it.
@Observable
final class SessionModel {
    /// `nil` when signed out.
    private(set) var user: SignedInUser?
    let repository: AuthRepository

    private let provider: SyzygyAuthProvider
    private let navigator: Navigator
    private let api: APIClient
    private let clearShowcase: () async -> Void
    @ObservationIgnored private var subscription: AnyCancellable?
    @ObservationIgnored private var clearing: Task<Void, Never>?

    init(
        provider: SyzygyAuthProvider,
        repository: AuthRepository,
        navigator: Navigator,
        api: APIClient,
        clearShowcase: @escaping () async -> Void
    ) {
        self.provider = provider
        self.repository = repository
        self.navigator = navigator
        self.api = api
        self.clearShowcase = clearShowcase
    }

    /// Restores the stored session, then follows every change of the auth state.
    func start() async {
        guard repository.mode != .unconfigured else { return }
        await provider.restore()
        update()
        subscription = provider.statePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.update() }
        // An expired token is renewed in the background; a rejected one signs out.
        if case .expired(let token) = provider.state {
            if token.refreshToken == nil {
                provider.signOut()
            } else {
                Task { [provider] in _ = try? await provider.refresh() }
            }
        }
    }

    /// Signs out on the device at once, then tells the server. Returns when everything is cleared.
    func signOut() async {
        await repository.logout()
        update()
        await clearing?.value
    }

    /// Stops running work, when the dependencies are about to be replaced.
    func stop() {
        user?.stop()
    }

    /// Reads the state now, because a published one may be out of date by the time it arrives.
    private func update() {
        let isSignedIn = provider.state != .unauthenticated
        if isSignedIn, user == nil {
            user = SignedInUser(api: api)
        } else if !isSignedIn, let old = user {
            old.stop()
            user = nil
            navigator.show([])
            clearing = Task { [clearShowcase] in await clearShowcase() }
        }
    }
}
