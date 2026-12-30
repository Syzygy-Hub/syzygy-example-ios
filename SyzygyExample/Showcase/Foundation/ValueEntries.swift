import SwiftUI
import SyzygyFoundation
import syzygy_ui_ios

private enum Order {}

struct IDEntry: ShowcaseItem {
    static let title = "IDs"
    static let detail = "SyzygyID: a typed identifier, so IDs of different kinds cannot be mixed."

    @State private var id = SyzygyID<Order>.generate()

    var content: some View {
        SecondaryButton("Generate") { id = .generate() }
        ResultText(id.description)
    }
}

struct TimeEntry: ShowcaseItem {
    static let title = "Time"
    static let detail = "SyzygyTimestamp, TimeProvider and SystemTimeProvider: the time, from a clock you can replace."

    @State private var start = SystemTimeProvider().now()
    @State private var elapsed: SyzygyDuration?

    var content: some View {
        let clock: any TimeProvider = SystemTimeProvider()
        SecondaryButton("Measure time since start") { elapsed = clock.since(start) }
        SecondaryButton("Restart") {
            start = clock.now()
            elapsed = nil
        }
        ResultText("Start: \(start.millisecondsSinceEpoch) ms\nElapsed: "
            + (elapsed.map { String(format: "%.1f s", $0.seconds) } ?? "not measured"))
    }
}

struct DurationEntry: ShowcaseItem {
    static let title = "Duration"
    static let detail = "SyzygyDuration: a duration with a unit, not a bare number."

    @State private var minutes = 90

    var content: some View {
        SecondaryButton("Add 15 minutes") { minutes += 15 }
        SecondaryButton("Start again") { minutes = 90 }
        let duration = SyzygyDuration.minutes(Double(minutes))
        ResultText("\(minutes) minutes = \(String(format: "%.2f", duration.hours)) hours")
    }
}

struct VersionEntry: ShowcaseItem {
    static let title = "Version"
    static let detail = "SyzygyVersion: a comparable semantic version."

    @State private var minor = 0

    var content: some View {
        Text("Compare with 3.\(minor).0")
        QuantityStepper(value: $minor, range: 0...9)
        ResultText("Foundation \(SyzygyVersion.current.description) is "
            + (SyzygyVersion.current < SyzygyVersion(3, minor, 0) ? "older than" : "newer than") + " 3.\(minor).0")
    }
}

nonisolated private struct ShowcaseConfiguration: SyzygyConfiguration {
    let environment: SyzygyEnvironment
    let baseURL = "https://fake.invalid"
    let buildInfo = SyzygyBuildInfo(
        appName: "SyzygyExample", bundleId: "com.syzygyhub.example", buildNumber: "1", version: "3.5.7"
    )
    let version = SyzygyVersion.current
}

struct ConfigurationEntry: ShowcaseItem {
    static let title = "Configuration"
    static let detail = "SyzygyConfiguration, SyzygyEnvironment and SyzygyBuildInfo: what an app tells the libraries "
        + "about itself. Sample values."

    @State private var environment = SyzygyEnvironment.debug

    var content: some View {
        ChoicePicker("Environment", options: [.debug, .staging, .production], selection: $environment) {
            $0.description.capitalized
        }
        let configuration = ShowcaseConfiguration(environment: environment)
        ResultText("\(configuration.buildInfo.appName) \(configuration.buildInfo.version), "
            + "\(configuration.environment), production: \(configuration.environment.isProduction ? "yes" : "no")")
    }
}

struct ErrorsEntry: ShowcaseItem {
    static let title = "Errors"
    static let detail = "SyzygyError, SyzygyFoundationError, SyzygyStorageError and WebSocketError: "
        + "each has a code, a message and a severity."

    @State private var index = 0

    private let errors: [any SyzygyError] = [
        SyzygyFoundationError.network(underlying: nil), SyzygyFoundationError.authentication(underlying: nil),
        SyzygyFoundationError.notFound, SyzygyFoundationError.timeout, SyzygyFoundationError.cancelled,
        SyzygyStorageError.decodingFailed(underlying: nil), WebSocketError.notConnected
    ]

    var content: some View {
        SecondaryButton("Next error") { index = (index + 1) % errors.count }
        let error = errors[index]
        ResultText("\(String(describing: type(of: error)))\nCode: \(error.code.rawValue)\n"
            + "Severity: \(error.severity)\nMessage: \(error.message)")
    }
}

struct RetryableErrorsEntry: ShowcaseItem {
    static let title = "Retryable errors"
    static let detail = "SyzygyErrorCode.isRetryable: whether trying again may succeed, from the error's code."

    @State private var index = 0

    private let codes: [SyzygyErrorCode] = [
        .timeout, .notFound, .serverError, .unauthenticated, .networkUnavailable, .cancelled, .unknown
    ]

    var content: some View {
        SecondaryButton("Next code") { index = (index + 1) % codes.count }
        ResultText("\(codes[index].rawValue): \(codes[index].isRetryable ? "worth trying again" : "do not try again")")
    }
}
