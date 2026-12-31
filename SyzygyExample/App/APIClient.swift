import Foundation
import SyzygyFoundation
import SyzygyServices

/// Reads JSON from the server. `network` is the authenticated client, which adds the access token.
nonisolated struct APIClient: Sendable {
    let mode: AppMode
    let network: any NetworkClientProtocol

    /// `GET`s a path. Names such as `created_at` are read as `createdAt`. Throws `APIError`.
    func get<Value: Decodable & Sendable>(_ path: String, query: [URLQueryItem] = []) async throws -> Value {
        guard let url = mode.url(for: path, query: query) else { throw APIError.server }
        do {
            let response = try await network.execute(
                NetworkRequest(url: url, method: .get, headers: ["Accept": "application/json"])
            )
            guard response.isSuccess else { throw APIError.server }
            return try Self.decoder.decode(Value.self, from: response.data)
        } catch {
            throw APIError(error)
        }
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom { decoder in
            // ISO 8601, with or without fractions of a second.
            let text = try decoder.singleValueContainer().decode(String.self)
            return try (try? Date(text, strategy: .iso8601))
                ?? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))
        }
        return decoder
    }
}

/// Why loading data failed, in words fit for the screen.
nonisolated enum APIError: SyzygyError, Equatable {
    case offline
    case timeout
    case sessionEnded
    case server
    case unreadable

    init(_ error: any Error) {
        switch error {
        case let error as APIError: self = error
        case is DecodingError: self = .unreadable
        case let error as NetworkServiceError:
            switch error.code {
            case .networkUnavailable: self = .offline
            case .timeout: self = .timeout
            case .unauthenticated: self = .sessionEnded
            default: self = .server
            }
        default: self = .server
        }
    }

    var code: SyzygyErrorCode {
        switch self {
        case .offline: .networkUnavailable
        case .timeout: .timeout
        case .sessionEnded: .unauthenticated
        case .server: .serverError
        case .unreadable: .decodingFailed
        }
    }

    var message: String {
        switch self {
        case .offline: "You appear to be offline. Check your connection and try again."
        case .timeout: "The server took too long to answer. Please try again."
        case .sessionEnded: "Your session has ended. Please sign in again."
        case .server: "The server had a problem. Please try again later."
        case .unreadable: "The server's answer could not be read."
        }
    }

    var severity: SyzygyErrorSeverity { .error }
    var underlyingError: (any Error)? { nil }
}
