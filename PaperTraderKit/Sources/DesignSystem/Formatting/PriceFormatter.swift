//
//  PriceFormatter.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Brief: "format and display the quote currency as USD throughout your app's UI".
//
//  Design note:
//  Binance quotes BTC against USDT, but the product requirement is to show
//  "USD" everywhere. This is the ONE place that decides how money is
//  rendered, so the symbol can never leak as "USDT" from some view.
//

import Foundation

/// Formats USD amounts for display.
public struct PriceFormatter: Sendable {

    public init() {}

    private static let currency: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.currencySymbol = "$"
        f.locale = Locale(identifier: "en_US")
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }()

    private static let signedCurrency: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.currencySymbol = "$"
        f.locale = Locale(identifier: "en_US")
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        f.positivePrefix = "+$"
        f.negativePrefix = "-$"
        return f
    }()

    private static let percent: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .percent
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        f.positivePrefix = "+"
        f.locale = Locale(identifier: "en_US")
        return f
    }()

    /// "$97,412.50"
    public func usd(_ value: Decimal) -> String {
        Self.currency.string(from: value as NSDecimalNumber) ?? "$0.00"
    }

    /// "+$120.00" / "-$35.10" — for P&L.
    public func signedUSD(_ value: Decimal) -> String {
        Self.signedCurrency.string(from: value as NSDecimalNumber) ?? "$0.00"
    }

    /// 0.0123 → "+1.23%"
    public func percent(_ fraction: Decimal) -> String {
        Self.percent.string(from: fraction as NSDecimalNumber) ?? "0.00%"
    }
}
