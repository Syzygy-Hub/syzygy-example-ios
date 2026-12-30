import SwiftUI
import SyzygyAI
import syzygy_ui_ios

struct AssistantView: View {
    @Environment(\.syzygyTheme) private var theme
    @Environment(\.verticalSizeClass) private var height
    @Bindable var model: AssistantModel
    let configuration: AssistantConfiguration

    /// In landscape the keyboard leaves room for the input only, so the rest scrolls.
    private var isLow: Bool { height == .compact }

    var body: some View {
        VStack(spacing: theme.spacing.sm) {
            if !isLow { providerInUse }
            conversation
            inputBar
        }
        .padding(.horizontal, theme.spacing.md)
        .padding(.bottom, isLow ? 0 : theme.spacing.sm)
        .navigationTitle("Assistant")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Clear chat", action: model.clear)
                .disabled(model.messages.isEmpty)
        }
        .onDisappear(perform: model.stop)
    }

    private var providerInUse: some View {
        Text(configuration.choice.label)
            .font(theme.typography.footnote)
            .foregroundStyle(theme.colors.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var conversation: some View {
        ScrollViewReader { reader in
            ScrollView {
                LazyVStack(spacing: theme.spacing.sm) {
                    if isLow { providerInUse }
                    if model.messages.isEmpty {
                        Text("Ask something, or try \"dark mode\".")
                            .font(theme.typography.body)
                            .foregroundStyle(theme.colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.vertical, theme.spacing.xxl)
                    }
                    ForEach(model.messages) { MessageBubble(message: $0) }
                    if model.isReplying, model.messages.last?.isFromUser == true {
                        LoadingView()
                    }
                    if let error = model.error {
                        ErrorStateView(error: error, retryAction: model.retry)
                    }
                    Color.clear.frame(height: 1).id(Self.end)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: model.messages) { reader.scrollTo(Self.end, anchor: .bottom) }
            .onChange(of: model.error != nil) { reader.scrollTo(Self.end, anchor: .bottom) }
        }
    }

    private static let end = "end"

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: theme.spacing.sm) {
            TextInput(label: "Message", text: $model.input)
                .submitLabel(.send)
                .onSubmit(model.send)
            Group {
                if model.isReplying {
                    SecondaryButton("Stop", action: model.stop)
                } else {
                    PrimaryButton("Send", action: model.send)
                        .disabled(!model.canSend)
                }
            }
            .fixedSize()
        }
    }
}

private struct MessageBubble: View {
    @Environment(\.syzygyTheme) private var theme
    let message: AssistantModel.Message

    var body: some View {
        Text(message.text)
            .font(theme.typography.body)
            .foregroundStyle(theme.colors.textPrimary)
            .textSelection(.enabled)
            .padding(theme.spacing.sm)
            .background(message.isFromUser ? theme.colors.primaryMuted : theme.colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
            .padding(message.isFromUser ? .leading : .trailing, theme.spacing.xl)
            .frame(maxWidth: .infinity, alignment: message.isFromUser ? .trailing : .leading)
            .accessibilityLabel("\(message.isFromUser ? "You" : "Assistant"): \(message.text)")
    }
}
