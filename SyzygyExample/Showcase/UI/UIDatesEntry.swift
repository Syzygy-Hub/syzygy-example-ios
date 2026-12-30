import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

@Observable
final class DatesShowcase {
    static let locales = ["en_US", "en_GB", "hi_IN"]

    var localeName = DatesShowcase.locales[0]
    var date: Date
    let now: SyzygyTimestamp

    init(now: SyzygyTimestamp = .now()) {
        self.now = now
        date = now.date.addingTimeInterval(-2 * 3600)
    }

    var formatter: SyzygyDateFormatter { SyzygyDateFormatter(locale: Locale(identifier: localeName)) }

    var timestamp: SyzygyTimestamp {
        SyzygyTimestamp(millisecondsSinceEpoch: Int64(date.timeIntervalSince1970 * 1000))
    }

    func text(_ style: SyzygyDateStyle) -> String {
        formatter.format(timestamp: timestamp, style: style, now: now)
    }
}

struct UIDatesEntry: ShowcaseItem {
    static let title = "Dates"
    static let detail = "SyzygyDateFormatter, FormattedDateText and DatePickerField, in the chosen locale."

    @State private var demo = DatesShowcase()

    var content: some View {
        ChoicePicker("Locale", options: DatesShowcase.locales, selection: $demo.localeName) {
            ["en_US": "US", "en_GB": "UK", "hi_IN": "India"][$0] ?? $0
        }
        DatePickerField(label: "Date", date: $demo.date, formatter: demo.formatter, style: .medium)
        ForEach(SyzygyDateStyle.allCases, id: \.self) { style in
            LabeledContent(String(describing: style).capitalized) {
                FormattedDateText(demo.timestamp, style: style, formatter: demo.formatter, now: demo.now)
            }
        }
    }
}
