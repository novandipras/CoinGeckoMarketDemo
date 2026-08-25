import SwiftUI

struct CoinDetailView: View {
    @StateObject private var viewModel: CoinDetailViewModel

    init(coinID: String) {
        _viewModel = StateObject(wrappedValue: CoinDetailViewModel(coinID: coinID))
    }

    init(coin: Coin) {
        self.init(coinID: coin.id)
    }

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                if viewModel.isLoading && viewModel.coin == nil {
                    ProgressView("Loading detail...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let errorMessage = viewModel.errorMessage, viewModel.coin == nil {
                    ContentUnavailableView {
                        Label("Unable to Load Detail", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(errorMessage)
                    } actions: {
                        Button("Retry") {
                            Task {
                                await viewModel.loadLatest()
                            }
                        }
                    }
                } else if let coin = viewModel.coin {
                    List {
                        Section {
                            HStack(spacing: 16) {
                                DetailCoinIconView(url: coin.image)

                                VStack(alignment: .leading, spacing: 6) {
                                    Text(coin.name)
                                        .font(.title2.weight(.semibold))

                                    Text(coin.symbol.uppercased())
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                if viewModel.isLoading {
                                    ProgressView()
                                }
                            }
                        }

                        Section("Market") {
                            DetailRow(title: "Price", value: coin.currentPrice.formatted(.currency(code: "USD")))
                            DetailRow(title: "Rank", value: coin.marketCapRank.map { "#\($0)" } ?? "-")
                            DetailRow(title: "Market Cap", value: coin.marketCap.map { $0.formatted(.currency(code: "USD").precision(.fractionLength(0))) } ?? "-")
                            DetailRow(title: "24h Volume", value: coin.totalVolume.map { $0.formatted(.currency(code: "USD").precision(.fractionLength(0))) } ?? "-")
                        }

                        Section("24h Range") {
                            DetailRow(title: "High", value: coin.high24h.map { $0.formatted(.currency(code: "USD")) } ?? "-")
                            DetailRow(title: "Low", value: coin.low24h.map { $0.formatted(.currency(code: "USD")) } ?? "-")
                            DetailRow(title: "Change", value: coin.priceChangePercentage24h.map { ($0 / 100).formatted(.percent.precision(.fractionLength(2))) } ?? "-")
                        }
                    }
                    .contentMargins(.top, 8, for: .scrollContent)
                    .refreshable {
                        await viewModel.loadLatest()
                    }
                }
            }

            if let toastMessage = viewModel.toastMessage {
                DetailErrorToastView(message: toastMessage)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .task {
            if viewModel.coin == nil {
                await viewModel.loadLatest()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.toastMessage)
    }
}

private struct DetailErrorToastView: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(message)
                .font(.caption)
                .lineLimit(2)
            Spacer()
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.red.opacity(0.9), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct DetailCoinIconView: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFit()
            default:
                Circle()
                    .fill(.gray.opacity(0.2))
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(Circle())
    }
}

private struct DetailRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 9)
    }
}

#Preview {
    NavigationStack {
        CoinDetailView(coinID: "bitcoin")
    }
}
