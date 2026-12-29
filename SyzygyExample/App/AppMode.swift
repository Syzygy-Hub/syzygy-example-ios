import Foundation

/// Which server the app talks to.
nonisolated enum AppMode: Equatable, Sendable {
    /// Demo mode: `DemoBackend`, inside the app.
    case demo
    /// Your server at this address.
    case live(baseURL: URL)
    /// Demo mode is off and no usable address is set: sign-in is refused.
    case unconfigured

    init(demoMode: Bool, config: AppConfig, isDebugBuild: Bool = AppConfig.isDebugBuild) {
        if demoMode {
            self = .demo
        } else if let url = config.baseURL(isDebugBuild: isDebugBuild) {
            self = .live(baseURL: url)
        } else {
            self = .unconfigured
        }
    }

    var baseURL: URL? {
        switch self {
        case .demo: DemoBackend.baseURL
        case .live(let url): url
        case .unconfigured: nil
        }
    }

    /// The address of an endpoint, or `nil` when there is no server.
    func url(for path: String, query: [URLQueryItem] = []) -> String? {
        guard let url = baseURL?.appendingPathComponent(path) else { return nil }
        return query.isEmpty ? url.absoluteString : url.appending(queryItems: query).absoluteString
    }

    /// For the "Server" row in Settings.
    var serverName: String {
        switch self {
        case .demo: "Demo"
        case .live(let url): url.absoluteString
        case .unconfigured: "Not configured"
        }
    }
}
