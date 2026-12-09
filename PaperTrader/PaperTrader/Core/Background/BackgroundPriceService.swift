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
import Utils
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
            Log.warning("Background refresh: no price from any Binance host", category: "BackgroundRefresh")
            return
        }
        guard !Task.isCancelled else { return }
        do {
            let snapshot = PortfolioSnapshot(wallet: try await wallets.wallet(), price: price)
            await liveActivity.update(snapshot, staleDate: .now.addingTimeInterval(Self.staleAfter))
            widgets.reloadAllTimelines()
        } catch {
            Log.error("Background refresh: wallet read failed: \(error.localizedDescription)", category: "BackgroundRefresh")
        }
    }

    func scheduleNext() {
        do {
            try scheduler.schedule(identifier: Self.taskIdentifier,
                                   earliestBeginDate: .now.addingTimeInterval(Self.refreshInterval))
        } catch {
            // Happens when the user has turned Background App Refresh off in Settings.
            Log.error("Background refresh: could not schedule: \(error.localizedDescription)", category: "BackgroundRefresh")
        }
    }
}

// MARK: - System adapters

struct BGTaskAppRefreshScheduler: AppRefreshScheduling {
    func schedule(identifier: String, earliestBeginDate: Date) throws {
        #if targetEnvironment(simulator)
        // The Simulator has no background tasks: asking only produces an error. A real device schedules normally.
        Log.info("Background refresh skipped: not available in the Simulator", category: "BackgroundRefresh")
        #else
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = earliestBeginDate
        // Replaces any pending request with the same identifier, so calling it often is safe.
        if #available(iOS 27, *) {
            // iOS 27 reports some failures only through the callback; they are logged, as the next background entry retries.
            BGTaskScheduler.shared.submitTaskRequest(request) { error in
                if let error { Log.error("Refresh not scheduled: \(error.localizedDescription)", category: "BackgroundRefresh") }
            }
        } else {
            try BGTaskScheduler.shared.submit(request)
        }
        #endif
    }
}

struct WidgetCenterReloader: WidgetReloading {
    func reloadAllTimelines() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
