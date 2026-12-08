//
//  PortfolioLiveActivityTests.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The "Show on Lock Screen" switch: start, stop, throttled updates and
//  the edge cases, against a fake instead of ActivityKit.
//

import Foundation
import Testing
import Domain
import Data
@testable import PaperTrader

@MainActor
@Suite("Portfolio Live Activity")
struct PortfolioLiveActivityTests {

    /// A clock the test moves by hand, so throttling is tested without sleeping.
    private final class Clock {
        var now = Date(timeIntervalSince1970: 1_000)
    }

    private struct StartFailed: Error {}
    /// When the fake price arrived; the Lock Screen must show this, not the time of the send.
    private static let tickTime = Date(timeIntervalSince1970: 900)

    private let fake = FakeLiveActivity()
    private let clock = Clock()
    /// Its own suite per test, so the saved switch never touches the simulator app's real defaults.
    private let preferences = UserDefaults(suiteName: UUID().uuidString)!

    /// A loaded view model. `btc` > 0 records one buy that leaves $5,000 and that much BTC.
    private func makeViewModel(btc: Decimal = Decimal(string: "0.1")!, price: Decimal? = 60_000) async throws -> PortfolioViewModel {
        let ledger = try PersistenceActor.make(inMemory: true)
        if btc > 0 {
            try await ledger.record(Trade(side: .buy, price: 50_000, btcAmount: btc, usdAmount: 5_000,
                                          executedAt: .now, walletAfter: Wallet(usd: 5_000, btc: btc)))
        }
        let market = MarketStore()
        if let price {
            await market.apply(.price(PriceTick(price: price, tradeTime: Self.tickTime, receivedAt: Self.tickTime)))
        }
        let vm = PortfolioViewModel(actions: DefaultPortfolioActions(wallet: ledger, market: market, liveActivity: fake,
                                                                     preferences: preferences),
                                    now: { [clock] in clock.now },
                                    ticks: { AsyncStream { _ in } })   // no real-time refreshes racing the test
        vm.load()
        await waitUntil { vm.wallet != nil }
        await vm.refreshPrice()
        return vm
    }

    @Test("on launch the activity starts by default, with no visit to the Portfolio tab")
    func startsOnLaunchByDefault() async throws {
        let fresh = PortfolioViewModel(actions: DefaultPortfolioActions(wallet: try PersistenceActor.make(inMemory: true),
                                                                        market: MarketStore(), liveActivity: fake,
                                                                        preferences: preferences))
        await fresh.start()
        await waitUntil { fake.started.count == 1 }
        #expect(fresh.isLiveActivityOn)
    }

    @Test("turning the switch off is remembered, so the next launch does not start it")
    func offIsRemembered() async throws {
        let vm = try await makeViewModel()
        vm.isLiveActivityOn = true
        await waitUntil { fake.started.count == 1 }
        vm.isLiveActivityOn = false
        await waitUntil { fake.isActive == false }

        let next = PortfolioViewModel(actions: DefaultPortfolioActions(wallet: try PersistenceActor.make(inMemory: true),
                                                                       market: MarketStore(), liveActivity: fake,
                                                                       preferences: preferences))
        await next.start()
        #expect(next.isLiveActivityOn == false)
        #expect(fake.started.count == 1)
    }

    @Test("an activity swiped away on the Lock Screen turns the switch off")
    func dismissedTurnsSwitchOff() async throws {
        let vm = try await makeViewModel()
        vm.isLiveActivityOn = true
        await waitUntil { fake.started.count == 1 }
        fake.isActive = false   // what ActivityKit reports after a swipe-away
        clock.now.addTimeInterval(10)
        await vm.refreshPrice()
        #expect(vm.isLiveActivityOn == false)
    }

    @Test("turning the switch on starts one activity with the position valued at the live price")
    func startsOnce() async throws {
        let vm = try await makeViewModel()

        vm.isLiveActivityOn = true
        await waitUntil { fake.started.count == 1 }
        vm.isLiveActivityOn = true   // same value again: must not start a second activity

        #expect(fake.started.count == 1)
        #expect(fake.started.first?.positionValue == 6_000)   // 0.1 BTC × $60,000
        #expect(fake.started.first?.totalValue == 11_000)
        #expect(fake.started.first?.updatedAt == Self.tickTime)   // the price's age, not "now"
        #expect(fake.started.first?.profitLoss == 1_000)      // against the starting $10,000
    }

    @Test("turning the switch off ends the activity")
    func stops() async throws {
        let vm = try await makeViewModel()
        vm.isLiveActivityOn = true
        await waitUntil { fake.isActive }

        vm.isLiveActivityOn = false
        await waitUntil { fake.endCount == 1 }

        #expect(!fake.isActive)
        #expect(!vm.isLiveActivityOn)
    }

    @Test("price refreshes update the activity at most once every 5 seconds")
    func throttlesUpdates() async throws {
        let vm = try await makeViewModel()
        vm.isLiveActivityOn = true
        await waitUntil { fake.isActive && !vm.isLoading(for: .startLiveActivity) }

        clock.now += 1
        await vm.refreshPrice()
        clock.now += 3     // 4 s after the start
        await vm.refreshPrice()
        #expect(fake.updates.isEmpty)

        clock.now += 1     // 5 s: due
        await vm.refreshPrice()
        clock.now += 1     // inside the next window
        await vm.refreshPrice()
        #expect(fake.updates.count == 1)

        clock.now += 4     // 5 s after the last update
        await vm.refreshPrice()
        #expect(fake.updates.count == 2)
    }

    @Test("nothing is sent while the switch is off")
    func noUpdatesWhenOff() async throws {
        let vm = try await makeViewModel()
        clock.now += 60
        await vm.refreshPrice()

        #expect(fake.started.isEmpty)
        #expect(fake.updates.isEmpty)
    }

    @Test("a fresh account with no BTC shows a zero position, even before a price arrives")
    func zeroPositionWithoutPrice() async throws {
        let vm = try await makeViewModel(btc: 0, price: nil)

        vm.isLiveActivityOn = true
        await waitUntil { fake.started.count == 1 }

        #expect(fake.started.first?.positionValue == 0)
        #expect(fake.started.first?.totalValue == 10_000)
        #expect(fake.started.first?.profitLoss == 0)
    }

    @Test("BTC held but no price yet starts with an unknown value instead of a wrong one")
    func unknownValueWithoutPrice() async throws {
        let vm = try await makeViewModel(price: nil)

        vm.isLiveActivityOn = true
        await waitUntil { fake.started.count == 1 }

        #expect(fake.started.first?.price == nil)
        #expect(fake.started.first?.positionValue == nil)
        #expect(fake.started.first?.profitLoss == nil)
    }

    @Test("a failed start turns the switch back off and keeps the error")
    func startFailure() async throws {
        let vm = try await makeViewModel()
        fake.startError = StartFailed()

        vm.isLiveActivityOn = true
        await waitUntil { vm.error(for: .startLiveActivity) != nil }

        #expect(!vm.isLiveActivityOn)
        #expect(fake.endCount == 0)   // nothing was started, so nothing to end
    }

    @Test("an activity left from a previous launch shows the switch on without starting another")
    func resumesAfterRelaunch() async throws {
        fake.isActive = true
        let market = MarketStore()
        await market.apply(.price(PriceTick(price: 60_000, tradeTime: Self.tickTime, receivedAt: Self.tickTime)))
        let vm = PortfolioViewModel(actions: DefaultPortfolioActions(wallet: try PersistenceActor.make(inMemory: true),
                                                                     market: market, liveActivity: fake,
                                                                     preferences: preferences),
                                    now: { [clock] in clock.now },
                                    ticks: { AsyncStream { _ in } })
        #expect(!vm.isLiveActivityOn)   // building the model alone does nothing
        await vm.start()

        #expect(vm.isLiveActivityOn)
        #expect(fake.started.isEmpty)

        clock.now += 1
        await vm.refreshPrice()   // first refresh after relaunch pushes the current values
        #expect(fake.updates.count == 1)
    }

    @Test("an account reset reaches the Lock Screen on the next refresh, not after the throttle window")
    func resetUpdatesAtOnce() async throws {
        let vm = try await makeViewModel()
        vm.isLiveActivityOn = true
        await waitUntil { fake.isActive && !vm.isLoading(for: .startLiveActivity) }

        vm.reset()
        await waitUntil { vm.wallet == .initial }
        clock.now += 1
        await vm.refreshPrice()

        #expect(fake.updates.count == 1)
        #expect(fake.updates.first?.btc == 0)
        #expect(fake.updates.first?.totalValue == 10_000)
    }

    private func waitUntil(_ condition: @MainActor () -> Bool) async {
        for _ in 0..<200 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        Issue.record("timed out waiting for condition")
    }
}
