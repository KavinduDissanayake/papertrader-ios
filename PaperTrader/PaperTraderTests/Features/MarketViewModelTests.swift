//
//  MarketViewModelTests.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
import XCTest
import Domain
@testable import PaperTrader

@MainActor
@Suite("MarketViewModel")
struct MarketViewModelTests {

    private static func candle(_ minute: Int, close: Decimal) -> Candle {
        let open = Date(timeIntervalSince1970: TimeInterval(minute * 60))
        return Candle(openTime: open, closeTime: open.addingTimeInterval(59), open: close, high: close,
                      low: close, close: close, volume: 1, isClosed: false)
    }

    private static func tick(_ price: Decimal) -> MarketEvent {
        .price(PriceTick(price: price, tradeTime: .now, receivedAt: .now))
    }

    @Test("chart range spans the highest high, lowest low and total volume")
    func chartRange() async {
        func candle(_ minute: Int, high: Decimal, low: Decimal, volume: Decimal) -> Candle {
            let open = Date(timeIntervalSince1970: TimeInterval(minute * 60))
            return Candle(openTime: open, closeTime: open.addingTimeInterval(59), open: low, high: high,
                          low: low, close: high, volume: volume, isClosed: true)
        }
        let vm = MarketViewModel(candles: FakeCandles([candle(1, high: 105, low: 98, volume: 2),
                                                       candle(2, high: 110, low: 101, volume: 3)]),
                                 events: { _ in AsyncStream { _ in } }, cache: .noCache)
        #expect(vm.chartRange == nil)

        vm.start()
        await waitUntil { vm.candles.count == 2 }

        #expect(vm.chartRange?.high == 110)
        #expect(vm.chartRange?.low == 98)
        #expect(vm.chartRange?.volume == 5)
    }

    @Test("loads history, then applies live ticks, candles and connection state")
    func liveFlow() async {
        let events: [MarketEvent] = [
            .connection(.connected), Self.tick(100), Self.tick(101), .candle(Self.candle(2, close: 101)),
        ]
        let vm = MarketViewModel(candles: FakeCandles([Self.candle(1, close: 99), Self.candle(2, close: 100)]),
                                 events: { _ in AsyncStream { c in events.forEach { c.yield($0) } } }, cache: .noCache)

        vm.start()
        await waitUntil { vm.lastTick?.price == 101 && vm.candles.count == 2 && vm.candles.last?.close == 101 }

        #expect(vm.connection == .connected)
        #expect(vm.direction == .up)
        #expect(vm.displayPrice == 101)
    }

    // Why: Binance sends many trades a second; the label should redraw a few times a second, and must
    // still end on the newest price rather than the one that happened to arrive first.
    @Test("throttles price ticks and ends on the newest one")
    func throttlesTicks() async {
        let (stream, feed) = AsyncStream.makeStream(of: MarketEvent.self)
        let vm = MarketViewModel(candles: FakeCandles([]), events: { _ in stream }, cache: .noCache,
                                 tickInterval: .milliseconds(300))
        func tick(_ price: Decimal) -> MarketEvent { .price(PriceTick(price: price, tradeTime: .now, receivedAt: .now)) }

        vm.start()
        feed.yield(tick(100))
        await waitUntil { vm.lastTick?.price == 100 }
        feed.yield(tick(99))
        feed.yield(tick(102))
        for _ in 0..<20 { await Task.yield() }
        #expect(vm.lastTick?.price == 100)   // still inside the gap: nothing new on screen yet

        await waitUntil { vm.lastTick?.price == 102 }
        #expect(vm.direction == .up)
    }

    @Test("backfills history after the socket reconnects")
    func backfillsAfterReconnect() async {
        let candles = FakeCandles([Self.candle(1, close: 99)])
        let (stream, feed) = AsyncStream.makeStream(of: MarketEvent.self)
        let vm = MarketViewModel(candles: candles, events: { _ in stream }, cache: .noCache)

        vm.start()
        feed.yield(.connection(.connected))
        await waitUntil { vm.candles.count == 1 && !vm.isLoading(for: .loadCandles) }
        #expect(candles.calls.value == 1)

        feed.yield(.connection(.reconnecting(attempt: 1)))
        feed.yield(.connection(.connected))
        await waitUntil { candles.calls.value == 2 }
    }

    @Test("pause saves the chart; the next start shows it before REST answers")
    func cacheRoundTrip() async {
        let cache = CandleCache(directory: FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory))
        try? FileManager.default.createDirectory(at: cache.directory, withIntermediateDirectories: true)
        let first = MarketViewModel(candles: FakeCandles([Self.candle(1, close: 99)]),
                                    events: { _ in AsyncStream { _ in } }, cache: cache)
        first.start()
        await waitUntil { first.candles.count == 1 }
        first.pause()

        let offline = MarketViewModel(candles: FakeCandles(error: .offline),
                                      events: { _ in AsyncStream { _ in } }, cache: cache)
        offline.start()
        #expect(offline.candles.map(\.close) == [99])
    }

    @Test("merge keeps one candle per open time, oldest first")
    func mergeDedupes() {
        let vm = MarketViewModel(candles: FakeCandles([]), events: { _ in AsyncStream { _ in } }, cache: .noCache)
        vm.merge([Self.candle(2, close: 1), Self.candle(1, close: 1)])
        vm.merge([Self.candle(2, close: 5), Self.candle(3, close: 6)])

        #expect(vm.candles.map(\.close) == [1, 5, 6])
    }

    @Test("history failure is reported on loadCandles")
    func loadFails() async {
        let vm = MarketViewModel(candles: FakeCandles(error: .offline), events: { _ in AsyncStream { _ in } },
                                 cache: .noCache)
        vm.start()
        await waitUntil { vm.error(for: .loadCandles) != nil }
        #expect(vm.candles.isEmpty)
    }

    private func waitUntil(_ condition: @MainActor () -> Bool) async {
        for _ in 0..<200 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        Issue.record("timed out waiting for condition")
    }
}

private struct FakeCandles: CandleProviding {
    var result: [Candle] = []
    var error: MarketError?
    let calls = Counter()

    init(_ result: [Candle]) { self.result = result }
    init(error: MarketError) { self.error = error }

    func candles(interval: CandleInterval, limit: Int) async throws(MarketError) -> [Candle] {
        calls.value += 1
        if let error { throw error }
        return result
    }
}

private final class Counter: @unchecked Sendable {
    var value = 0   // only touched from the test's main actor and the awaited fake
}

private extension MarketViewModel {
    /// The real actions over fake history and feed, so each test reads like the screen's own wiring.
    convenience init(candles: some CandleProviding,
                     events: @escaping @Sendable (CandleInterval) -> AsyncStream<MarketEvent>,
                     cache: CandleCache,
                     tickInterval: Duration = .zero) {
        self.init(actions: DefaultMarketActions(candles: candles, events: events, cache: cache),
                  tickInterval: tickInterval)
    }
}

private extension CandleCache {
    /// Reads nothing and drops writes, so tests never see a chart cached by a simulator run.
    static let noCache = CandleCache(directory: URL(filePath: "/nonexistent"))
}

/// Volatility stress: 10,000 live events through the view model. XCTest because Swift Testing has no `measure`.
@MainActor
final class MarketViewModelPerformanceTests: XCTestCase {

    // Why: in a volatile market Binance sends hundreds of trades per second. This measures time and
    // memory for 10,000 of them, and checks candles are updated in place instead of piling up.
    func testTenThousandLiveEvents() {
        let lastPrice: Decimal = 10_001
        var events: [MarketEvent] = (1...10_000).map { index in
            guard index.isMultiple(of: 10) else {
                return .price(PriceTick(price: Decimal(index), tradeTime: .now, receivedAt: .now))
            }
            let open = Date(timeIntervalSince1970: TimeInterval(index / 100 * 60))   // 101 candles, updated in place
            return .candle(Candle(openTime: open, closeTime: open.addingTimeInterval(59), open: 1, high: 2,
                                  low: 1, close: Decimal(index), volume: 1, isClosed: false))
        }
        events.append(.price(PriceTick(price: lastPrice, tradeTime: .now, receivedAt: .now)))
        let feed = events

        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()]) {
            let viewModel = MarketViewModel(candles: FakeCandles([]), events: { _ in
                AsyncStream { continuation in
                    feed.forEach { continuation.yield($0) }
                    continuation.finish()
                }
            }, cache: .noCache)
            let done = expectation(description: "all events applied")
            viewModel.start()
            Task {
                while viewModel.lastTick?.price != lastPrice { await Task.yield() }
                done.fulfill()
            }
            wait(for: [done], timeout: 10)
            XCTAssertEqual(viewModel.candles.count, 101)
        }
    }
}
