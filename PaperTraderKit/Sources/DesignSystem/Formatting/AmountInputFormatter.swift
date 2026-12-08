//
//  AmountInputFormatter.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Writes a number back into an amount field: the user's decimal separator,
//  no grouping, up to 8 decimals, so it parses straight back.
//

import Foundation

public struct AmountInputFormatter: Sendable {

    public init() {}

    private static let formatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = 8
        return formatter
    }()

    public func string(_ value: Decimal) -> String {
        Self.formatter.string(from: value as NSDecimalNumber) ?? "\(value)"
    }
}
