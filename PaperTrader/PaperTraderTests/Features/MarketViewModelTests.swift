//
//  MarketViewModelTests.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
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

    @Test("loads history, then applies live ticks, candles and connection state")
    func liveFlow() async {
        let events: [MarketEvent] = [
            .connection(.connected), Self.tick(100), Self.tick(101), .candle(Self.candle(2, close: 101)),
        ]
        let vm = MarketViewModel(candles: FakeCandles([Self.candle(1, close: 99), Self.candle(2, close: 100)]),
                                 events: { _ in AsyncStream { c in events.forEach { c.yield($0) } } })

        vm.start()
        await waitUntil { vm.lastTick?.price == 101 && vm.candles.count == 2 && vm.candles.last?.close == 101 }

        #expect(vm.connection == .connected)
        #expect(vm.direction == .up)
        #expect(vm.displayPrice == 101)
    }

    @Test("merge keeps one candle per open time, oldest first")
    func mergeDedupes() {
        let vm = MarketViewModel(candles: FakeCandles([]), events: { _ in AsyncStream { _ in } })
        vm.merge([Self.candle(2, close: 1), Self.candle(1, close: 1)])
        vm.merge([Self.candle(2, close: 5), Self.candle(3, close: 6)])

        #expect(vm.candles.map(\.close) == [1, 5, 6])
    }

    @Test("history failure is reported on loadCandles")
    func loadFails() async {
        let vm = MarketViewModel(candles: FakeCandles(error: .offline), events: { _ in AsyncStream { _ in } })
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

    init(_ result: [Candle]) { self.result = result }
    init(error: MarketError) { self.error = error }

    func candles(interval: CandleInterval, limit: Int) async throws(MarketError) -> [Candle] {
        if let error { throw error }
        return result
    }
}
