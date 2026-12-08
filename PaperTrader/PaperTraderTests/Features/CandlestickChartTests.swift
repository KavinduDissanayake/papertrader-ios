//
//  CandlestickChartTests.swift
//  PaperTraderTests
//

import Foundation
import Testing
import Domain
@testable import PaperTrader

@MainActor
@Suite("CandlestickChart")
struct CandlestickChartTests {

    private func candle(_ minute: Int, low: Decimal, high: Decimal) -> Candle {
        let open = Date(timeIntervalSince1970: TimeInterval(minute * 60))
        return Candle(openTime: open, closeTime: open.addingTimeInterval(59), open: low, high: high,
                      low: low, close: high, volume: 1, isClosed: true)
    }

    @Test("y scale hugs the candles with 5% headroom")
    func fitsCandles() {
        let domain = CandlestickChart.yDomain(for: [candle(1, low: 47_000, high: 47_600),
                                                    candle(2, low: 47_200, high: 48_000)])
        #expect(domain == 46_950...48_050)
    }

    @Test("a flat chart still gets a range")
    func flatChart() {
        let domain = CandlestickChart.yDomain(for: [candle(1, low: 100, high: 100)])
        #expect(domain == 99...101)
    }
}
