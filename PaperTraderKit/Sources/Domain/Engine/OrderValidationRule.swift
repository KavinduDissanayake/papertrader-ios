//
//  OrderValidationRule.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Design note:
//  Pre-trade checks are modelled as small, composable rules instead of one
//  big `if` chain inside the use case. Adding a new policy (e.g. a daily
//  limit) means adding a struct — nothing existing changes (Open/Closed).
//  Each rule has exactly one reason to fail (Single Responsibility), and the
//  use case runs them in order and stops at the first failure.
//

import Foundation

/// Everything a rule may need to decide whether an order can proceed.
public struct OrderContext: Sendable {
    public let order: MarketOrder
    public let wallet: Wallet
    /// Latest tick, or `nil` if the stream has not delivered one yet.
    public let latestTick: PriceTick?
    /// "Now" is injected so staleness tests don't depend on the real clock.
    public let now: Date

    public init(order: MarketOrder, wallet: Wallet, latestTick: PriceTick?, now: Date) {
        self.order = order
        self.wallet = wallet
        self.latestTick = latestTick
        self.now = now
    }
}

/// One pre-trade check. Throws a `TradingError` when the order must be refused.
public protocol OrderValidationRule: Sendable {
    func validate(_ context: OrderContext) throws(TradingError)
}

// MARK: - Rules

/// Rejects zero / negative amounts before any math happens.
public struct PositiveAmountRule: OrderValidationRule {
    public init() {}
    public func validate(_ context: OrderContext) throws(TradingError) {
        guard context.order.amount.value > 0 else { throw .invalidAmount }
    }
}

/// Our own production guard (not in the brief): the brief leaves edge cases
/// like network loss to us; trading on a stale price would break "exact live price".
/// Refuses to trade without a live price, or on a price older than `maxAge`.
///
/// This is the most important production guard in the app: after a silent
/// WebSocket drop the last price could be minutes old, and executing on it
/// would be wrong. Default window is 5 seconds.
public struct FreshPriceRule: OrderValidationRule {
    public let maxAge: TimeInterval

    public init(maxAge: TimeInterval = 5) {
        self.maxAge = maxAge
    }

    public func validate(_ context: OrderContext) throws(TradingError) {
        guard let tick = context.latestTick else { throw .priceUnavailable }
        let age = tick.age(now: context.now)
        guard age <= maxAge else { throw .stalePrice(age: age) }
    }
}

/// Enforces a minimum notional size so dust orders are rejected up front.
/// Requires a fresh tick to convert BTC amounts, so run `FreshPriceRule` first.
public struct MinimumOrderRule: OrderValidationRule {
    public let minimumUSD: Decimal

    public init(minimumUSD: Decimal = 1) {
        self.minimumUSD = minimumUSD
    }

    public func validate(_ context: OrderContext) throws(TradingError) {
        guard let price = context.latestTick?.price else { throw .priceUnavailable }
        let notionalUSD: Decimal
        switch context.order.amount {
        case .usd(let usd): notionalUSD = usd
        case .btc(let btc): notionalUSD = btc * price
        }
        guard notionalUSD >= minimumUSD else { throw .belowMinimumOrder(minimumUSD: minimumUSD) }
    }
}

/// Fast balance pre-check so the UI can disable the button early.
/// The engine re-checks with exact rounding; this rule catches the obvious cases.
public struct SufficientBalanceRule: OrderValidationRule {
    public init() {}

    public func validate(_ context: OrderContext) throws(TradingError) {
        guard let price = context.latestTick?.price, price > 0 else { throw .priceUnavailable }
        let wallet = context.wallet

        switch (context.order.side, context.order.amount) {
        case (.buy, .usd(let usd)):
            guard usd <= wallet.usd else { throw .insufficientUSD(required: usd, available: wallet.usd) }
        case (.buy, .btc(let btc)):
            let cost = btc * price
            guard cost <= wallet.usd else { throw .insufficientUSD(required: cost, available: wallet.usd) }
        case (.sell, .btc(let btc)):
            guard btc <= wallet.btc else { throw .insufficientBTC(required: btc, available: wallet.btc) }
        case (.sell, .usd(let usd)):
            let needed = usd / price
            guard needed <= wallet.btc else { throw .insufficientBTC(required: needed, available: wallet.btc) }
        }
    }
}

// MARK: - Default pipeline

public extension Array where Element == any OrderValidationRule {

    /// The production rule set, in the order they must run.
    static var standard: [any OrderValidationRule] {
        [
            PositiveAmountRule(),
            FreshPriceRule(),
            MinimumOrderRule(),
            SufficientBalanceRule(),
        ]
    }

    /// Runs every rule; the first failure wins.
    func validate(_ context: OrderContext) throws(TradingError) {
        for rule in self {
            try rule.validate(context)
        }
    }
}
