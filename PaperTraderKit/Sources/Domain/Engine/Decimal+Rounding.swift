//
//  Decimal+Rounding.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Money-safe rounding helpers. Exchanges never round in the user's favour,
//  so every conversion rounds DOWN (toward zero) to the asset's precision.
//

import Foundation

public extension Decimal {

    /// BTC is divisible to 8 decimal places (1 satoshi).
    static let btcScale = 8
    /// USD is displayed and stored to 2 decimal places (1 cent).
    static let usdScale = 2

    /// Rounds toward zero to `scale` decimal places.
    func rounded(scale: Int, mode: NSDecimalNumber.RoundingMode = .down) -> Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, scale, mode)
        return result
    }

    /// Rounded down to satoshi precision.
    var btcRounded: Decimal { rounded(scale: Decimal.btcScale) }

    /// Rounded down to cent precision.
    var usdRounded: Decimal { rounded(scale: Decimal.usdScale) }
}
