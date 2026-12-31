import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

struct ActivityView: View {
    @Environment(\.syzygyTheme) private var theme
    let model: ActivityModel

    var body: some View {
        VStack(spacing: theme.spacing.sm) {
            if let error = model.refreshError {
                InlineAlert(message: error.message, variant: .error)
            }
            if case .empty = model.state {
                // In a scroll view, so that an empty list can be pulled to refresh too.
                ScrollView { list }
            } else {
                list
            }
        }
        .padding(.horizontal, theme.spacing.md)
        .refreshable { await model.refresh() }
        .navigationTitle("Activity")
        .onAppear(perform: model.start)
    }

    private var list: some View {
        PagedList(model.state, loadNext: model.loadNext, retry: model.loadNext) { item in
            ListRow(title: item.title, subtitle: age(of: item))
        }
    }

    private func age(of item: ActivityItem) -> String {
        SyzygyDateFormatter().format(timestamp: item.timestamp, style: .relative, now: .now())
    }
}
