import Foundation
import Network

/// A web server inside the app with one picture, `/photo.png`; anything else is a 404. It listens
/// on the loopback interface only, so nothing leaves the device.
nonisolated final class LoopbackImageServer: @unchecked Sendable {
    private let picture: Data
    private let queue = DispatchQueue(label: "showcase.images")
    private let lock = NSLock()
    private var listener: NWListener?

    init(picture: Data) {
        self.picture = picture
    }

    /// Starts listening on a free port and returns the base address.
    func start() async throws -> URL {
        stop()
        let parameters = NWParameters.tcp
        parameters.requiredInterfaceType = .loopback
        let listener = try NWListener(using: parameters)
        lock.withLock { self.listener = listener }
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { return connection.cancel() }
            connection.start(queue: queue)
            answer(connection)
        }
        let port = try await withCheckedThrowingContinuation { continuation in
            // Called on `queue`; the handler is removed after the first result.
            listener.stateUpdateHandler = { [weak listener] state in
                switch state {
                case .ready:
                    listener?.stateUpdateHandler = nil
                    continuation.resume(returning: listener?.port?.rawValue ?? 0)
                case .failed(let error):
                    listener?.stateUpdateHandler = nil
                    continuation.resume(throwing: error)
                case .cancelled:
                    listener?.stateUpdateHandler = nil
                    continuation.resume(throwing: CancellationError())
                default:
                    break
                }
            }
            listener.start(queue: queue)
        }
        guard let url = URL(string: "http://127.0.0.1:\(port)") else { throw URLError(.badURL) }
        return url
    }

    func stop() {
        lock.withLock {
            listener?.cancel()
            listener = nil
        }
    }

    deinit {
        listener?.cancel()
    }

    private func answer(_ connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [picture] data, _, _, _ in
            guard let data else { return connection.cancel() }
            let found = data.starts(with: Data("GET /photo.png ".utf8))
            let body = found ? picture : Data()
            let head = [
                "HTTP/1.1 \(found ? "200 OK" : "404 Not Found")",
                "Content-Type: \(found ? "image/png" : "text/plain")",
                "Content-Length: \(body.count)",
                "Cache-Control: no-store",
                "Connection: close",
                "",
                ""
            ].joined(separator: "\r\n")
            connection.send(
                content: Data(head.utf8) + body,
                contentContext: .finalMessage,
                isComplete: true,
                completion: .contentProcessed { _ in connection.cancel() }
            )
        }
    }
}
