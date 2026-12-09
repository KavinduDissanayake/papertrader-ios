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
    /// The "Show on Lock Screen" choice, kept across launches. On until the user turns it off.
    var isLiveActivityPreferred: Bool { get nonmutating set }

    func loadWallet() async throws -> Wallet
    func resetWallet() async throws
    /// The latest price with the time it arrived, so the Lock Screen can say how old it is.
    func latestTick() async -> PriceTick?
    func startLiveActivity(_ snapshot: PortfolioSnapshot) async throws
    func updateLiveActivity(_ snapshot: PortfolioSnapshot) async
    func stopLiveActivity() async
}

final class DefaultPortfolioActions: PortfolioActions {

    private let wallet: any WalletRepository
    private let market: any MarketSnapshotProviding
    private let liveActivity: any LiveActivityControlling
    private let preferences: UserDefaults
    private static let preferenceKey = "live_activity_enabled"

    init(wallet: any WalletRepository, market: any MarketSnapshotProviding, liveActivity: any LiveActivityControlling,
         preferences: UserDefaults = .standard) {
        self.wallet = wallet
        self.market = market
        self.liveActivity = liveActivity
        self.preferences = preferences
    }

    var isLiveActivityPreferred: Bool {
        get { preferences.object(forKey: Self.preferenceKey) as? Bool ?? true }
        set { preferences.set(newValue, forKey: Self.preferenceKey) }
    }

    var isLiveActivityAvailable: Bool { liveActivity.isAvailable }
    var isLiveActivityActive: Bool { liveActivity.isActive }

    func loadWallet() async throws -> Wallet {
        try await wallet.wallet()
    }

    func resetWallet() async throws {
        try await wallet.reset()
    }

    func latestTick() async -> PriceTick? {
        await market.latestTick()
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
