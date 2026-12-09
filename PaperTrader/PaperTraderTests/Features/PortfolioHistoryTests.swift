//
//  PortfolioHistoryTests.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
import Domain
import Data
@testable import PaperTrader

@MainActor
@Suite("Portfolio and History")
struct PortfolioHistoryTests {

    private static func trade(_ side: OrderSide, minute: Double, after wallet: Wallet) -> Trade {
        Trade(side: side, price: 50_000, btcAmount: Decimal(string: "0.1")!, usdAmount: 5_000,
              executedAt: Date(timeIntervalSince1970: minute * 60), walletAfter: wallet)
    }

    @Test("portfolio values the wallet at the live price and reports P&L from $10,000")
    func portfolioValue() async throws {
        let ledger = try PersistenceActor.make(inMemory: true)
        try await ledger.record(Self.trade(.buy, minute: 1, after: Wallet(usd: 5_000, btc: Decimal(string: "0.1")!)))
        let market = MarketStore()
        await market.apply(.price(PriceTick(price: 60_000, tradeTime: .now, receivedAt: .now)))

        let vm = PortfolioViewModel(actions: DefaultPortfolioActions(wallet: ledger, market: market, liveActivity: FakeLiveActivity(),
                                                                     preferences: UserDefaults(suiteName: UUID().uuidString)!))
        vm.load()
        await vm.refreshPrice()
        await waitUntil { vm.wallet != nil }

        #expect(vm.totalValue == 11_000)
        #expect(vm.profitAndLoss == 1_000)

        vm.reset()
        await waitUntil { !vm.isLoading(for: .reset) }
        #expect(vm.wallet == .initial)
        #expect(try await ledger.trades().isEmpty)
    }

    @Test("history lists trades newest first")
    func historyOrder() async throws {
        let ledger = try PersistenceActor.make(inMemory: true)
        try await ledger.record(Self.trade(.buy, minute: 1, after: Wallet(usd: 5_000, btc: Decimal(string: "0.1")!)))
        try await ledger.record(Self.trade(.sell, minute: 2, after: .initial))

        let vm = HistoryViewModel(actions: DefaultHistoryActions(ledger: ledger))
        vm.load()
        await waitUntil { vm.trades.count == 2 }

        #expect(vm.trades.map(\.side) == [.sell, .buy])
        #expect(vm.days.count == 1)   // both trades are on 1 Jan 1970
    }

    private func waitUntil(_ condition: @MainActor () -> Bool) async {
        for _ in 0..<200 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        Issue.record("timed out waiting for condition")
    }
}
