import Observation

@MainActor
@Observable
final class CatalogStore {
    private(set) var games: RequestState<[Game]> = .loading

    private(set) var isLoadingMore = false
    private(set) var loadMoreFailed = false
    /// Falso cuando la API devolvió una página incompleta: ya no hay más juegos.
    private(set) var canLoadMore = true

    @ObservationIgnored private var categoryCache: [Game.ID: [GameCategory]] = [:]
    @ObservationIgnored private var leaderboardCache: [String: [LeaderboardEntry]] = [:]
    private let api = SpeedrunAPI()

    func loadGames() async {
        games = .loading
        loadMoreFailed = false
        do {
            let page = try await api.recentGames()
            canLoadMore = page.count >= SpeedrunAPI.pageSize
            games = .success(page)
        } catch {
            guard !Task.isCancelled else { return }
            games = .failure(message: SpeedrunAPI.message(for: error))
        }
    }

    func loadMoreGames() async {
        guard case .success(let current) = games, canLoadMore, !isLoadingMore else { return }
        isLoadingMore = true
        loadMoreFailed = false
        defer { isLoadingMore = false }
        do {
            let page = try await api.recentGames(offset: current.count)
            let known = Set(current.map(\.id))
            let fresh = page.filter { !known.contains($0.id) }
            canLoadMore = page.count >= SpeedrunAPI.pageSize && !fresh.isEmpty
            games = .success(current + fresh)
        } catch {
            guard !Task.isCancelled else { return }
            loadMoreFailed = true
        }
    }

    func categories(for game: Game, ignoreCache: Bool) async throws -> [GameCategory] {
        if !ignoreCache, let cached = categoryCache[game.id] {
            return cached
        }
        let categories = try await api.categories(gameID: game.id)
        categoryCache[game.id] = categories
        return categories
    }

    func leaderboard(for target: LeaderboardTarget, ignoreCache: Bool) async throws -> [LeaderboardEntry] {
        let key = "\(target.game.id)/\(target.category.id)"
        if !ignoreCache, let cached = leaderboardCache[key] {
            return cached
        }
        let entries = try await api.leaderboard(gameID: target.game.id, categoryID: target.category.id)
        leaderboardCache[key] = entries
        return entries
    }
}
