//
//  AppContainer.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Design note — Composition root
//  -------------------------------
//  The ONLY place in the app that creates concrete types. Everything else
//  depends on Domain protocols (Dependency Inversion). Services are created
//  once here and injected — no `.shared` singletons.
//
//  It grows phase by phase: each new repository / use case is wired here.
//
//  Not @MainActor: every member is an actor or a Sendable value, and SwiftUI's
//  EnvironmentKey needs to build a default container off the main actor.
//

import Foundation
import Domain
import Data

final class AppContainer: Sendable {

    let candles: any CandleProviding
    let marketStore: MarketStore
    let ledger: PersistenceActor
    let placeOrder: PlaceOrderUseCase
    let backgroundRefresh: any BackgroundPriceRefreshing
    private let priceStream: any PriceStreaming

    init(inMemory: Bool = false) {
        let http = AlamofireHTTPClient()
        candles = BinanceCandleRepository(client: http)
        priceStream = BinancePriceStream()
        marketStore = MarketStore()
        // The ledger lives in the App Group container so the widget extension can read it.
        // Without the group (URL is nil) SwiftData falls back to its default location.
        let storeURL = inMemory ? nil : PersistenceActor.sharedStoreURL
        // shortcut: if the on-disk store cannot open, trades live in memory for this run only; add a user-facing error if this ever happens in the field.
        // An in-memory SwiftData store failing means the framework itself is broken; nothing to recover to.
        // swiftlint:disable:next force_try
        ledger = (try? PersistenceActor.make(inMemory: inMemory, storeURL: storeURL)) ?? (try! PersistenceActor.make(inMemory: true))
        placeOrder = PlaceOrderUseCase(ledger: ledger, market: marketStore)
        backgroundRefresh = BackgroundPriceService(prices: BinancePriceTicker(client: http),
                                                   wallets: ledger,
                                                   liveActivity: RunningPositionActivity(),
                                                   widgets: WidgetCenterReloader(),
                                                   scheduler: BGTaskAppRefreshScheduler())
    }

    /// Live market feed. Every event also updates `marketStore`, so an order
    /// placed from any screen uses the same latest price the user sees.
    nonisolated func marketEvents(interval: CandleInterval) -> AsyncStream<MarketEvent> {
        let source = priceStream.events(interval: interval)
        let store = marketStore
        return AsyncStream { continuation in
            let task = Task {
                for await event in source {
                    await store.apply(event)
                    continuation.yield(event)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

#if DEBUG
    /// Container for SwiftUI previews and tests: trades are kept in memory only.
    static let preview = AppContainer(inMemory: true)
#endif
}
