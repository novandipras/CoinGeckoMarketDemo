import Foundation

struct CoinGeckoService {
    private let baseURL = URL(string: "https://api.coingecko.com/api/v3")!
    private let session: URLSession
    private let apiKey: String?

    init(session: URLSession = .shared, apiKey: String? = CoinGeckoService.defaultAPIKey) {
        self.session = session
        self.apiKey = apiKey
    }

    private static var defaultAPIKey: String? {
        let key = Bundle.main.object(forInfoDictionaryKey: "CoinGeckoAPIKey") as? String
        return key?.isEmpty == false ? key : nil
    }

    func fetchMarkets(page: Int = 1) async throws -> [Coin] {
        try await fetchMarkets(queryItems: [
            URLQueryItem(name: "vs_currency", value: "usd"),
            URLQueryItem(name: "order", value: "market_cap_desc"),
            URLQueryItem(name: "per_page", value: "15"),
            URLQueryItem(name: "page", value: "\(page)"),
            URLQueryItem(name: "sparkline", value: "false"),
            URLQueryItem(name: "price_change_percentage", value: "24h")
        ])
    }

    func fetchMarket(id: String) async throws -> Coin {
        let coins = try await fetchMarkets(ids: [id])

        guard let coin = coins.first else {
            throw URLError(.cannotParseResponse)
        }

        return coin
    }

    func searchCoinIDs(query: String) async throws -> [String] {
        let searchResponse: SearchResponse = try await fetch(path: "search", queryItems: [
            URLQueryItem(name: "query", value: query)
        ])

        return searchResponse.coins.map(\.id)
    }

    func fetchMarkets(ids: [String]) async throws -> [Coin] {
        guard !ids.isEmpty else {
            return []
        }

        return try await fetchMarkets(queryItems: [
            URLQueryItem(name: "vs_currency", value: "usd"),
            URLQueryItem(name: "ids", value: ids.joined(separator: ",")),
            URLQueryItem(name: "order", value: "market_cap_desc"),
            URLQueryItem(name: "sparkline", value: "false"),
            URLQueryItem(name: "price_change_percentage", value: "24h")
        ])
    }

    private func fetchMarkets(queryItems: [URLQueryItem]) async throws -> [Coin] {
        try await fetch(path: "coins/markets", queryItems: queryItems)
    }

    private func fetch<T: Decodable>(path: String, queryItems: [URLQueryItem]) async throws -> T {
        var components = URLComponents(url: baseURL.appending(path: "coins/markets"), resolvingAgainstBaseURL: false)!
        components.path = baseURL.path + "/" + path
        components.queryItems = queryItems

        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"
        request.timeoutInterval = 15

        if let apiKey, !apiKey.isEmpty {
            request.setValue(apiKey, forHTTPHeaderField: "x-cg-demo-api-key")
        }

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            if httpResponse.statusCode == 429 {
                throw CoinGeckoError.rateLimited
            }
            throw URLError(.badServerResponse)
        }

        return try JSONDecoder().decode(T.self, from: data)
    }
}

private struct SearchResponse: Decodable {
    let coins: [SearchCoin]
}

private struct SearchCoin: Decodable {
    let id: String
}

enum CoinGeckoError: LocalizedError {
    case rateLimited

    var errorDescription: String? {
        switch self {
        case .rateLimited:
            return "CoinGecko is rate limiting requests. Please wait a moment and try again."
        }
    }
}
