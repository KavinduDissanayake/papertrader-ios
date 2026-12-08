//
//  BTCFormatter.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Formats BTC amounts to satoshi precision, trimming trailing zeros for
//  readability ("0.02 BTC" not "0.02000000 BTC").
//

import Foundation

/// Formats BTC amounts for display.
public struct BTCFormatter: Sendable {

    public init() {}

    private static let formatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 8
        f.locale = Locale(identifier: "en_US")
        return f
    }()

    /// "0.02 BTC"
    public func btc(_ value: Decimal, symbol: Bool = true) -> String {
        let number = Self.formatter.string(from: value as NSDecimalNumber) ?? "0"
        return symbol ? "\(number) BTC" : number
    }
}
