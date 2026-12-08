//
//  PlaceOrderUseCase.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Buy / Sell tap → validated, executed and saved trade.
//  Orders run strictly one after another, so the second of two quick taps
//  sees the wallet the first one produced (no double spend). An actor alone
//  is not enough: it is re-entrant at every `await`, so both orders could
//  read the same wallet before either is saved.
//

import Foundation

public actor PlaceOrderUseCase: OrderPlacing {

    public typealias Ledger = WalletRepository & TradeRecording

    private let ledger: any Ledger
    private let market: any MarketSnapshotProviding
    private let engine: TradingEngine
    private let rules: [any OrderValidationRule]
    private let now: @Sendable () -> Date
    /// The order currently running (or last run); the next order waits for it.
    private var lastOrder: Task<Trade, any Error>?

    public init(
        ledger: any Ledger,
        market: any MarketSnapshotProviding,
        engine: TradingEngine = TradingEngine(),
        rules: [any OrderValidationRule] = [PositiveAmountRule(), FreshPriceRule(), MinimumOrderRule(), SufficientBalanceRule()],
        now: @escaping @Sendable () -> Date = Date.init
    ) {
        self.ledger = ledger
        self.market = market
        self.engine = engine
        self.rules = rules
        self.now = now
    }

    /// Executes `order` at the live price at the moment it runs.
    public func execute(_ order: MarketOrder) async throws(TradingError) -> Trade {
        let previous = lastOrder
        let current = Task {
            _ = await previous?.result
            return try await run(order)
        }
        lastOrder = current
        do { return try await current.value } catch let error as TradingError { throw error } catch { throw .persistenceFailed }
    }

    private func run(_ order: MarketOrder) async throws(TradingError) -> Trade {
        let wallet: Wallet
        do { wallet = try await ledger.wallet() } catch { throw .persistenceFailed }

        let tick = await market.latestTick()
        let executedAt = now()
        let context = OrderContext(order: order, wallet: wallet, latestTick: tick, now: executedAt)
        for rule in rules { try rule.validate(context) }
        guard let price = tick?.price else { throw .priceUnavailable }

        let trade = try engine.execute(order, wallet: wallet, price: price, executedAt: executedAt)
        do { try await ledger.record(trade) } catch { throw .persistenceFailed }
        return trade
    }
}
