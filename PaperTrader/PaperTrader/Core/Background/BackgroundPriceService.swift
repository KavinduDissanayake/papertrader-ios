//
//  BackgroundPriceService.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  BGAppRefreshTask handler: one REST price, one snapshot of the shared
//  ledger, pushed to the Live Activity and widgets. iOS decides when it
//  runs (roughly every 15 min at best), so each run schedules the next.
//

import BackgroundTasks
import Foundation
import os
import WidgetKit
import Domain

final class BackgroundPriceService: BackgroundPriceRefreshing {

    /// Must match `BGTaskSchedulerPermittedIdentifiers` in Info.plist.
    static let taskIdentifier = "com.kdmobileapps.PaperTrader.price-refresh"
    /// iOS treats this as a lower bound and usually runs later.
    static let refreshInterval: TimeInterval = 15 * 60
    /// Survives one missed run before the Lock Screen greys the price out.
    static let staleAfter: TimeInterval = 2 * refreshInterval

    private let prices: any LatestPriceFetching
    private let wallets: any WalletRepository
    private let liveActivity: any LiveActivityRefreshing
    private let widgets: any WidgetReloading
    private let scheduler: any AppRefreshScheduling
    private let logger = Logger(subsystem: "com.kdmobileapps.PaperTrader", category: "BackgroundRefresh")

    init(prices: any LatestPriceFetching,
         wallets: any WalletRepository,
         liveActivity: any LiveActivityRefreshing,
         widgets: any WidgetReloading,
         scheduler: any AppRefreshScheduling) {
        self.prices = prices
        self.wallets = wallets
        self.liveActivity = liveActivity
        self.widgets = widgets
        self.scheduler = scheduler
    }

    func refresh() async {
        // Runs even on failure or expiry: a run that does not reschedule ends background refresh for good.
        defer { scheduleNext() }
        guard let price = await prices.latestPrice() else {
            logger.error("Background refresh: no price from any Binance host")
            return
        }
        guard !Task.isCancelled else { return }
        do {
            let snapshot = PortfolioSnapshot(wallet: try await wallets.wallet(), price: price)
            await liveActivity.update(snapshot, staleDate: .now.addingTimeInterval(Self.staleAfter))
            widgets.reloadAllTimelines()
        } catch {
            logger.error("Background refresh: wallet read failed: \(error.localizedDescription)")
        }
    }

    func scheduleNext() {
        do {
            try scheduler.schedule(identifier: Self.taskIdentifier,
                                   earliestBeginDate: .now.addingTimeInterval(Self.refreshInterval))
        } catch {
            // Expected on the Simulator and when Background App Refresh is off in Settings.
            logger.error("Background refresh: could not schedule: \(error.localizedDescription)")
        }
    }
}

// MARK: - System adapters

struct BGTaskAppRefreshScheduler: AppRefreshScheduling {
    private static let logger = Logger(subsystem: "com.kdmobileapps.PaperTrader", category: "BackgroundRefresh")

    func schedule(identifier: String, earliestBeginDate: Date) throws {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = earliestBeginDate
        // Replaces any pending request with the same identifier, so calling it often is safe.
        if #available(iOS 27, *) {
            // iOS 27 reports some failures only through the callback; they are logged, as the next background entry retries.
            BGTaskScheduler.shared.submitTaskRequest(request) { error in
                if let error { Self.logger.error("Refresh not scheduled: \(error.localizedDescription, privacy: .public)") }
            }
        } else {
            try BGTaskScheduler.shared.submit(request)
        }
    }
}

struct WidgetCenterReloader: WidgetReloading {
    func reloadAllTimelines() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
