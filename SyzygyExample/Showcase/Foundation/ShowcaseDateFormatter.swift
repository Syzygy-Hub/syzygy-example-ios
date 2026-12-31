import Foundation
import SyzygyFoundation

/// A small `DateFormatting` built on the platform formatters.
nonisolated struct ShowcaseDateFormatter: DateFormatting {
    var locale = Locale.autoupdatingCurrent
    var timeZone = TimeZone.autoupdatingCurrent

    func format(timestamp: SyzygyTimestamp, style: SyzygyDateStyle, now: SyzygyTimestamp) -> String {
        if style == .relative {
            let formatter = RelativeDateTimeFormatter()
            formatter.locale = locale
            return formatter.localizedString(for: timestamp.date, relativeTo: now.date)
        }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateStyle = style == .short ? .short : style == .medium ? .medium : .none
        formatter.timeStyle = style == .time ? .short : .none
        return formatter.string(from: timestamp.date)
    }
}
