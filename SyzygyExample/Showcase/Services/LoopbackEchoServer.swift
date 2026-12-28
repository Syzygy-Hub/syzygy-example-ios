import Foundation
import Network

/// A WebSocket server inside the app that sends every message back. It listens on the loopback
/// interface only, so nothing leaves the device.
nonisolated final class LoopbackEchoServer: @unchecked Sendable {
    private let queue = DispatchQueue(label: "showcase.echo")
    private let lock = NSLock()
    private var listener: NWListener?
    private var connections: [NWConnection] = []

    /// Starts listening on a free port and returns the URL to connect to.
    func start() async throws -> URL {
        stop()
        let parameters = NWParameters.tcp
        let options = NWProtocolWebSocket.Options()
        options.autoReplyPing = true
        parameters.defaultProtocolStack.applicationProtocols.insert(options, at: 0)
        parameters.requiredInterfaceType = .loopback
        let listener = try NWListener(using: parameters)
        lock.withLock { self.listener = listener }
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { return connection.cancel() }
            lock.withLock { connections.append(connection) }
            connection.start(queue: queue)
            echo(on: connection)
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
        guard let url = URL(string: "ws://127.0.0.1:\(port)") else { throw URLError(.badURL) }
        return url
    }

    func stop() {
        lock.withLock {
            listener?.cancel()
            listener = nil
            connections.forEach { $0.cancel() }
            connections = []
        }
    }

    deinit {
        listener?.cancel()
        connections.forEach { $0.cancel() }
    }

    private func echo(on connection: NWConnection) {
        connection.receiveMessage { [weak self] data, context, _, error in
            guard error == nil, let context,
                  let metadata = context.protocolMetadata(definition: NWProtocolWebSocket.definition)
                    as? NWProtocolWebSocket.Metadata else { return connection.cancel() }
            if metadata.opcode == .text || metadata.opcode == .binary {
                let reply = NWProtocolWebSocket.Metadata(opcode: metadata.opcode)
                connection.send(
                    content: data,
                    contentContext: NWConnection.ContentContext(identifier: "echo", metadata: [reply]),
                    completion: .idempotent
                )
            }
            self?.echo(on: connection)
        }
    }
}
