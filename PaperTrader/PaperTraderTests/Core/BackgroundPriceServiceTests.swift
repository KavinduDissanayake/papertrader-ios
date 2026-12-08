//
//  BackgroundPriceServiceTests.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One background refresh pass against fakes: what reaches the Live
//  Activity and widgets, and that the next run is always scheduled.
//

import Foundation
import Testing
import Domain
@testable import PaperTrader

@MainActor
@Suite("Background price refresh")
struct BackgroundPriceServiceTests {

    private static let holding = Wallet(usd: 5_000, btc: Decimal(string: "0.05")!)

    private let spy = SystemSpy()

    private func makeService(price: Decimal?) -> BackgroundPriceService {
        BackgroundPriceService(prices: FakePrice(value: price),
                               wallets: FakeWallet(value: Self.holding),
                               liveActivity: spy,
                               widgets: spy,
                               scheduler: spy)
    }

    @Test func refreshUpdatesActivityReloadsWidgetsAndReschedules() async {
        let before = Date.now
        await makeService(price: 60_000).refresh()

        #expect(spy.activityUpdates.map(\.snapshot.totalValue) == [PortfolioSnapshot(wallet: Self.holding, price: 60_000).totalValue])
        #expect(spy.activityUpdates.first.map { ($0.snapshot.updatedAt ?? .distantPast) >= before } == true)
        #expect(spy.activityUpdates.first.map { $0.staleDate > before } == true)
        #expect(spy.widgetReloads == 1)
        #expect(spy.scheduled.map(\.identifier) == [BackgroundPriceService.taskIdentifier])
        #expect(spy.scheduled.first.map { $0.date >= before.addingTimeInterval(BackgroundPriceService.refreshInterval) } == true)
    }

    @Test func failedFetchSkipsUpdatesButStillReschedules() async {
        await makeService(price: nil).refresh()

        #expect(spy.activityUpdates.isEmpty)
        #expect(spy.widgetReloads == 0)
        #expect(spy.scheduled.count == 1)
    }
}

private struct FakePrice: LatestPriceFetching {
    let value: Decimal?
    func latestPrice() async -> Decimal? { value }
}

private struct FakeWallet: WalletRepository {
    let value: Wallet
    func wallet() async throws -> Wallet { value }
    func reset() async throws {}
}

/// Records every system call. `@unchecked Sendable`: each test awaits one refresh, so nothing touches it concurrently.
private final class SystemSpy: LiveActivityRefreshing, WidgetReloading, AppRefreshScheduling, @unchecked Sendable {
    private(set) var activityUpdates: [(snapshot: PortfolioSnapshot, staleDate: Date)] = []
    private(set) var widgetReloads = 0
    private(set) var scheduled: [(identifier: String, date: Date)] = []

    func update(_ snapshot: PortfolioSnapshot, staleDate: Date) async {
        activityUpdates.append((snapshot, staleDate))
    }

    func reloadAllTimelines() {
        widgetReloads += 1
    }

    func schedule(identifier: String, earliestBeginDate: Date) throws {
        scheduled.append((identifier, earliestBeginDate))
    }
}
