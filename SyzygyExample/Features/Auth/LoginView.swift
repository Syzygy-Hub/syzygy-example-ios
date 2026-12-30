import SwiftUI
import syzygy_ui_ios

struct LoginView: View {
    @Environment(\.syzygyTheme) private var theme
    @Environment(Navigator.self) private var navigator
    @State private var viewModel: LoginViewModel
    @FocusState private var isEditing: Bool

    init(repository: AuthRepository) {
        _viewModel = State(initialValue: LoginViewModel(repository: repository))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.md) {
                Image(systemName: "lock.shield.fill")
                    .font(theme.typography.largeTitle)
                    .foregroundStyle(theme.colors.primary)
                    .padding(.vertical, theme.spacing.lg)
                    .accessibilityHidden(true)
                TextInput(label: "Email", text: $viewModel.email, placeholder: "you@example.com")
                    .focused($isEditing)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureInput(label: "Password", text: $viewModel.password)
                    .focused($isEditing)
                    .textContentType(.password)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if let message = viewModel.error?.errorDescription {
                    InlineAlert(message: message, variant: .error)
                }
                PrimaryButton("Sign in", isLoading: viewModel.isLoading, action: submit)
                    .disabled(!viewModel.isFormValid)
                if viewModel.mode == .demo {
                    SecondaryButton("Use the demo account", action: viewModel.fillInDemoAccount)
                }
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .onSubmit(submit)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Sign in")
        .toolbar {
            Button("Settings") { navigator.open(.settings) }
        }
    }

    private func submit() {
        // Closes the keyboard, which could cover an error.
        isEditing = false
        Task { await viewModel.login() }
    }
}
