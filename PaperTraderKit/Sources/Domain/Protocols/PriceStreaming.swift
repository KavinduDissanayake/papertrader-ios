//
//  PriceStreaming.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Live market feed (WebSocket). Emits a unified `MarketEvent` so the
//  consumer gets price ticks, candle updates and connection state changes
//  from one stream and never touches socket details.
//

import Foundation

/// Connection status of the live feed, shown in the UI banner.
public enum ConnectionState: Equatable, Sendable {
    case connecting
    case connected
    /// Reconnecting after a drop; `attempt` starts at 1.
    case reconnecting(attempt: Int)
    /// No network path available on the device.
    case offline
    case disconnected
}

/// Everything the live feed can emit.
public enum MarketEvent: Equatable, Sendable {
    case price(PriceTick)
    /// Update to the currently forming candle (or a newly opened one).
    case candle(Candle)
    case connection(ConnectionState)
}

/// Streams real-time market events until cancelled.
public protocol PriceStreaming: Sendable {

    /// Opens the feed for `interval` candles + real-time trades.
    /// The stream finishes only when the consumer cancels; reconnects are internal.
    func events(interval: CandleInterval) -> AsyncStream<MarketEvent>
}
