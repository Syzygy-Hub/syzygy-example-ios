import Foundation
import Observation
import SyzygyFoundation

/// One entry of `GET /items`.
nonisolated struct ActivityItem: Decodable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
    let createdAt: Date

    var timestamp: SyzygyTimestamp {
        SyzygyTimestamp(millisecondsSinceEpoch: Int64(createdAt.timeIntervalSince1970 * 1000))
    }
}

/// The answer of `GET /items?page=N&page_size=20`.
nonisolated private struct ItemsBody: Decodable, Sendable {
    let items: [ActivityItem]
    let page: Int
    let pageSize: Int
    let total: Int
}

/// The activity list, loaded one page at a time.
@Observable
final class ActivityModel {
    static let pageSize = 20

    private(set) var state = LoadState<Page<ActivityItem>>()
    /// Set when a refresh failed. The list that was there stays.
    private(set) var refreshError: APIError?

    private let api: APIClient
    @ObservationIgnored private var task: Task<Void, Never>?

    init(api: APIClient) {
        self.api = api
    }

    /// Loads the first page the first time the list is shown.
    func start() {
        if task == nil { loadNext() }
    }

    /// Loads the page after the last one, also to try again after a failure.
    func loadNext() {
        state = state.startLoading()
        enqueue { model in
            do {
                let page = try await model.page((model.state.value?.pageNumber ?? 0) + 1)
                model.state = appendPage(current: model.state, next: page)
            } catch {
                model.state = model.state.fail(APIError(error))
            }
        }
    }

    /// Starts again from the first page. Returns when it is loaded.
    func refresh() async {
        enqueue { model in
            do {
                let page = try await model.page(1)
                model.state = appendPage(current: model.state, next: page)
                model.refreshError = nil
            } catch {
                if model.state.value == nil {
                    model.state = model.state.fail(APIError(error))
                } else {
                    model.refreshError = APIError(error)
                }
            }
        }
        await task?.value
    }

    func stop() {
        task?.cancel()
    }

    /// Waits until everything asked for is loaded.
    func wait() async {
        await task?.value
    }

    /// Runs one request after the other, so that a refresh and a next page cannot mix.
    private func enqueue(_ work: @escaping (ActivityModel) async -> Void) {
        task = Task { [weak self, task] in
            await task?.value
            if let self, !Task.isCancelled { await work(self) }
        }
    }

    private func page(_ number: Int) async throws -> Page<ActivityItem> {
        let body: ItemsBody = try await api.get("items", query: [
            URLQueryItem(name: "page", value: "\(number)"),
            URLQueryItem(name: "page_size", value: "\(Self.pageSize)")
        ])
        return Page(items: body.items, totalCount: body.total, pageNumber: body.page, pageSize: body.pageSize)
    }
}
