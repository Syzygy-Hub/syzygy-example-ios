import SwiftUI
import syzygy_ui_ios

struct UIDisplayEntry: ShowcaseItem {
    static let title = "Display"
    static let detail = "Cards, rows, avatars, badges, chips, ratings, statistics, accordions, timelines and pagers."

    @Environment(\.syzygyTheme) private var theme
    @State private var rating = 3
    @State private var unread = 3
    @State private var chips = ["Swift", "Kotlin", "Dart"]
    @State private var page = 0
    @State private var color = 0

    var content: some View {
        Group {
            SecondaryButton("Add an unread message") { unread += 40 }
            HStack(spacing: theme.spacing.lg) {
                CountBadge(count: unread)
                CountBadge()
                StarRatingView(rating: $rating)
            }
            ResultText("Unread: \(unread), rating: \(rating), page: \(page + 1), colour: \(color + 1)")
        }
        people
        labels
        numbers
        lists
        pager
    }

    private static let picture = Image(uiImage: UIImage(data: ImagesShowcase.picture()) ?? UIImage())

    private var people: some View {
        HStack(spacing: theme.spacing.md) {
            Avatar(initials: "AS", size: .small)
            Avatar(initials: "AS")
            Avatar(image: Self.picture, size: .large)
            AvatarGroup(initials: ["AB", "CD", "EF", "GH", "IJ"], max: 3)
        }
    }

    @ViewBuilder private var labels: some View {
        let styles: [(String, BadgeStyle)] = [
            ("Primary", .primary), ("Success", .success), ("Warning", .warning), ("Error", .error)
        ]
        FlowLayout {
            ForEach(styles, id: \.0) { Badge($0.0, style: $0.1) }
        }
        FlowLayout {
            Chip("Chip")
            ForEach(chips, id: \.self) { chip in
                Chip(chip) { chips.removeAll { $0 == chip } }
            }
        }
        HStack(spacing: theme.spacing.md) {
            let swatches = [theme.colors.primary, theme.colors.success, theme.colors.warning]
            ForEach(swatches.indices, id: \.self) { index in
                ColorSwatch(
                    color: swatches[index], label: "Colour \(index + 1)", shape: index == 1 ? .square : .circle,
                    isSelected: color == index
                )
                .onTapGesture { color = index }
                .accessibilityAddTraits(.isButton)
            }
        }
    }

    private var numbers: some View {
        VStack(spacing: theme.spacing.sm) {
            StatsCard(label: "Sales", value: "1,204", trend: .up, trendValue: "12%")
            StatsCard(label: "Returns", value: "31", trend: .down, trendValue: "4%")
            StatsCard(label: "Stock", value: "88", trend: .neutral, trendValue: "0%")
        }
    }

    @ViewBuilder private var lists: some View {
        CardView {
            Text("CardView")
                .foregroundStyle(theme.colors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        SectionHeader("SectionHeader", actionTitle: "Reset") {
            chips = ["Swift", "Kotlin", "Dart"]
            unread = 0
        }
        ListRow(title: "ListRow", subtitle: "With an icon and a value", systemImage: "star") {
            Badge("New", style: .primary)
        }
        DividerLine()
        Accordion(sections: [
            AccordionSection(id: "one", title: "Accordion: first section") { Text("The first section's text") },
            AccordionSection(id: "two", title: "Accordion: second section") { Text("The second section's text") }
        ], initiallyExpanded: ["one"])
        .foregroundStyle(theme.colors.textPrimary)
        let steps = [
            TimelineItem(title: "Ordered", subtitle: "Paid by card", timestamp: "09:00"),
            TimelineItem(title: "Shipped", timestamp: "12:30", systemImage: "shippingbox.fill")
        ]
        Timeline(items: steps)
        Timeline(items: steps, alignment: TimelineItemAlignment.trailing)
    }

    @ViewBuilder private var pager: some View {
        PagerView(currentPage: $page, showsIndicators: false) {
            ForEach(0..<3, id: \.self) { index in
                Text("PagerView: page \(index + 1)")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(theme.colors.surface)
                    .tag(index)
            }
        }
        .foregroundStyle(theme.colors.textPrimary)
        .frame(height: 120)
        PageControl(pageCount: 3, currentPage: page)
            .frame(maxWidth: .infinity)
    }
}
