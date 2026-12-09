//
//  PortfolioSnapshot+Sample.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Sample data for widget placeholders, the widget gallery and previews.
//

import Foundation
import Domain

extension PortfolioSnapshot {
    static let sampleProfit = PortfolioSnapshot(wallet: Wallet(usd: 5_000, btc: Decimal(string: "0.064")!), price: 97_412.5)
    static let sampleLoss = PortfolioSnapshot(wallet: Wallet(usd: 5_000, btc: Decimal(string: "0.064")!), price: 71_250)
    /// Offline: the wallet is known, the price is not.
    static let sampleNoPrice = PortfolioSnapshot(wallet: Wallet(usd: 5_000, btc: Decimal(string: "0.064")!), price: nil)
}
