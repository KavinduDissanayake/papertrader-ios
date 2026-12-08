//
//  PortfolioSnapshot.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The wallet valued at one price: what the home screen widget and the
//  Live Activity show. Codable so it can travel as Live Activity content.
//

import Foundation

public struct PortfolioSnapshot: Codable, Hashable, Sendable {

    public let usd: Decimal
    public let btc: Decimal
    /// `nil` until a live price has arrived.
    public let price: Decimal?
    /// When these values were read, so a paused Lock Screen can say how old they are.
    /// Optional: content from a build before this field still decodes.
    public let updatedAt: Date?

    public init(wallet: Wallet, price: Decimal?, updatedAt: Date = .now) {
        usd = wallet.usd
        btc = wallet.btc
        self.price = price
        self.updatedAt = updatedAt
    }

    /// BTC held × price. No BTC is worth 0 at any price, so a fresh account needs no price.
    public var positionValue: Decimal? {
        btc == 0 ? 0 : price.map { btc * $0 }
    }

    public var totalValue: Decimal? {
        positionValue.map { usd + $0 }
    }

    /// Profit or loss against the starting $10,000.
    public var profitLoss: Decimal? {
        totalValue.map { $0 - Wallet.initialUSD }
    }

    /// P&L as a fraction of the starting balance: 0.0125 = +1.25 %.
    public var profitLossFraction: Decimal? {
        profitLoss.map { $0 / Wallet.initialUSD }
    }
}
