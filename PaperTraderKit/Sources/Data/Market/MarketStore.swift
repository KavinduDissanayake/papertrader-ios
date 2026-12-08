//
//  MarketStore.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Holds the latest live price so the trading engine can read "the price at
//  tap time" without owning the WebSocket. Whoever consumes the stream feeds
//  each event in with `apply(_:)`.
//

import Foundation
import Domain

public actor MarketStore: MarketSnapshotProviding {

    private var tick: PriceTick?

    public init() {}

    public func apply(_ event: MarketEvent) {
        if case .price(let newTick) = event { tick = newTick }
    }

    public func latestTick() -> PriceTick? { tick }
}
