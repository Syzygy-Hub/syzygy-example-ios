import Foundation
import Observation

/// Form state of the login screen. What shows next follows `SessionModel`, not this class.
@Observable
final class LoginViewModel {

    var email = ""
    var password = ""
    private(set) var isLoading = false
    private(set) var error: AuthError?

    let mode: AppMode
    private let repository: AuthRepository

    init(repository: AuthRepository) {
        self.repository = repository
        self.mode = repository.mode
        // Said at once, because no sign-in can work.
        error = mode == .unconfigured ? .notConfigured : nil
    }

    var isFormValid: Bool {
        !trimmedEmail.isEmpty && !password.isEmpty
    }

    private var trimmedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func fillInDemoAccount() {
        email = DemoBackend.email
        password = DemoBackend.password
        error = nil
    }

    func login() async {
        guard isFormValid, !isLoading else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            try await repository.login(email: trimmedEmail, password: password)
        } catch let failure as AuthError {
            error = failure
        } catch {
            self.error = .server
        }
    }
}
