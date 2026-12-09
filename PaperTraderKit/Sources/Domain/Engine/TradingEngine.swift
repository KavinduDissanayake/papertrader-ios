//
//  TradingEngine.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Pure, synchronous order math. No I/O, no clock, no network: everything it
//  needs (wallet, price, time) is passed in, which makes it trivially testable
//  and safe to call from any actor.
//
//  Responsibility: given a valid order and the live price, produce the
//  resulting Trade. It does NOT validate staleness or minimums; those are
//  separate `OrderValidationRule`s so the engine stays single-purpose.
//

import Foundation

/// Brief: trading is simulated completely offline — deduct from one wallet,
/// add to the other, no network request.
/// Executes simulated market orders against a wallet.
public struct TradingEngine: Sendable {

    public init() {}

    // MARK: - Buy

    /// Buys BTC with USD at `price`.
    ///
    /// - Parameters:
    ///   - amount: Either USD to spend or BTC to acquire.
    ///   - wallet: Balances before the trade.
    ///   - price:  Live USD-per-BTC price captured at tap time.
    ///   - executedAt: Timestamp recorded on the trade.
    /// - Returns: The executed `Trade`, including `walletAfter`.
    /// - Throws: `TradingError.invalidAmount` or `.insufficientUSD`.
    public func buy(
        amount: MarketOrder.Amount,
        wallet: Wallet,
        price: Decimal,
        executedAt: Date
    ) throws(TradingError) -> Trade {

        guard price > 0, amount.value > 0 else { throw .invalidAmount }

        // Resolve both legs of the trade from whichever unit the user entered.
        let usdToSpend: Decimal
        let btcToReceive: Decimal

        switch amount {
        case .usd(let usd):
            usdToSpend   = usd.usdRounded
            btcToReceive = (usdToSpend / price).btcRounded
        case .btc(let btc):
            btcToReceive = btc.btcRounded
            // Round UP the cost so the user never pays less than the BTC is worth.
            usdToSpend   = (btcToReceive * price).rounded(scale: Decimal.usdScale, mode: .up)
        }

        guard btcToReceive > 0 else { throw .invalidAmount }
        guard usdToSpend <= wallet.usd else {
            throw .insufficientUSD(required: usdToSpend, available: wallet.usd)
        }

        let after = Wallet(usd: wallet.usd - usdToSpend, btc: wallet.btc + btcToReceive)

        return Trade(
            side: .buy,
            price: price,
            btcAmount: btcToReceive,
            usdAmount: usdToSpend,
            executedAt: executedAt,
            walletAfter: after
        )
    }
    // MARK: - Sell

    /// Sells BTC for USD at `price`.
    ///
    /// - Throws: `TradingError.invalidAmount` or `.insufficientBTC`.
    public func sell(
        amount: MarketOrder.Amount,
        wallet: Wallet,
        price: Decimal,
        executedAt: Date
    ) throws(TradingError) -> Trade {

        guard price > 0, amount.value > 0 else { throw .invalidAmount }

        let btcToSell: Decimal
        let usdToReceive: Decimal

        switch amount {
        case .btc(let btc):
            btcToSell    = btc.btcRounded
            usdToReceive = (btcToSell * price).usdRounded          // round down: user receives ≤ value
        case .usd(let usd):
            usdToReceive = usd.usdRounded
            // Round UP the BTC needed so the user never receives more USD than the BTC is worth.
            btcToSell    = (usdToReceive / price).rounded(scale: Decimal.btcScale, mode: .up)
        }

        guard btcToSell > 0, usdToReceive > 0 else { throw .invalidAmount }
        guard btcToSell <= wallet.btc else {
            throw .insufficientBTC(required: btcToSell, available: wallet.btc)
        }

        let after = Wallet(usd: wallet.usd + usdToReceive, btc: wallet.btc - btcToSell)

        return Trade(
            side: .sell,
            price: price,
            btcAmount: btcToSell,
            usdAmount: usdToReceive,
            executedAt: executedAt,
            walletAfter: after
        )
    }

    // MARK: - Unified entry point

    /// Routes a `MarketOrder` to `buy` or `sell`. This is what the use case calls.
    public func execute(
        _ order: MarketOrder,
        wallet: Wallet,
        price: Decimal,
        executedAt: Date
    ) throws(TradingError) -> Trade {
        switch order.side {
        case .buy:  return try buy(amount: order.amount, wallet: wallet, price: price, executedAt: executedAt)
        case .sell: return try sell(amount: order.amount, wallet: wallet, price: price, executedAt: executedAt)
        }
    }

    // MARK: - "Max" helpers (no dust)

    /// Largest BTC amount the wallet can buy at `price`, satoshi-rounded down.
    public func maxBuyBTC(wallet: Wallet, price: Decimal) -> Decimal {
        guard price > 0 else { return 0 }
        return (wallet.usd / price).btcRounded
    }

    /// Everything the wallet holds in BTC; selling this leaves exactly 0 BTC.
    public func maxSellBTC(wallet: Wallet) -> Decimal {
        wallet.btc.btcRounded
    }

    /// Amount for the 25 / 50 / 75 % / Max chips. Buys are sized in USD and sells
    /// in BTC, so "Max" spends or sells everything without leaving dust.
    public func amount(fraction: Decimal, side: OrderSide, wallet: Wallet) -> MarketOrder.Amount {
        switch side {
        case .buy:  .usd((wallet.usd * fraction).usdRounded)
        case .sell: .btc((wallet.btc * fraction).btcRounded)
        }
    }
}
