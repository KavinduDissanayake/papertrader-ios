//
//  PriceTick.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The latest traded price of BTC/USD as received from the live stream.
//

import Foundation

/// Brief: orders must use the exact live WebSocket price at tap time.
/// One price update from the real-time trade stream.
///
/// `receivedAt` is the device clock time when the tick arrived. The staleness
/// guard compares it against "now" so the app never executes an order on an
/// old price after a silent disconnect.
public struct PriceTick: Equatable, Sendable {

    /// Last traded price in USD.
    public let price: Decimal
    /// Exchange-side trade time (from the payload).
    public let tradeTime: Date
    /// Local time the tick was received by the app.
    public let receivedAt: Date

    public init(price: Decimal, tradeTime: Date, receivedAt: Date) {
        self.price = price
        self.tradeTime = tradeTime
        self.receivedAt = receivedAt
    }

    /// How old this tick is relative to `now`.
    public func age(now: Date) -> TimeInterval {
        now.timeIntervalSince(receivedAt)
    }
}
