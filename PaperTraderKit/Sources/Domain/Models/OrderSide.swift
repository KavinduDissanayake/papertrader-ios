//
//  OrderSide.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Direction of a market order.
//

import Foundation

/// Whether the user is buying BTC with USD or selling BTC for USD.
public enum OrderSide: String, Codable, Sendable, CaseIterable {
    case buy
    case sell
}
