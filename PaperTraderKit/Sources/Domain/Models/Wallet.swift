//
//  Wallet.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The user's two simulated balances. Immutable value type: the TradingEngine
//  returns a *new* Wallet instead of mutating, which keeps execution pure and
//  easy to test.
//

import Foundation

/// Dual-currency paper wallet.
public struct Wallet: Equatable, Sendable {

    /// Brief: every user starts with a mock balance of $10,000 USD and 0 BTC.
    /// Starting balance given to every new account.
    public static let initialUSD: Decimal = 10_000
    public static let initialBTC: Decimal = 0

    public let usd: Decimal
    public let btc: Decimal

    public init(usd: Decimal, btc: Decimal) {
        self.usd = usd
        self.btc = btc
    }

    /// Fresh account: $10,000 USD and 0 BTC.
    public static let initial = Wallet(usd: initialUSD, btc: initialBTC)

    /// Total value in USD at the given live price.
    public func totalValue(at price: Decimal) -> Decimal {
        usd + btc * price
    }
}
