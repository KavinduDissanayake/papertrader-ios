//
//  LiveActivityPushSyncTests.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  When the push relay hears about the Live Activity, against a fake relay.
//

import Foundation
import Testing
import Domain
@testable import PaperTrader

@MainActor
@Suite("Live Activity push sync")
struct LiveActivityPushSyncTests {

    @MainActor
    private final class FakeRelay: LiveActivityRelaying {
        var registered: [LiveActivityRegistration] = []
        var ended: [String] = []
        var fails = false

        func register(_ registration: LiveActivityRegistration) async throws {
            if fails { throw URLError(.notConnectedToInternet) }
            registered.append(registration)
        }

        func end(installID: String) async throws {
            ended.append(installID)
        }
    }

    private let relay = FakeRelay()
    private var sync: LiveActivityPushSync { LiveActivityPushSync(relay: relay, installID: "install-1", environment: "sandbox") }
    private static let token = Data([0x0a, 0xff])

    private static func snapshot(usd: Decimal = 5_000, btc: Decimal = 0.1, price: Decimal? = 60_000) -> PortfolioSnapshot {
        PortfolioSnapshot(wallet: Wallet(usd: usd, btc: btc), price: price)
    }

    @Test("registers once both the token and the wallet are known, with the token as hex")
    func registersWithHexToken() async {
        let sync = sync
        await sync.snapshotChanged(Self.snapshot())
        #expect(relay.registered.isEmpty)   // no token yet

        await sync.tokenChanged(Self.token)
        let expected = LiveActivityRegistration(installID: "install-1", pushToken: "0aff",
                                                usd: 5_000, btc: 0.1, environment: "sandbox")
        #expect(relay.registered == [expected])
    }

    @Test("price ticks send nothing; a trade sends the new wallet")
    func onlyWalletChangesResend() async {
        let sync = sync
        await sync.tokenChanged(Self.token)
        await sync.snapshotChanged(Self.snapshot())
        await sync.snapshotChanged(Self.snapshot(price: 61_000))
        #expect(relay.registered.count == 1)

        await sync.snapshotChanged(Self.snapshot(usd: 0, btc: 0.2))
        #expect(relay.registered.count == 2)
        #expect(relay.registered.last?.btc == 0.2)
    }

    @Test("a failed register is retried on the next change")
    func retriesAfterFailure() async {
        let sync = sync
        relay.fails = true
        await sync.tokenChanged(Self.token)
        await sync.snapshotChanged(Self.snapshot())
        relay.fails = false
        await sync.snapshotChanged(Self.snapshot(price: 61_000))
        #expect(relay.registered.count == 1)
    }

    @Test("ending tells the relay once, and only if it was registered")
    func endsOnce() async {
        let sync = sync
        await sync.ended()
        #expect(relay.ended.isEmpty)

        await sync.tokenChanged(Self.token)
        await sync.snapshotChanged(Self.snapshot())
        await sync.ended()
        await sync.ended()
        #expect(relay.ended == ["install-1"])
    }

    @Test("no relay URL means no push sync")
    func unconfigured() {
        #expect(LiveActivityPushSync.configured(bundle: Bundle(for: BundleToken.self)) == nil)
    }
}

private final class BundleToken {}
