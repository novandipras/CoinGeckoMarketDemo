import Foundation

@MainActor
final class CoinDetailViewModel: ObservableObject {
    @Published private(set) var coin: Coin?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var toastMessage: String?

    private let coinID: String
    private let service: CoinGeckoService
    private var toastTask: Task<Void, Never>?

    init(coinID: String, service: CoinGeckoService = CoinGeckoService()) {
        self.coinID = coinID
        self.service = service
    }

    deinit {
        toastTask?.cancel()
    }

    func loadLatest() async {
        isLoading = true
        defer { isLoading = false }

        errorMessage = nil

        do {
            coin = try await service.fetchMarket(id: coinID)
        } catch {
            show(error)
        }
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
}
