//
//  OrderSide.swift
//  Domain
//
//  Direction of a market order.
//

import Foundation

/// Whether the user is buying BTC with USD or selling BTC for USD.
public enum OrderSide: String, Codable, Sendable, CaseIterable {
    case buy
    case sell
}
