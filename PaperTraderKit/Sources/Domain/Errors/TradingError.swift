//
//  TradingError.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Every reason an order can be rejected. Modelled as an enum so the UI can
//  switch over it and show a precise inline message, and tests can assert
//  the exact case instead of matching strings.
//

import Foundation

/// Reasons a market order is refused by the trading engine or validation rules.
public enum TradingError: Error, Equatable, Sendable {

    /// Amount was zero or negative.
    case invalidAmount

    /// Below the minimum order size the app enforces.
    case belowMinimumOrder(minimumUSD: Decimal)

    /// Not enough USD to buy the requested amount.
    case insufficientUSD(required: Decimal, available: Decimal)

    /// Not enough BTC to sell the requested amount.
    case insufficientBTC(required: Decimal, available: Decimal)

    /// No live price yet, or the last tick is older than the allowed window.
    case priceUnavailable

    /// The latest price is too old to execute safely.
    case stalePrice(age: TimeInterval)

    /// The order could not be written to storage.
    case persistenceFailed
}

extension TradingError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidAmount:
            return String(localized: "error_invalid_amount", bundle: .module)
        case .belowMinimumOrder(let min):
            return String(localized: "error_below_minimum \(min.description)", bundle: .module)
        case .insufficientUSD:
            return String(localized: "error_insufficient_usd", bundle: .module)
        case .insufficientBTC:
            return String(localized: "error_insufficient_btc", bundle: .module)
        case .priceUnavailable:
            return String(localized: "error_price_unavailable", bundle: .module)
        case .stalePrice:
            return String(localized: "error_stale_price", bundle: .module)
        case .persistenceFailed:
            return String(localized: "error_persistence_failed", bundle: .module)
        }
    }
}
