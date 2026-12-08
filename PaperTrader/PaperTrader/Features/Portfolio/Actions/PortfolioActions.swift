//
//  PortfolioActions.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The Portfolio tab's side effects: the wallet, the latest price and the
//  position Live Activity on the Lock Screen.
//

import Foundation
import Domain

/// Main-actor (the module default) because the Live Activity controller is, and the ViewModel reads its state synchronously.
protocol PortfolioActions: Sendable {
    var isLiveActivityAvailable: Bool { get }
    var isLiveActivityActive: Bool { get }

    func loadWallet() async throws -> Wallet
    func resetWallet() async throws
    func latestPrice() async -> Decimal?
    func startLiveActivity(_ snapshot: PortfolioSnapshot) async throws
    func updateLiveActivity(_ snapshot: PortfolioSnapshot) async
    func stopLiveActivity() async
}

final class DefaultPortfolioActions: PortfolioActions {

    private let wallet: any WalletRepository
    private let market: any MarketSnapshotProviding
    private let liveActivity: any LiveActivityControlling

    init(wallet: any WalletRepository, market: any MarketSnapshotProviding, liveActivity: any LiveActivityControlling) {
        self.wallet = wallet
        self.market = market
        self.liveActivity = liveActivity
    }

    var isLiveActivityAvailable: Bool { liveActivity.isAvailable }
    var isLiveActivityActive: Bool { liveActivity.isActive }

    func loadWallet() async throws -> Wallet {
        try await wallet.wallet()
    }

    func resetWallet() async throws {
        try await wallet.reset()
    }

    func latestPrice() async -> Decimal? {
        await market.latestTick()?.price
    }

    func startLiveActivity(_ snapshot: PortfolioSnapshot) async throws {
        try await liveActivity.start(snapshot)
    }

    func updateLiveActivity(_ snapshot: PortfolioSnapshot) async {
        await liveActivity.update(snapshot)
    }

    func stopLiveActivity() async {
        await liveActivity.end()
    }
}
