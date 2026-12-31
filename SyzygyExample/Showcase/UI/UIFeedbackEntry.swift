import SwiftUI
import syzygy_ui_ios

struct UIFeedbackEntry: ShowcaseItem {
    static let title = "Feedback"
    static let detail = "ToastView, Snackbar, InlineAlert, ProgressBar, CircularProgress, LoadingView, SkeletonView, "
        + "EmptyStateView, ErrorStateView and PullToRefresh."

    @Environment(\.syzygyTheme) private var theme
    @State private var progress = 0.25
    @State private var toast = ToastVariant.success
    @State private var showsSnackbar = false
    @State private var lastAction = "none"
    @State private var refreshes = 0

    var content: some View {
        Group {
            SecondaryButton("Add progress") { progress = progress >= 1 ? 0 : progress + 0.25 }
            ProgressBar(progress: progress)
            HStack(spacing: theme.spacing.lg) {
                CircularProgress(progress: progress).frame(width: 44, height: 44)
                CircularProgress().frame(width: 44, height: 44)
                LoadingView(message: "LoadingView")
            }
            ResultText("Progress: \(Int(progress * 100))%, last action: \(lastAction), refreshes: \(refreshes)")
        }
        messages
        placeholders
    }

    @ViewBuilder private var messages: some View {
        ToastView(message: "ToastView", variant: toast)
        SecondaryButton("Next toast style") {
            toast = switch toast {
            case .success: .warning
            case .warning: .error
            case .error: .success
            }
        }
        SecondaryButton("Show the snackbar") { showsSnackbar = true }
        if showsSnackbar {
            Snackbar(
                message: "Snackbar", actionLabel: "Undo", onAction: { lastAction = "undo" }, isPresented: $showsSnackbar
            )
        }
        InlineAlert(message: "InlineAlert: information", variant: .info)
        InlineAlert(message: "InlineAlert: success", variant: .success)
        InlineAlert(message: "InlineAlert: warning", variant: .warning)
        InlineAlert(message: "InlineAlert: error", variant: .error)
    }

    @ViewBuilder private var placeholders: some View {
        HStack(spacing: theme.spacing.md) {
            SkeletonView(shape: .circle, width: 44, height: 44)
            VStack(spacing: theme.spacing.sm) {
                SkeletonView()
                SkeletonView(shape: .rectangle(cornerRadius: 0), width: 120)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("SkeletonView, a placeholder while loading")
        EmptyStateView(
            systemImage: "tray", title: "EmptyStateView", subtitle: "With an action.",
            ctaTitle: "Add something", ctaAction: { lastAction = "add" }
        )
        .frame(maxWidth: .infinity)
        ErrorStateView(title: "ErrorStateView", subtitle: "With your own text.") { lastAction = "retry" }
            .frame(maxWidth: .infinity)
        PullToRefresh {
            refreshes += 1
        } content: {
            Text("PullToRefresh: pull this panel down")
                .foregroundStyle(theme.colors.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 100)
        }
        .frame(height: 120)
        .background(theme.colors.surface)
    }
}
