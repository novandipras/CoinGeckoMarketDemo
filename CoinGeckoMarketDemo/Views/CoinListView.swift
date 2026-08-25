import SwiftUI

struct CoinListView: View {
    @StateObject private var viewModel = CoinListViewModel()
    @State private var selectedCoin: Coin?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                VStack(spacing: 0) {
                    SearchField(text: $viewModel.searchText)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 6)

                    Group {
                        if viewModel.isLoading && viewModel.coins.isEmpty {
                            ProgressView("Loading markets...")
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if let errorMessage = viewModel.errorMessage, viewModel.coins.isEmpty {
                            ContentUnavailableView {
                                Label("Unable to Load Markets", systemImage: "wifi.exclamationmark")
                            } description: {
                                Text(errorMessage)
                            } actions: {
                                Button("Retry") {
                                    Task {
                                        await viewModel.loadCoins()
                                    }
                                }
                            }
                        } else if viewModel.coins.isEmpty {
                            ContentUnavailableView("No coins found", systemImage: "magnifyingglass")
                        } else {
                            List {
                                ForEach(viewModel.coins) { coin in
                                    Button {
                                        selectedCoin = coin
                                    } label: {
                                        CoinRowView(coin: coin)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .onAppear {
                                        Task {
                                            await viewModel.loadMoreIfNeeded(currentCoin: coin)
                                        }
                                    }
                                }

                                if viewModel.isLoadingMore {
                                    HStack {
                                        Spacer()
                                        ProgressView()
                                        Spacer()
                                    }
                                    .frame(minHeight: 44)
                                }
                            }
                            .listStyle(.plain)
                            .id(viewModel.listResetID)
                            .refreshable {
                                await viewModel.refresh()
                            }
                        }
                    }
                }

                if let toastMessage = viewModel.toastMessage, !viewModel.coins.isEmpty {
                    ErrorToastView(message: toastMessage)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(1)
                }
            }
            .navigationDestination(item: $selectedCoin) { coin in
                CoinDetailView(coin: coin)
            }
            .task {
                if viewModel.coins.isEmpty {
                    await viewModel.loadCoins()
                }
            }
            .animation(.easeInOut(duration: 0.2), value: viewModel.toastMessage)
        }
    }
}

private struct SearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.secondary)

            TextField("Search coins", text: $text)
                .font(.body)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
        .background(.gray.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct ErrorToastView: View {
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

private struct CoinRowView: View {
    let coin: Coin

    var body: some View {
        HStack(spacing: 12) {
            CoinIconView(url: coin.image, size: 36)

            VStack(alignment: .leading, spacing: 4) {
                Text(coin.name)
                    .font(.headline)

                Text(coin.symbol.uppercased())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(coin.currentPrice, format: .currency(code: "USD"))
                    .font(.subheadline.weight(.semibold))

                if let change = coin.priceChangePercentage24h {
                    Text(change / 100, format: .percent.precision(.fractionLength(2)))
                        .font(.caption)
                        .foregroundStyle(change >= 0 ? .green : .red)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }
}

private struct CoinIconView: View {
    let url: URL?
    let size: CGFloat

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
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

#Preview {
    CoinListView()
}
