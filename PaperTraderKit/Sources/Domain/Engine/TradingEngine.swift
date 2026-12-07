//
//  TradingEngine.swift
//  Domain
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
}
