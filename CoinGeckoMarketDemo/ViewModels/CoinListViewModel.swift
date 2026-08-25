import Foundation

@MainActor
final class CoinListViewModel: ObservableObject {
    @Published private(set) var coins: [Coin] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var listResetID = UUID()
    @Published var errorMessage: String?
    @Published private(set) var toastMessage: String?
    @Published var searchText = "" {
        didSet {
            searchTask?.cancel()
            searchTask = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(500))
                guard !Task.isCancelled else { return }
                await self?.search()
            }
        }
    }

    private let service: CoinGeckoService
    private var page = 1
    private var canLoadMore = true
    private var searchCoinIDs: [String] = []
    private var searchLoadedCount = 0
    private var searchTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?
    private let pageSize = 15

    init(service: CoinGeckoService = CoinGeckoService()) {
        self.service = service
    }

    deinit {
        searchTask?.cancel()
        toastTask?.cancel()
    }

    func loadCoins() async {
        isLoading = true
        defer { isLoading = false }

        errorMessage = nil

        do {
            page = 1
            searchCoinIDs = []
            searchLoadedCount = 0
            let latestCoins = try await service.fetchMarkets(page: page)
            coins = deduplicated(latestCoins)
            listResetID = UUID()
            canLoadMore = !latestCoins.isEmpty
        } catch {
            show(error)
        }
    }

    func refresh() async {
        if trimmedSearchText.isEmpty {
            await loadCoins()
        } else {
            await search()
        }
    }

    func loadMoreIfNeeded(currentCoin: Coin) async {
        guard canLoadMore,
              !isLoading,
              !isLoadingMore,
              coins.suffix(5).contains(where: { $0.id == currentCoin.id }) else {
            return
        }

        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            if trimmedSearchText.isEmpty {
                let nextPage = page + 1
                let nextCoins = try await service.fetchMarkets(page: nextPage)
                page = nextPage
                canLoadMore = !nextCoins.isEmpty
                coins = deduplicated(coins + nextCoins)
            } else {
                let query = trimmedSearchText
                let nextIDs = Array(searchCoinIDs.dropFirst(searchLoadedCount).prefix(pageSize))
                guard !nextIDs.isEmpty else {
                    canLoadMore = false
                    return
                }

                let nextCoins = try await service.fetchMarkets(ids: nextIDs)
                guard query == trimmedSearchText else { return }

                searchLoadedCount += nextIDs.count
                canLoadMore = searchLoadedCount < searchCoinIDs.count
                coins = deduplicated(coins + nextCoins)
            }
        } catch {
            show(error)
        }
    }

    private func search() async {
        let query = trimmedSearchText

        guard !query.isEmpty else {
            searchCoinIDs = []
            searchLoadedCount = 0
            await loadCoins()
            return
        }

        isLoading = coins.isEmpty
        defer { isLoading = false }

        errorMessage = nil
        canLoadMore = false

        do {
            searchCoinIDs = deduplicated(try await service.searchCoinIDs(query: query))
            guard query == trimmedSearchText else { return }

            let firstIDs = Array(searchCoinIDs.prefix(pageSize))
            coins = deduplicated(try await service.fetchMarkets(ids: firstIDs))
            guard query == trimmedSearchText else { return }

            searchLoadedCount = firstIDs.count
            canLoadMore = searchLoadedCount < searchCoinIDs.count
            listResetID = UUID()
        } catch {
            show(error)
        }
    }

    private var trimmedSearchText: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func show(_ error: Error) {
        guard !(error is CancellationError) else { return }

        let message = error.localizedDescription
        errorMessage = message
        showToast(message)
    }

    private func showToast(_ message: String) {
        toastMessage = message
        toastTask?.cancel()
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            self?.toastMessage = nil
        }
    }

    private func deduplicated(_ coins: [Coin]) -> [Coin] {
        var seen = Set<String>()
        return coins.filter { seen.insert($0.id).inserted }
    }

    private func deduplicated(_ ids: [String]) -> [String] {
        var seen = Set<String>()
        return ids.filter { seen.insert($0).inserted }
    }
}
