//
//  FormatterTests.swift
//  DesignSystemTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Guards the product rule "display USD, never USDT" and the BTC precision.
//

import Foundation
import Testing
@testable import DesignSystem

@Suite("Formatters")
struct FormatterTests {

    let price = PriceFormatter()
    let btc = BTCFormatter()

    @Test("USD uses dollar sign, grouping and two decimals")
    func usdBasic() {
        #expect(price.usd(97_412.5) == "$97,412.50")
        #expect(price.usd(0) == "$0.00")
        #expect(price.usd(Decimal(string: "1234567.891")!) == "$1,234,567.89")
    }

    @Test("USD output never contains USDT")
    func neverUSDT() {
        for value in [Decimal(1), 1_000, 97_412.5, -20] {
            #expect(!price.usd(value).contains("USDT"))
        }
    }

    @Test("signed USD shows explicit sign")
    func signedUSD() {
        #expect(price.signedUSD(120) == "+$120.00")
        #expect(price.signedUSD(-35.1) == "-$35.10")
    }

    @Test("percent formats a fraction with sign")
    func percent() {
        #expect(price.percent(Decimal(string: "0.0123")!) == "+1.23%")
        #expect(price.percent(Decimal(string: "-0.0456")!) == "-4.56%")
    }

    @Test("BTC trims trailing zeros but keeps up to 8 decimals")
    func btcPrecision() {
        #expect(btc.btc(Decimal(string: "0.02")!) == "0.02 BTC")
        #expect(btc.btc(Decimal(string: "0.00012345")!) == "0.00012345 BTC")
        #expect(btc.btc(1) == "1.00 BTC")
        #expect(btc.btc(Decimal(string: "0.5")!, symbol: false) == "0.50")
    }
}
