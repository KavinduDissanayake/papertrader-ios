//
//  OrderSide+Identifiable.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Domain

/// Lets `.sheet(item:)` present the trade sheet for a side.
extension OrderSide: @retroactive Identifiable {
    public var id: String { rawValue }
}
