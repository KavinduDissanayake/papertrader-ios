//
//  BackgroundPriceRefreshing.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Contracts for the background price refresh: the service itself and each
//  system it talks to, so the refresh logic is unit-tested with fakes
//  instead of the network, ActivityKit, WidgetKit and BGTaskScheduler.
//

import Foundation
import Domain
import Data

/// Refreshes the Lock Screen and widgets with a fresh BTC price while the app is in the background.
protocol BackgroundPriceRefreshing: Sendable {
    /// One refresh pass; always ends by scheduling the next one.
    func refresh() async
    /// Asks iOS for the next background refresh.
    func scheduleNext()
}

/// One-shot latest BTC price; `nil` when offline.
protocol LatestPriceFetching: Sendable {
    func latestPrice() async -> Decimal?
}

extension BinancePriceTicker: LatestPriceFetching {}

/// Pushes a snapshot to any position Live Activity already on the Lock Screen.
protocol LiveActivityRefreshing: Sendable {
    func update(_ snapshot: PortfolioSnapshot, staleDate: Date) async
}

protocol WidgetReloading: Sendable {
    func reloadAllTimelines()
}

protocol AppRefreshScheduling: Sendable {
    func schedule(identifier: String, earliestBeginDate: Date) throws
}
