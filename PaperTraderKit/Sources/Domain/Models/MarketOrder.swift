//
//  MarketOrder.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  What the user asks for when tapping Buy or Sell. The amount can be
//  expressed in either currency; the engine converts using the live price.
//

import Foundation

/// Brief: tapping Buy or Sell executes a market order locally at the live
/// WebSocket price. (Entering the amount in USD *or* BTC is our own UX choice.)
/// A request to execute a market order at the current live price.
public struct MarketOrder: Equatable, Sendable {

    /// Which currency the user typed the amount in.
    public enum Amount: Equatable, Sendable {
        /// Spend / receive this many USD.
        case usd(Decimal)
        /// Buy / sell this many BTC.
        case btc(Decimal)

        /// The raw number regardless of unit. Used for validation (> 0).
        public var value: Decimal {
            switch self {
            case .usd(let v), .btc(let v): return v
            }
        }
    }

    public let side: OrderSide
    public let amount: Amount

    public init(side: OrderSide, amount: Amount) {
        self.side = side
        self.amount = amount
    }
}
