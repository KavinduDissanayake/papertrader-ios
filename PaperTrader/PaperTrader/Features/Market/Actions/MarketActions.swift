//
//  MarketActions.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The Market tab's side effects: REST history, the live feed and the
//  on-disk chart cache, behind a protocol so tests can swap them.
//

import Foundation
import Domain

/// Nonisolated so `dispatch`/`bind` can call it from their `@Sendable` work closures, off the main actor.
nonisolated protocol MarketActions: Sendable {
    func loadCandles(interval: CandleInterval, limit: Int) async throws(MarketError) -> [Candle]
    func events(interval: CandleInterval) -> AsyncStream<MarketEvent>
    func cachedCandles(for interval: CandleInterval) -> [Candle]
    func saveCandles(_ candles: [Candle], for interval: CandleInterval)
}

nonisolated final class DefaultMarketActions: MarketActions {

    private let candles: any CandleProviding
    private let marketEvents: @Sendable (CandleInterval) -> AsyncStream<MarketEvent>
    private let cache: CandleCache

    init(candles: any CandleProviding,
         events: @escaping @Sendable (CandleInterval) -> AsyncStream<MarketEvent>,
         cache: CandleCache = CandleCache()) {
        self.candles = candles
        self.marketEvents = events
        self.cache = cache
    }

    func loadCandles(interval: CandleInterval, limit: Int) async throws(MarketError) -> [Candle] {
        try await candles.candles(interval: interval, limit: limit)
    }

    func events(interval: CandleInterval) -> AsyncStream<MarketEvent> {
        marketEvents(interval)
    }

    func cachedCandles(for interval: CandleInterval) -> [Candle] {
        cache.load(interval)
    }

    func saveCandles(_ candles: [Candle], for interval: CandleInterval) {
        cache.save(candles, for: interval)
    }
}
