# CoinGecko Market Demo

A small SwiftUI take-home assessment project that fetches crypto market data from CoinGecko and displays it in a searchable list with a detail screen.

## Requirements

- Xcode 16 or newer
- iOS 17 simulator or device

## How to Run

1. Open `CoinGeckoMarketDemo.xcodeproj` in Xcode.
2. Optional: add your CoinGecko demo key to the target build setting `COINGECKO_API_KEY`.
3. Select an iOS simulator.
4. Run the `CoinGeckoMarketDemo` scheme.

This project does not use CocoaPods or Swift Package Manager dependencies, so there is no `.xcworkspace`. Open the `.xcodeproj` directly.

## What It Includes

- SwiftUI list and detail screens
- `URLSession` + `async/await` networking through `URLRequest`
- Loading, empty, and error states
- Remote search by coin name or symbol
- Infinite scroll with 15 coins per page, including search results
- Pull-to-refresh
- Detail screen fetches the selected coin again when opened
- Pull-to-refresh on the detail screen
- Duplicate coin IDs are ignored before rendering the list
- MVVM-style state management with `@StateObject` and `ObservableObject`

## API

The app uses CoinGecko's public API. If `COINGECKO_API_KEY` is set, requests include the `x-cg-demo-api-key` header.

```text
GET https://api.coingecko.com/api/v3/coins/markets
```

Search is debounced and performed through CoinGecko's `/search` endpoint, then enriched in 15-item chunks through `/coins/markets` for price data. The view model also ignores stale search responses, so an older request cannot replace newer search results if the user types quickly.

## Trade-offs

- The app can run without a key, but a CoinGecko demo API key is recommended to avoid shared rate limits.
- The detail screen fetches the selected coin again with the `ids` query parameter so displayed market values are refreshed when opened.
- No third-party networking library is used because the scope is small and `URLSession` is enough.
- Some keyboard or haptic warnings can appear in the Xcode console when using the simulator. They come from iOS simulator internals and do not affect the app flow.

## Improvements With More Time

- Add unit tests with a mocked `URLSession`.
- Move the API key to a local `.xcconfig` file that is ignored by git.
- Add a small historical price chart on the detail screen.
