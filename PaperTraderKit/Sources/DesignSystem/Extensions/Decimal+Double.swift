//
//  Decimal+Double.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Charts and numeric transitions take Double; money stays Decimal everywhere else.
//

import Foundation

public extension Decimal {
    var doubleValue: Double { NSDecimalNumber(decimal: self).doubleValue }
}
