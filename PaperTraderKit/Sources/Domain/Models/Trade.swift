//
//  Trade.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  An executed order, stored in the ledger. Immutable record of what
//  happened: the exact price used, both amounts, and the balances after.
//

import Foundation

/// Brief: a chronological ledger of past trades is persisted on device.
/// One completed market order.
public struct Trade: Equatable, Sendable, Identifiable {

    public let id: UUID
    public let side: OrderSide
    /// Live price at the moment of execution (USD per BTC).
    public let price: Decimal
    /// BTC that changed hands.
    public let btcAmount: Decimal
    /// USD that changed hands.
    public let usdAmount: Decimal
    /// When the order executed (device time).
    public let executedAt: Date
    /// Wallet snapshot after this trade, so history rows can show a running balance.
    public let walletAfter: Wallet

    public init(
        id: UUID = UUID(),
        side: OrderSide,
        price: Decimal,
        btcAmount: Decimal,
        usdAmount: Decimal,
        executedAt: Date,
        walletAfter: Wallet
    ) {
        self.id = id
        self.side = side
        self.price = price
        self.btcAmount = btcAmount
        self.usdAmount = usdAmount
        self.executedAt = executedAt
        self.walletAfter = walletAfter
    }
}
