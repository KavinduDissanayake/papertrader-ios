//
//  MarketViewModel.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Market tab: candle history from REST, then live price, the forming
//  candle and the connection state from the WebSocket feed.
//

import Foundation
import Observation
import Domain

nonisolated enum MarketActionId: ActionIdType {
    case loadCandles
    case streamMarket
}

@MainActor
@Observable
final class MarketViewModel: BaseViewModel<MarketActionId> {

    enum Direction: Equatable { case up, down, flat }

    private(set) var candles: [Candle] = []
    private(set) var lastTick: PriceTick?
    private(set) var direction: Direction = .flat
    private(set) var connection: ConnectionState = .connecting

    var interval: CandleInterval = .oneMinute {
        didSet { if interval != oldValue { start() } }
    }

    /// Live price, or the last candle close before the first tick arrives.
    var displayPrice: Decimal? { lastTick?.price ?? candles.last?.close }

    /// Highest high, lowest low and summed volume over the candles on the chart; nil while it is empty.
    var chartRange: ChartRange? {
        guard let first = candles.first else { return nil }
        return candles.dropFirst().reduce(ChartRange(high: first.high, low: first.low, volume: first.volume)) { range, candle in
            ChartRange(high: max(range.high, candle.high), low: min(range.low, candle.low),
                       volume: range.volume + candle.volume)
        }
    }

    struct ChartRange: Equatable {
        let high: Decimal
        let low: Decimal
        let volume: Decimal
    }

    @ObservationIgnored private let candleProvider: any CandleProviding
    @ObservationIgnored private let events: @Sendable (CandleInterval) -> AsyncStream<MarketEvent>
    @ObservationIgnored private let cache: CandleCache
    @ObservationIgnored private let maxCandles = 500

    init(candles: any CandleProviding,
         events: @escaping @Sendable (CandleInterval) -> AsyncStream<MarketEvent>,
         cache: CandleCache = CandleCache()) {
        self.candleProvider = candles
        self.events = events
        self.cache = cache
        super.init()
    }

    /// Loads history and opens the live feed for the current interval.
    func start() {
        candles = cache.load(interval)   // cached chart first; REST merges over it
        resume()
    }

    /// Reopens the feed and backfills history without clearing the chart.
    func resume() {
        let interval = self.interval, events = self.events
        loadCandles()
        // shortcut: every tick re-renders; add a ~150 ms throttle if the price label stutters in volatile markets.
        bind(.streamMarket,
             stream: { events(interval) },
             onElement: { [weak self] in self?.handle($0) },
             onFinish: { [weak self] in self?.connection = .disconnected })
    }

    func retry() { start() }

    /// App went to background: close the socket and keep the chart for next launch.
    func pause() {
        cancel(.streamMarket)
        cache.save(candles, for: interval)
    }

    /// Fetches history and merges it in, so it also fills candles missed while the socket was down.
    private func loadCandles() {
        let interval = self.interval, provider = candleProvider, limit = maxCandles
        dispatch(.loadCandles,
                 work: { try await provider.candles(interval: interval, limit: limit) },
                 onSuccess: { [weak self] loaded in self?.merge(loaded) })
    }

    private func handle(_ event: MarketEvent) {
        switch event {
        case .price(let tick):
            if let old = lastTick?.price {
                direction = tick.price > old ? .up : (tick.price < old ? .down : .flat)
            }
            lastTick = tick
        case .candle(let candle):
            merge([candle])
        case .connection(let state):
            // Back after a drop (or after a failed first load): backfill the gap.
            if state == .connected, connection != .connecting || candles.isEmpty, !isLoading(for: .loadCandles) {
                loadCandles()
            }
            connection = state
        }
    }

    /// Upserts by open time so REST history and live candles never duplicate,
    /// whichever arrives first.
    func merge(_ incoming: [Candle]) {
        guard !incoming.isEmpty else { return }
        var byTime = Dictionary(candles.map { ($0.openTime, $0) }, uniquingKeysWith: { $1 })
        for candle in incoming { byTime[candle.openTime] = candle }
        candles = Array(byTime.values.sorted { $0.openTime < $1.openTime }.suffix(maxCandles))
    }
}
