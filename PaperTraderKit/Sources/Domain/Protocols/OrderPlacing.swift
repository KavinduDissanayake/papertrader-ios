//
//  OrderPlacing.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  What the trade screen needs to execute an order. `PlaceOrderUseCase`
//  is the real one; tests pass a fake.
//

import Foundation

public protocol OrderPlacing: Sendable {
    func execute(_ order: MarketOrder) async throws(TradingError) -> Trade
}
