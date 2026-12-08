//
//  PortfolioViewModel.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Balances, live total value and P&L against the starting $10,000,
//  resetting the account, and the position Live Activity.
//

import Foundation
import Observation
import Domain

nonisolated enum PortfolioActionId: ActionIdType {
    case loadWallet
    case reset
    case startLiveActivity
    case stopLiveActivity
    case trackLiveActivity
}

@MainActor
@Observable
final class PortfolioViewModel: BaseViewModel<PortfolioActionId> {

    private(set) var wallet: Wallet? {
        // A trade or a reset should reach the Lock Screen at once, not after the throttle window.
        didSet { if wallet != oldValue { lastActivityUpdate = nil } }
    }
    private(set) var price: Decimal?

    /// The "Show on Lock Screen" switch. Setting it starts or ends the Live Activity.
    var isLiveActivityOn = false {
        didSet { if isLiveActivityOn != oldValue { applyLiveActivity(); trackLiveActivity() } }
    }
    var isLiveActivityAvailable: Bool { liveActivity.isAvailable }

    @ObservationIgnored private let walletRepository: any WalletRepository
    @ObservationIgnored private let market: any MarketSnapshotProviding
    @ObservationIgnored private let liveActivity: any LiveActivityControlling
    @ObservationIgnored private let now: @MainActor () -> Date
    @ObservationIgnored private var lastActivityUpdate: Date?
    /// The system budgets Live Activity updates and the price refreshes every second, so send at most one per window.
    @ObservationIgnored private let activityUpdateInterval: TimeInterval = 5

    init(wallet: any WalletRepository,
         market: any MarketSnapshotProviding,
         liveActivity: any LiveActivityControlling,
         now: @escaping @MainActor () -> Date = { .now }) {
        self.walletRepository = wallet
        self.market = market
        self.liveActivity = liveActivity
        self.now = now
        super.init()
        // An activity left on the Lock Screen by a previous launch: show the switch as on.
        if liveActivity.isActive { isLiveActivityOn = true }
    }

    var totalValue: Decimal? {
        guard let wallet, let price else { return nil }
        return wallet.totalValue(at: price)
    }

    var profitAndLoss: Decimal? {
        totalValue.map { $0 - Wallet.initial.totalValue(at: 0) }
    }

    /// P&L as a fraction of the starting balance: 0.0125 = +1.25 %.
    var profitAndLossFraction: Decimal? {
        profitAndLoss.map { $0 / Wallet.initialUSD }
    }

    func load() {
        let repository = walletRepository
        dispatch(.loadWallet, work: { try await repository.wallet() },
                 onSuccess: { [weak self] in self?.wallet = $0 })
    }

    func refreshPrice() async {
        if let tick = await market.latestTick() { price = tick.price }
        await updateLiveActivityIfDue()
    }

    func reset() {
        let repository = walletRepository
        dispatch(.reset, work: { try await repository.reset() },
                 onSuccess: { [weak self] in self?.wallet = .initial })
    }

    // MARK: - Live Activity

    /// The wallet valued at the latest price; `nil` until the wallet has loaded.
    private var snapshot: PortfolioSnapshot? {
        wallet.map { PortfolioSnapshot(wallet: $0, price: price) }
    }

    private func applyLiveActivity() {
        let controller = liveActivity
        if isLiveActivityOn {
            guard !controller.isActive else { return }                  // already on the Lock Screen
            guard let snapshot else { isLiveActivityOn = false; return } // nothing to show yet
            dispatch(.startLiveActivity,
                     work: { try await controller.start(snapshot) },
                     onSuccess: { [weak self] _ in self?.lastActivityUpdate = self?.now() },
                     onFailure: { [weak self] _ in self?.isLiveActivityOn = false })
        } else {
            guard controller.isActive else { return }
            dispatch(.stopLiveActivity, work: { await controller.end() }, onSuccess: { _ in })
        }
    }

    /// Keeps the Live Activity current on every tab: the Portfolio screen's own refresh stops when another tab is shown.
    private func trackLiveActivity() {
        guard isLiveActivityOn else { cancel(.trackLiveActivity); return }
        bind(.trackLiveActivity, stream: { Self.everySecond() }, onElement: { [weak self] _ in
            Task { await self?.refreshPrice() }
        })
    }

    nonisolated private static func everySecond() -> AsyncStream<Void> {
        AsyncStream { continuation in
            let task = Task {
                while !Task.isCancelled {
                    continuation.yield()
                    try? await Task.sleep(for: .seconds(1))
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func updateLiveActivityIfDue() async {
        guard isLiveActivityOn, liveActivity.isActive, let snapshot else { return }
        let current = now()
        if let last = lastActivityUpdate, current.timeIntervalSince(last) < activityUpdateInterval { return }
        lastActivityUpdate = current
        await liveActivity.update(snapshot)
    }
}
