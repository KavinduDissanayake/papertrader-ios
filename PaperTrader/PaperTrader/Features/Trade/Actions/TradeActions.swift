//
//  TradeActions.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The Buy / Sell sheet's side effects: reading the wallet and placing
//  the order through `PlaceOrderUseCase`.
//

import Foundation
import Domain

/// Nonisolated so `dispatch` can call it from its `@Sendable` work closure, off the main actor.
nonisolated protocol TradeActions: Sendable {
    func loadWallet() async throws -> Wallet
    func placeOrder(_ order: MarketOrder) async throws(TradingError) -> Trade
}

nonisolated final class DefaultTradeActions: TradeActions {

    private let wallet: any WalletRepository
    private let orders: any OrderPlacing

    init(wallet: any WalletRepository, orders: any OrderPlacing) {
        self.wallet = wallet
        self.orders = orders
    }

    func loadWallet() async throws -> Wallet {
        try await wallet.wallet()
    }

    func placeOrder(_ order: MarketOrder) async throws(TradingError) -> Trade {
        try await orders.execute(order)
    }
}
