//
//  CandleProviding.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Source of historical candles (REST). Implemented in Data by the Binance
//  klines repository; replaced by a mock in tests and previews.
//

import Foundation

/// Loads historical K-line data for the chart.
public protocol CandleProviding: Sendable {

    /// Fetches the most recent `limit` candles for `interval`, oldest first.
    func candles(interval: CandleInterval, limit: Int) async throws(MarketError) -> [Candle]
}
