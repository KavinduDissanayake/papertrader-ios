//
//  MarketSnapshotProviding.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Point-in-time read of the latest price. The ExecuteMarketOrder use case
//  uses this to grab the exact live price at the moment the user taps.
//

import Foundation

/// Access to the most recent live price, if any.
public protocol MarketSnapshotProviding: Sendable {

    /// Latest tick received from the stream, or `nil` before the first one.
    func latestTick() async -> PriceTick?
}
