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

@MainActor
@Observable
final class PortfolioViewModel: BaseViewModel<PortfolioActionId> {

    private(set) var wallet: Wallet? {
        // A trade or a reset should reach the Lock Screen at once, not after the throttle window.
        didSet { if wallet != oldValue { lastActivityUpdate = nil } }
    }
    private(set) var price: Decimal?
    /// When `price` arrived. The Live Activity shows its age once updates stop.
    @ObservationIgnored private var priceReceivedAt: Date?

    /// The "Show on Lock Screen" switch. Setting it starts or ends the Live Activity.
    var isLiveActivityOn = false {
        didSet {
            guard isLiveActivityOn != oldValue else { return }
            actions.isLiveActivityPreferred = isLiveActivityOn
            applyLiveActivity()
            trackLiveActivity()
        }
    }
    var isLiveActivityAvailable: Bool { actions.isLiveActivityAvailable }

    @ObservationIgnored private let actions: any PortfolioActions
    @ObservationIgnored private let now: @MainActor () -> Date
    @ObservationIgnored private var lastActivityUpdate: Date?
    /// The Live Activity refresh clock; tests pass a silent one so only their own refreshes run.
    @ObservationIgnored private let ticks: @Sendable () -> AsyncStream<Void>
    /// The system budgets Live Activity updates and the price refreshes every second, so send at most one per window.
    @ObservationIgnored private let activityUpdateInterval: TimeInterval = 5

    init(actions: any PortfolioActions,
         now: @escaping @MainActor () -> Date = { .now },
         ticks: @escaping @Sendable () -> AsyncStream<Void> = PortfolioViewModel.everySecond) {
        self.actions = actions
        self.now = now
        self.ticks = ticks
        super.init()
        // No side effects here: SwiftUI builds throwaway copies on every redraw, and each one would send its own updates.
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

    /// App launch: loads the position and, unless the user turned it off, puts it on the Lock Screen
    /// straight away, so it does not wait for the Portfolio tab to be opened. An activity left by a
    /// previous launch is picked up, not started twice.
    func start() async {
        guard wallet == nil else { return }
        // A failure here is shown and retried by the Portfolio screen's own `load()`.
        wallet = try? await actions.loadWallet()
        await refreshPrice()
        if actions.isLiveActivityPreferred, actions.isLiveActivityAvailable, wallet != nil { isLiveActivityOn = true }
    }

    func load() {
        let actions = self.actions
        dispatch(.loadWallet, work: { try await actions.loadWallet() },
                 onSuccess: { [weak self] in self?.wallet = $0 })
    }

    func refreshPrice() async {
        if let latest = await actions.latestTick() {
            price = latest.price
            priceReceivedAt = latest.receivedAt
        }
        await updateLiveActivityIfDue()
    }

    func reset() {
        let actions = self.actions
        dispatch(.reset, work: { try await actions.resetWallet() },
                 onSuccess: { [weak self] in self?.wallet = .initial })
    }

    // MARK: - Live Activity

    /// The wallet valued at the latest price; `nil` until the wallet has loaded.
    private var snapshot: PortfolioSnapshot? {
        wallet.map { PortfolioSnapshot(wallet: $0, price: price, updatedAt: priceReceivedAt ?? now()) }
    }

    private func applyLiveActivity() {
        let actions = self.actions
        if isLiveActivityOn {
            guard !actions.isLiveActivityActive else { return }                  // already on the Lock Screen
            guard let snapshot else { isLiveActivityOn = false; return } // nothing to show yet
            dispatch(.startLiveActivity,
                     work: { try await actions.startLiveActivity(snapshot) },
                     onSuccess: { [weak self] _ in self?.lastActivityUpdate = self?.now() },
                     onFailure: { [weak self] _ in self?.isLiveActivityOn = false })
        } else {
            guard actions.isLiveActivityActive else { return }
            dispatch(.stopLiveActivity, work: { await actions.stopLiveActivity() }, onSuccess: { _ in })
        }
    }

    /// Keeps the Live Activity current on every tab: the Portfolio screen's own refresh stops when another tab is shown.
    private func trackLiveActivity() {
        guard isLiveActivityOn else { cancel(.trackLiveActivity); return }
        bind(.trackLiveActivity, stream: ticks, onElement: { [weak self] _ in
            Task { await self?.refreshPrice() }
        })
    }

    nonisolated static func everySecond() -> AsyncStream<Void> {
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
        guard isLiveActivityOn else { return }
        // Swiped away on the Lock Screen: show the switch as off instead of updating nothing.
        guard actions.isLiveActivityActive else {
            if !isLoading(for: .startLiveActivity) { isLiveActivityOn = false }
            return
        }
        let current = now()
        if let last = lastActivityUpdate, current.timeIntervalSince(last) < activityUpdateInterval { return }
        lastActivityUpdate = current   // before the await, so overlapping refreshes can't both send
        // Trades placed on the Market tab reach the Lock Screen without opening Portfolio.
        if let latest = try? await actions.loadWallet() { wallet = latest }
        guard let snapshot else { return }
        await actions.updateLiveActivity(snapshot)
    }
}
