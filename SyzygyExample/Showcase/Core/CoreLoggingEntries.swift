import SwiftUI
import SyzygyCore
import SyzygyFoundation

struct CoreLoggingEntries: View {
    @State private var demo = LoggingDemo()
    @State private var text = "Nothing logged yet"

    var body: some View {
        ShowcaseEntry(
            title: "Logger / LogDestination / ConsoleLogDestination",
            detail: "Levelled logging to any destination. This one keeps warnings and up, on a fake clock."
        ) {
            Button("Log info (filtered out)") { log(.info, "Just so you know") }
            Button("Log warning") { log(.warning, "Something is off") }
            Button("Log error") { log(.error, "Something failed") }
            Text("The console destination prints every level to Xcode's console.")
                .font(.footnote)
            Text(text)
        }
    }

    private func log(_ level: LogLevel, _ message: String) {
        demo.clock.advance(seconds: 1)
        demo.logger.log(level, message)
        let lines = demo.screen.lines.suffix(4)
        text = lines.isEmpty ? "Below the screen's minimum level" : lines.joined(separator: "\n")
    }
}

private struct LoggingDemo {
    let clock = ShowcaseClock()
    let screen = ShowcaseLogDestination()
    let logger: Logger

    init() {
        logger = Logger(timeProvider: clock)
        logger.addDestination(screen, minLevel: .warning)
        logger.addDestination(ConsoleLogDestination())
    }
}
