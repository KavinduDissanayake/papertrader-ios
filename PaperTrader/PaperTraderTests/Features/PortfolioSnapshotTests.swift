//
//  PortfolioSnapshotTests.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The numbers a widget timeline entry and the Live Activity show.
//

import Foundation
import Testing
import Domain

@Suite("Portfolio snapshot (widget entry and Live Activity content)")
struct PortfolioSnapshotTests {

    private static let holding = Wallet(usd: 5_000, btc: Decimal(string: "0.1")!)

    @Test("values the wallet at the price and reports P&L against $10,000")
    func values() {
        let snapshot = PortfolioSnapshot(wallet: Self.holding, price: 60_000)

        #expect(snapshot.positionValue == 6_000)
        #expect(snapshot.totalValue == 11_000)
        #expect(snapshot.profitLoss == 1_000)
        #expect(snapshot.profitLossFraction == Decimal(string: "0.1"))
    }

    @Test("a loss is negative")
    func loss() {
        let snapshot = PortfolioSnapshot(wallet: Self.holding, price: 40_000)

        #expect(snapshot.profitLoss == -1_000)
        #expect(snapshot.profitLossFraction == Decimal(string: "-0.1"))
    }

    @Test("without a price the values that need one are unknown, not zero")
    func noPrice() {
        let snapshot = PortfolioSnapshot(wallet: Self.holding, price: nil)

        #expect(snapshot.positionValue == nil)
        #expect(snapshot.totalValue == nil)
        #expect(snapshot.profitLoss == nil)
    }

    @Test("a wallet with no BTC needs no price")
    func noBTC() {
        let snapshot = PortfolioSnapshot(wallet: .initial, price: nil)

        #expect(snapshot.positionValue == 0)
        #expect(snapshot.totalValue == 10_000)
        #expect(snapshot.profitLoss == 0)
    }

    @Test("survives the JSON round trip ActivityKit puts the content through")
    func codable() throws {
        let snapshot = PortfolioSnapshot(wallet: Wallet(usd: Decimal(string: "8746.04")!, btc: Decimal(string: "0.0262")!),
                                         price: Decimal(string: "97412.5"))

        let decoded = try JSONDecoder().decode(PortfolioSnapshot.self, from: JSONEncoder().encode(snapshot))

        #expect(decoded == snapshot)
    }
}
