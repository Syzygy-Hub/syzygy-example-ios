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
                ("Loads", base.appendingPathComponent("photo.png")),
                ("Missing", base.appendingPathComponent("missing.png")),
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

struct UIImagesEntry: View {
    @State private var demo = ImagesShowcase()

    var body: some View {
        ShowcaseEntry(
            title: "Images: LazyImageView",
            detail: "Only http and https, with time and size limits. The pictures come from a server inside "
                + "the app. A failure records the host and reason only."
        ) {
            HStack(spacing: 16) {
                ForEach(demo.addresses, id: \.name) { address in
                    VStack {
                        LazyImageView(
                            url: address.url,
                            accessibilityLabel: address.name,
                            logger: demo.recorder,
                            analytics: demo.recorder
                        )
                        .frame(width: 80, height: 80)
                        Text(address.name)
                            .font(.caption)
                    }
                }
            }
            // A fixed height: the pictures arrive after the list has measured the row.
            .frame(height: 104)
            Text(demo.lines.joined(separator: "\n"))
                .font(.footnote.monospaced())
        }
        .task { await demo.start() }
    }
}
