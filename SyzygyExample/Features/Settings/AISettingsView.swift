import SwiftUI
import syzygy_ui_ios

struct AISettingsView: View {
    @Environment(\.syzygyTheme) private var theme
    @State private var form: AISettingsForm
    @FocusState private var isEditing: Bool
    private let configuration: AssistantConfiguration

    init(configuration: AssistantConfiguration) {
        self.configuration = configuration
        _form = State(initialValue: AISettingsForm(configuration: configuration))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                inUse
                Dropdown(
                    label: "Provider", selection: $form.provider, options: AssistantProvider.allCases
                ) { $0.title }
                if form.provider != .demo {
                    fields
                }
                InlineAlert(
                    message: "A key stored on a device can be extracted. A production app should call its own server.",
                    variant: .warning
                )
                switch form.notice {
                case .saved: InlineAlert(message: "Saved", variant: .success)
                case .failed(let message): InlineAlert(message: message, variant: .error)
                case nil: EmptyView()
                }
                PrimaryButton("Save") {
                    // Closes the keyboard, which would cover the result.
                    isEditing = false
                    Task { await form.save() }
                }
            }
            .padding(theme.spacing.md)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("AI Settings")
    }

    private var inUse: some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            Text(configuration.choice.label)
                .foregroundStyle(theme.colors.textPrimary)
            if configuration.isDemoMode {
                Text("Demo mode is on, so the demo assistant is used.")
                    .foregroundStyle(theme.colors.textSecondary)
            }
        }
        .font(theme.typography.body)
    }

    /// The field is made for passwords, so its button is renamed for VoiceOver.
    private var keyStrings: SyzygyStrings {
        var strings = theme.strings
        strings.showPassword = "Show key"
        strings.hidePassword = "Hide key"
        return strings
    }

    @ViewBuilder private var fields: some View {
        Group {
            if let label = form.provider.addressLabel {
                TextInput(
                    label: label, text: $form.address, placeholder: "https://", errorMessage: form.addressError
                )
                .keyboardType(.URL)
            }
            TextInput(label: "Model", text: $form.model, errorMessage: form.modelError)
            SecureInput(label: "API key", text: $form.key)
                .syzygyTheme(theme.with(strings: keyStrings))
        }
        .focused($isEditing)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        if form.hasSavedKey {
            ListRow(title: "••••••••", subtitle: "Key saved", systemImage: "key")
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Key saved")
            SecondaryButton("Remove key") { Task { await form.removeKey() } }
        }
    }
}
