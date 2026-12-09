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

    @ObservationIgnored private let actions: any MarketActions
    @ObservationIgnored private let maxCandles = 500
    @ObservationIgnored private let tickInterval: Duration
    @ObservationIgnored private var pendingTick: PriceTick?
    @ObservationIgnored private var throttleTask: Task<Void, Never>?

    /// - Parameter tickInterval: shortest gap between two price updates on screen. Binance sends many trades
    ///   a second; the label only needs a few. Orders still use the newest price, which `MarketStore` keeps.
    init(actions: any MarketActions, tickInterval: Duration = .milliseconds(150)) {
        self.actions = actions
        self.tickInterval = tickInterval
        super.init()
    }

    /// Loads history and opens the live feed for the current interval.
    func start() {
        candles = actions.cachedCandles(for: interval)   // cached chart first; REST merges over it
        resume()
    }

    /// Reopens the feed and backfills history without clearing the chart.
    func resume() {
        let interval = self.interval, actions = self.actions
        loadCandles()
        bind(.streamMarket,
             stream: { actions.events(interval: interval) },
             onElement: { [weak self] in self?.handle($0) },
             onFinish: { [weak self] in self?.connection = .disconnected })
    }

    func retry() { start() }

    /// App went to background: close the socket and keep the chart for next launch.
    func pause(keepsStreaming: Bool = false) {
        if !keepsStreaming { cancel(.streamMarket) }
        actions.saveCandles(candles, for: interval)
    }

    /// Fetches history and merges it in, so it also fills candles missed while the socket was down.
    private func loadCandles() {
        let interval = self.interval, actions = self.actions, limit = maxCandles
        dispatch(.loadCandles,
                 work: { try await actions.loadCandles(interval: interval, limit: limit) },
                 onSuccess: { [weak self] loaded in self?.merge(loaded) })
    }

    private func handle(_ event: MarketEvent) {
        switch event {
        case .price(let tick):
            receive(tick)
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

    /// Shows the first tick at once, then at most one per `tickInterval`. The newest tick held back during
    /// the gap is shown when it ends, so the label never rests on an old price.
    private func receive(_ tick: PriceTick) {
        guard throttleTask == nil else { pendingTick = tick; return }
        if let old = lastTick?.price {
            direction = tick.price > old ? .up : (tick.price < old ? .down : .flat)
        }
        lastTick = tick
        guard tickInterval > .zero else { return }
        throttleTask = Task { [weak self, tickInterval] in
            try? await Task.sleep(for: tickInterval)
            guard let self else { return }
            throttleTask = nil
            if let pending = pendingTick {
                pendingTick = nil
                receive(pending)
            }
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
