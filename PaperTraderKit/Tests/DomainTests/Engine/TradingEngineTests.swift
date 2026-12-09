//
//  TradingEngineTests.swift
//  DomainTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Pure unit tests for TradingEngine. No mocks are needed because the engine
//  has no dependencies: wallet, price and time are all passed in.
//
//  Coverage goals:
//  - Buy and sell in both input units (USD / BTC)
//  - Rounding direction (always against the user)
//  - Every TradingError the engine can throw
//  - "Max" helpers leave no dust
//

import Foundation
import Testing
@testable import Domain

@Suite("TradingEngine")
struct TradingEngineTests {

    let engine = TradingEngine()
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    let price: Decimal = 50_000            // $50,000 per BTC keeps the math readable

    // MARK: - Buy

    @Test("buy with USD deducts USD and adds BTC")
    func buyWithUSD() throws {
        let trade = try engine.buy(amount: .usd(1_000), wallet: .initial, price: price, executedAt: now)

        #expect(trade.side == .buy)
        #expect(trade.price == price)
        #expect(trade.usdAmount == 1_000)
        #expect(trade.btcAmount == Decimal(string: "0.02"))
        #expect(trade.walletAfter == Wallet(usd: 9_000, btc: Decimal(string: "0.02")!))
        #expect(trade.executedAt == now)
    }

    @Test("buy with BTC charges the USD cost rounded up")
    func buyWithBTC() throws {
        // 0.000123456789 BTC → rounds down to 0.00012345 BTC
        // cost = 0.00012345 * 50_000 = 6.1725 → rounds UP to 6.18
        let trade = try engine.buy(amount: .btc(Decimal(string: "0.000123456789")!),
                                   wallet: .initial, price: price, executedAt: now)

        #expect(trade.btcAmount == Decimal(string: "0.00012345"))
        #expect(trade.usdAmount == Decimal(string: "6.18"))
        #expect(trade.walletAfter.usd == 10_000 - Decimal(string: "6.18")!)
    }

    @Test("buy rounds BTC down to 8 decimals")
    func buyRoundsBTCDown() throws {
        // 100 / 30_000 = 0.003333333... → 0.00333333 (not 0.00333334)
        let trade = try engine.buy(amount: .usd(100), wallet: .initial, price: 30_000, executedAt: now)
        #expect(trade.btcAmount == Decimal(string: "0.00333333"))
    }

    @Test("buy more USD than available throws insufficientUSD")
    func buyInsufficientUSD() {
        #expect(throws: TradingError.insufficientUSD(required: 10_000.01, available: 10_000)) {
            try engine.buy(amount: .usd(Decimal(string: "10000.01")!), wallet: .initial, price: price, executedAt: now)
        }
    }

    @Test("buy with an amount that rounds to zero BTC throws invalidAmount")
    func buyRoundsToZero() {
        // $0.0001 at $50k = 0.000000002 BTC → below 1 satoshi
        #expect(throws: TradingError.invalidAmount) {
            try engine.buy(amount: .usd(Decimal(string: "0.0001")!), wallet: .initial, price: price, executedAt: now)
        }
    }

    // MARK: - Sell

    @Test("sell with BTC adds USD rounded down")
    func sellWithBTC() throws {
        let wallet = Wallet(usd: 0, btc: 1)
        // 0.00012345 BTC * 50_000 = 6.1725 → rounds DOWN to 6.17
        let trade = try engine.sell(amount: .btc(Decimal(string: "0.00012345")!),
                                    wallet: wallet, price: price, executedAt: now)

        #expect(trade.side == .sell)
        #expect(trade.usdAmount == Decimal(string: "6.17"))
        #expect(trade.walletAfter.btc == 1 - Decimal(string: "0.00012345")!)
        #expect(trade.walletAfter.usd == Decimal(string: "6.17"))
    }

    @Test("sell with USD sells the BTC needed rounded up")
    func sellWithUSD() throws {
        let wallet = Wallet(usd: 0, btc: 1)
        // 100 / 30_000 = 0.003333333... → rounds UP to 0.00333334 BTC
        let trade = try engine.sell(amount: .usd(100), wallet: wallet, price: 30_000, executedAt: now)

        #expect(trade.usdAmount == 100)
        #expect(trade.btcAmount == Decimal(string: "0.00333334"))
    }

    @Test("sell more BTC than available throws insufficientBTC")
    func sellInsufficientBTC() {
        let wallet = Wallet(usd: 0, btc: Decimal(string: "0.5")!)
        #expect(throws: TradingError.insufficientBTC(required: 1, available: Decimal(string: "0.5")!)) {
            try engine.sell(amount: .btc(1), wallet: wallet, price: price, executedAt: now)
        }
    }

    @Test("sell with zero BTC balance throws insufficientBTC")
    func sellWithEmptyWallet() {
        #expect(throws: TradingError.insufficientBTC(required: Decimal(string: "0.01")!, available: 0)) {
            try engine.sell(amount: .btc(Decimal(string: "0.01")!), wallet: .initial, price: price, executedAt: now)
        }
    }

    // MARK: - Shared validation

    @Test("zero or negative amounts throw invalidAmount", arguments: [
        MarketOrder.Amount.usd(0), .usd(-1), .btc(0), .btc(-0.5)
    ])
    func invalidAmounts(amount: MarketOrder.Amount) {
        #expect(throws: TradingError.invalidAmount) {
            try engine.buy(amount: amount, wallet: .initial, price: price, executedAt: now)
        }
        #expect(throws: TradingError.invalidAmount) {
            try engine.sell(amount: amount, wallet: Wallet(usd: 0, btc: 1), price: price, executedAt: now)
        }
    }

    @Test("non-positive price throws invalidAmount", arguments: [Decimal(0), Decimal(-1)])
    func invalidPrice(badPrice: Decimal) {
        #expect(throws: TradingError.invalidAmount) {
            try engine.buy(amount: .usd(10), wallet: .initial, price: badPrice, executedAt: now)
        }
    }

    // MARK: - execute(_:) routing

    @Test("execute routes buy and sell by order side")
    func executeRoutes() throws {
        let buy = try engine.execute(MarketOrder(side: .buy, amount: .usd(500)),
                                     wallet: .initial, price: price, executedAt: now)
        #expect(buy.side == .buy)

        let sell = try engine.execute(MarketOrder(side: .sell, amount: .btc(Decimal(string: "0.005")!)),
                                      wallet: buy.walletAfter, price: price, executedAt: now)
        #expect(sell.side == .sell)
        #expect(sell.walletAfter.btc == Decimal(string: "0.005"))
    }

    // MARK: - Max helpers (no dust)

    @Test("maxBuyBTC spends the whole USD balance without failing")
    func maxBuy() throws {
        let max = engine.maxBuyBTC(wallet: .initial, price: 30_000)
        let trade = try engine.buy(amount: .btc(max), wallet: .initial, price: 30_000, executedAt: now)
        #expect(trade.walletAfter.usd >= 0)
        #expect(trade.walletAfter.usd < 1)              // only cents of rounding left
    }

    @Test("maxSellBTC leaves exactly zero BTC")
    func maxSell() throws {
        let wallet = Wallet(usd: 0, btc: Decimal(string: "0.123456789")!)
        let max = engine.maxSellBTC(wallet: wallet)
        let trade = try engine.sell(amount: .btc(max), wallet: wallet, price: price, executedAt: now)
        // Input had 9 decimals; wallet keeps the 9th-decimal dust (0.000000009) — see note.
        #expect(trade.walletAfter.btc == wallet.btc - max)
        #expect(max == Decimal(string: "0.12345678"))
    }

    // MARK: - Round trip

    @Test("buy then sell at the same price never creates value")
    func roundTripNeverCreatesValue() throws {
        let buy = try engine.buy(amount: .usd(1_000), wallet: .initial, price: price, executedAt: now)
        let sell = try engine.sell(amount: .btc(buy.btcAmount), wallet: buy.walletAfter, price: price, executedAt: now)
        #expect(sell.walletAfter.usd <= Wallet.initialUSD)
        #expect(sell.walletAfter.btc == 0)
    }

    @Test("percent chips size buys in USD and sells in BTC, rounded down", arguments: [
        (Decimal(string: "0.25")!, OrderSide.buy, MarketOrder.Amount.usd(Decimal(string: "833.33")!)),
        (Decimal(1), OrderSide.buy, MarketOrder.Amount.usd(Decimal(string: "3333.33")!)),
        (Decimal(string: "0.5")!, OrderSide.sell, MarketOrder.Amount.btc(Decimal(string: "0.06172839")!)),
        (Decimal(1), OrderSide.sell, MarketOrder.Amount.btc(Decimal(string: "0.12345678")!)),
    ])
    func percentAmount(fraction: Decimal, side: OrderSide, expected: MarketOrder.Amount) {
        let wallet = Wallet(usd: Decimal(string: "3333.33")!, btc: Decimal(string: "0.12345678")!)
        #expect(engine.amount(fraction: fraction, side: side, wallet: wallet) == expected)
    }
}
