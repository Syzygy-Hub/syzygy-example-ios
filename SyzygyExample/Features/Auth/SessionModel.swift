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
    let assistant: AssistantModel

    func stop() {
        home.stop()
        activity.stop()
        assistant.stop()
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
    private let makeUser: @MainActor () -> SignedInUser
    private let clearShowcase: () async -> Void
    @ObservationIgnored private var subscription: AnyCancellable?
    @ObservationIgnored private var clearing: Task<Void, Never>?

    init(
        provider: SyzygyAuthProvider,
        repository: AuthRepository,
        navigator: Navigator,
        assistant: AssistantConfiguration,
        makeUser: @escaping @MainActor () -> SignedInUser,
        clearShowcase: @escaping () async -> Void
    ) {
        self.provider = provider
        self.repository = repository
        self.navigator = navigator
        self.makeUser = makeUser
        self.clearShowcase = clearShowcase
        // What was said to one provider is not sent to the next.
        assistant.onProviderChange = { [weak self] in self?.user?.assistant.clear() }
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
            user = makeUser()
        } else if !isSignedIn, let old = user {
            old.stop()
            user = nil
            navigator.show([])
            clearing = Task { [clearShowcase] in await clearShowcase() }
        }
    }
}
