//
//  TradeViewModelTests.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
import Domain
@testable import PaperTrader

@MainActor
@Suite("TradeViewModel")
struct TradeViewModelTests {

    private func makeViewModel(side: OrderSide = .buy, price: Decimal? = 50_000,
                               orders: FakeOrders = FakeOrders()) async -> TradeViewModel {
        let vm = TradeViewModel(side: side, livePrice: { price },
                                actions: DefaultTradeActions(wallet: FakeWallet(Wallet(usd: 1000, btc: Decimal(string: "0.02")!)),
                                                             orders: orders))
        vm.onAppear()
        await waitUntil { vm.wallet != nil }
        return vm
    }

    @Test("buy starts in USD and shows the BTC estimate at the live price")
    func estimate() async {
        let vm = await makeViewModel()
        vm.amountText = "100"

        #expect(vm.unit == .usd)
        #expect(vm.estimate == Decimal(string: "0.002"))
        #expect(vm.canConfirm)
    }

    @Test("Max on sell fills the whole BTC balance in BTC")
    func maxSell() async {
        let vm = await makeViewModel(side: .sell)
        vm.selectPercent(1)

        #expect(vm.unit == .btc)
        #expect(vm.amount == Decimal(string: "0.02"))
    }

    @Test("cannot confirm without an amount or a live price", arguments: ["", "0", "abc"])
    func cannotConfirm(text: String) async {
        let vm = await makeViewModel()
        vm.amountText = text
        #expect(!vm.canConfirm)
    }

    // Why: USD has no unit below a cent and BTC none below a satoshi, so a digit past that must never
    // reach the field: the order would silently round it away.
    @Test("the amount field accepts only the decimals its unit has")
    func amountTextFollowsUnit() async {
        let vm = await makeViewModel()
        #expect(vm.acceptsAmountText("12.34"))
        #expect(!vm.acceptsAmountText("12.345"))

        vm.unit = .btc
        #expect(vm.acceptsAmountText("0.12345678"))
        #expect(!vm.acceptsAmountText("0.123456789"))
    }

    @Test("confirm sends the order and keeps the executed trade")
    func confirmSucceeds() async {
        let orders = FakeOrders()
        let vm = await makeViewModel(orders: orders)
        vm.amountText = "100"
        vm.confirm()
        await waitUntil { vm.executedTrade != nil }

        #expect(await orders.received == [MarketOrder(side: .buy, amount: .usd(100))])
        #expect(vm.wallet == vm.executedTrade?.walletAfter)
    }

    @Test("a refused order shows its message")
    func confirmFails() async {
        // Within the balance on screen, refused at execution (the wallet changed underneath).
        let vm = await makeViewModel(orders: FakeOrders(error: .insufficientUSD(required: 100, available: 50)))
        vm.amountText = "100"
        vm.confirm()
        await waitUntil { vm.errorMessage != nil }

        #expect(vm.errorMessage == "Insufficient USD balance.")
        #expect(vm.executedTrade == nil)
    }

    // Why: finding out after the tap is a poor experience; the user should see the reason while typing.
    @Test("more than the balance disables the button and says why, before any tap")
    func overBalanceIsBlockedUpFront() async {
        let orders = FakeOrders()
        let vm = await makeViewModel(orders: orders)
        vm.amountText = "5000"   // wallet holds $1,000

        #expect(!vm.canConfirm)
        #expect(vm.errorMessage == "Insufficient USD balance.")
        vm.confirm()
        #expect(await orders.received.isEmpty)
    }

    // Why: SwiftUI disables the button only on the next redraw, so two fast taps can both reach confirm().
    @Test("a double tap places one order")
    func doubleTapPlacesOneOrder() async {
        let orders = FakeOrders()
        let vm = await makeViewModel(orders: orders)
        vm.amountText = "100"
        vm.confirm()
        vm.confirm()
        await waitUntil { vm.executedTrade != nil }

        #expect(await orders.received.count == 1)
    }

    private func waitUntil(_ condition: @MainActor () -> Bool) async {
        for _ in 0..<200 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        Issue.record("timed out waiting for condition")
    }
}

private struct FakeWallet: WalletRepository {
    let value: Wallet
    init(_ value: Wallet) { self.value = value }
    func wallet() async throws -> Wallet { value }
    func reset() async throws {}
}

private actor FakeOrders: OrderPlacing {
    private(set) var received: [MarketOrder] = []
    private let error: TradingError?

    init(error: TradingError? = nil) { self.error = error }

    func execute(_ order: MarketOrder) async throws(TradingError) -> Trade {
        received.append(order)
        if let error { throw error }
        return Trade(side: order.side, price: 50_000, btcAmount: Decimal(string: "0.002")!, usdAmount: 100,
                     executedAt: .now, walletAfter: Wallet(usd: 900, btc: Decimal(string: "0.022")!))
    }
}
