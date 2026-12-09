//
//  Candle.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One OHLCV candle. Prices use `Decimal` to avoid floating-point drift.
//

import Foundation

/// A single K-line bar for the chart.
public struct Candle: Equatable, Hashable, Sendable, Identifiable, Codable {

    /// Candle open time. Also the identity: one candle per open time per interval.
    public let openTime: Date
    public let closeTime: Date
    public let open: Decimal
    public let high: Decimal
    public let low: Decimal
    public let close: Decimal
    /// Base-asset (BTC) volume traded during the candle.
    public let volume: Decimal
    /// `true` once Binance marks the candle as final (`x == true` in the stream).
    public let isClosed: Bool

    public var id: Date { openTime }

    public init(
        openTime: Date,
        closeTime: Date,
        open: Decimal,
        high: Decimal,
        low: Decimal,
        close: Decimal,
        volume: Decimal,
        isClosed: Bool
    ) {
        self.openTime = openTime
        self.closeTime = closeTime
        self.open = open
        self.high = high
        self.low = low
        self.close = close
        self.volume = volume
        self.isClosed = isClosed
    }

    /// Green candle when price closed at or above its open.
    public var isBullish: Bool { close >= open }
}
