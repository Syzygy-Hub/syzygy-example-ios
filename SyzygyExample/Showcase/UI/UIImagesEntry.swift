import SwiftUI
import syzygy_ui_ios
import UIKit

@Observable
final class ImagesShowcase {
    private(set) var addresses: [(name: String, url: URL)] = []
    private(set) var lines: [String] = []

    private let server = LoopbackImageServer(picture: ImagesShowcase.picture())

    var recorder: UIShowcaseRecorder {
        UIShowcaseRecorder { [weak self] line in
            Task { @MainActor in self?.lines.append(line) }
        }
    }

    func start() async {
        guard addresses.isEmpty else { return }
        do {
            let base = try await server.start()
            addresses = [
                ("Loaded", base.appendingPathComponent("photo.png")),
                ("Failed", base.appendingPathComponent("missing.png")),
                ("Refused", URL(fileURLWithPath: "/private/photo.png"))
            ]
        } catch {
            lines.append("The demo server did not start")
        }
    }

    /// Drawn by the app, so no picture is downloaded from anywhere.
    static func picture() -> Data {
        let size = CGSize(width: 96, height: 96)
        return UIGraphicsImageRenderer(size: size).pngData { context in
            UIColor.systemIndigo.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor.systemTeal.setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 20, y: 20, width: 56, height: 56))
        }
    }
}

struct UIImagesEntry: ShowcaseItem {
    static let title = "Images"
    static let detail = "LazyImageView: http and https only, with time and size limits. The pictures come from a "
        + "server inside the app. A failure records the host and reason only."

    @Environment(\.syzygyTheme) private var theme
    @State private var demo = ImagesShowcase()

    var content: some View {
        PrimaryButton("Load the images") { Task { await demo.start() } }
        HStack(alignment: .top, spacing: theme.spacing.md) {
            ForEach(demo.addresses, id: \.name) { address in
                VStack(spacing: theme.spacing.xs) {
                    LazyImageView(
                        url: address.url,
                        accessibilityLabel: address.name,
                        logger: demo.recorder,
                        analytics: demo.recorder
                    )
                    .frame(width: 80, height: 80)
                    Text(address.name)
                        .font(theme.typography.caption)
                        .foregroundStyle(theme.colors.textPrimary)
                }
            }
        }
        ResultText(demo.lines.isEmpty ? "No failure recorded yet" : demo.lines.joined(separator: "\n"))
    }
}
