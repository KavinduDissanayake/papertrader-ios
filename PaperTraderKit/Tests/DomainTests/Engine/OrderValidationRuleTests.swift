//
//  OrderValidationRuleTests.swift
//  DomainTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Each rule is tested in isolation, then the standard pipeline is tested
//  for ordering (first failure wins). `now` is a fixed date so the stale
//  price tests are deterministic.
//

import Foundation
import Testing
@testable import Domain

@Suite("Order validation rules")
struct OrderValidationRuleTests {

    let now = Date(timeIntervalSince1970: 1_700_000_000)
    let price: Decimal = 50_000

    /// A tick received `secondsAgo` before `now`.
    func tick(secondsAgo: TimeInterval) -> PriceTick {
        PriceTick(price: price,
                  tradeTime: now.addingTimeInterval(-secondsAgo),
                  receivedAt: now.addingTimeInterval(-secondsAgo))
    }

    func context(
        side: OrderSide = .buy,
        amount: MarketOrder.Amount = .usd(100),
        wallet: Wallet = .initial,
        tick: PriceTick? = nil
    ) -> OrderContext {
        OrderContext(order: MarketOrder(side: side, amount: amount),
                     wallet: wallet, latestTick: tick, now: now)
    }

    // MARK: - PositiveAmountRule

    @Test("positive amount passes")
    func positiveAmountPasses() throws {
        try PositiveAmountRule().validate(context(amount: .usd(1)))
    }

    @Test("zero or negative amount fails", arguments: [MarketOrder.Amount.usd(0), .btc(-1)])
    func nonPositiveAmountFails(amount: MarketOrder.Amount) {
        #expect(throws: TradingError.invalidAmount) {
            try PositiveAmountRule().validate(context(amount: amount))
        }
    }

    // MARK: - FreshPriceRule

    @Test("no tick yet → priceUnavailable")
    func noTick() {
        #expect(throws: TradingError.priceUnavailable) {
            try FreshPriceRule().validate(context(tick: nil))
        }
    }

    @Test("tick within window passes", arguments: [0.0, 1.0, 4.9, 5.0])
    func freshTickPasses(age: TimeInterval) throws {
        try FreshPriceRule(maxAge: 5).validate(context(tick: tick(secondsAgo: age)))
    }

    @Test("tick older than window → stalePrice with its age")
    func staleTickFails() {
        #expect(throws: TradingError.stalePrice(age: 12)) {
            try FreshPriceRule(maxAge: 5).validate(context(tick: tick(secondsAgo: 12)))
        }
    }

    @Test("custom window is respected")
    func customWindow() throws {
        try FreshPriceRule(maxAge: 30).validate(context(tick: tick(secondsAgo: 20)))
    }

    // MARK: - MinimumOrderRule

    @Test("USD order at or above minimum passes")
    func minimumUSDPasses() throws {
        try MinimumOrderRule(minimumUSD: 1).validate(context(amount: .usd(1), tick: tick(secondsAgo: 0)))
    }

    @Test("USD order below minimum fails")
    func minimumUSDFails() {
        #expect(throws: TradingError.belowMinimumOrder(minimumUSD: 1)) {
            try MinimumOrderRule(minimumUSD: 1).validate(context(amount: .usd(Decimal(string: "0.5")!),
                                                                 tick: tick(secondsAgo: 0)))
        }
    }

    @Test("BTC order is converted at live price before comparing")
    func minimumBTCConverted() {
        // 0.00001 BTC * 50_000 = $0.50 → below $1 minimum
        #expect(throws: TradingError.belowMinimumOrder(minimumUSD: 1)) {
            try MinimumOrderRule(minimumUSD: 1).validate(context(amount: .btc(Decimal(string: "0.00001")!),
                                                                 tick: tick(secondsAgo: 0)))
        }
    }

    @Test("minimum rule needs a price")
    func minimumNeedsPrice() {
        #expect(throws: TradingError.priceUnavailable) {
            try MinimumOrderRule().validate(context(amount: .usd(100), tick: nil))
        }
    }

    // MARK: - SufficientBalanceRule

    @Test("buy within USD balance passes")
    func buyWithinBalance() throws {
        try SufficientBalanceRule().validate(context(side: .buy, amount: .usd(10_000), tick: tick(secondsAgo: 0)))
    }

    @Test("buy over USD balance fails")
    func buyOverBalance() {
        #expect(throws: TradingError.insufficientUSD(required: 10_001, available: 10_000)) {
            try SufficientBalanceRule().validate(context(side: .buy, amount: .usd(10_001), tick: tick(secondsAgo: 0)))
        }
    }

    @Test("buy in BTC converts cost at live price")
    func buyBTCOverBalance() {
        // 1 BTC * 50_000 = 50_000 > 10_000
        #expect(throws: TradingError.insufficientUSD(required: 50_000, available: 10_000)) {
            try SufficientBalanceRule().validate(context(side: .buy, amount: .btc(1), tick: tick(secondsAgo: 0)))
        }
    }

    @Test("sell within BTC balance passes")
    func sellWithinBalance() throws {
        let wallet = Wallet(usd: 0, btc: 1)
        try SufficientBalanceRule().validate(context(side: .sell, amount: .btc(1), wallet: wallet, tick: tick(secondsAgo: 0)))
    }

    @Test("sell over BTC balance fails")
    func sellOverBalance() {
        let wallet = Wallet(usd: 0, btc: Decimal(string: "0.5")!)
        #expect(throws: TradingError.insufficientBTC(required: 1, available: Decimal(string: "0.5")!)) {
            try SufficientBalanceRule().validate(context(side: .sell, amount: .btc(1), wallet: wallet, tick: tick(secondsAgo: 0)))
        }
    }

    @Test("sell in USD converts to BTC needed at live price")
    func sellUSDOverBalance() {
        // $100 / 50_000 = 0.002 BTC needed, wallet has 0.001
        let wallet = Wallet(usd: 0, btc: Decimal(string: "0.001")!)
        #expect(throws: TradingError.insufficientBTC(required: Decimal(string: "0.002")!, available: Decimal(string: "0.001")!)) {
            try SufficientBalanceRule().validate(context(side: .sell, amount: .usd(100), wallet: wallet, tick: tick(secondsAgo: 0)))
        }
    }

    // MARK: - Standard pipeline

    @Test("standard pipeline passes a valid order")
    func pipelinePasses() throws {
        try [any OrderValidationRule].standard.validate(context(amount: .usd(100), tick: tick(secondsAgo: 1)))
    }

    @Test("standard pipeline reports the FIRST failing rule")
    func pipelineFirstFailureWins() {
        // Invalid amount AND stale price AND over balance → PositiveAmountRule runs first.
        #expect(throws: TradingError.invalidAmount) {
            try [any OrderValidationRule].standard.validate(
                context(amount: .usd(-5), wallet: Wallet(usd: 0, btc: 0), tick: tick(secondsAgo: 60))
            )
        }
        // Valid amount but stale price → FreshPriceRule fires before balance check.
        #expect(throws: TradingError.stalePrice(age: 60)) {
            try [any OrderValidationRule].standard.validate(
                context(amount: .usd(1_000_000), wallet: Wallet(usd: 0, btc: 0), tick: tick(secondsAgo: 60))
            )
        }
    }

    @Test("standard pipeline has the four production rules in order")
    func pipelineComposition() {
        let rules = [any OrderValidationRule].standard
        #expect(rules.count == 4)
        #expect(rules[0] is PositiveAmountRule)
        #expect(rules[1] is FreshPriceRule)
        #expect(rules[2] is MinimumOrderRule)
        #expect(rules[3] is SufficientBalanceRule)
    }
}
