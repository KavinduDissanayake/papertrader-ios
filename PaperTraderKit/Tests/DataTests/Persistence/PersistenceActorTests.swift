//
//  PersistenceActorTests.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
@testable import Data
import Domain

@Suite("PersistenceActor")
struct PersistenceActorTests {

    private func trade(_ side: OrderSide, at seconds: TimeInterval, wallet: Wallet) -> Trade {
        Trade(side: side, price: Decimal(string: "97412.55")!, btcAmount: Decimal(string: "0.01026562")!,
              usdAmount: 1000, executedAt: Date(timeIntervalSince1970: seconds), walletAfter: wallet)
    }

    @Test("starts with the initial wallet and no trades")
    func empty() async throws {
        let store = try PersistenceActor.make(inMemory: true)
        #expect(try await store.wallet() == .initial)
        #expect(try await store.trades().isEmpty)
    }

    @Test("wallet follows the newest trade and decimals round-trip exactly")
    func recordsTrades() async throws {
        let store = try PersistenceActor.make(inMemory: true)
        let first = trade(.buy, at: 1, wallet: Wallet(usd: 9000, btc: Decimal(string: "0.01026562")!))
        let second = trade(.sell, at: 2, wallet: Wallet(usd: Decimal(string: "9999.99")!, btc: 0))

        try await store.record(first)
        try await store.record(second)

        #expect(try await store.trades() == [second, first])
        #expect(try await store.wallet() == second.walletAfter)
    }

    @Test("trades and wallet survive an app restart")
    func survivesRestart() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appending(path: "store.sqlite")
        let saved = trade(.buy, at: 1, wallet: Wallet(usd: 9000, btc: Decimal(string: "0.01026562")!))

        try await PersistenceActor.make(storeURL: url).record(saved)
        let reopened = try PersistenceActor.make(storeURL: url)

        #expect(try await reopened.trades() == [saved])
        #expect(try await reopened.wallet() == saved.walletAfter)
    }

    @Test("resetting an in-memory store never touches an open on-disk store")
    func inMemoryIsIsolated() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let onDisk = try PersistenceActor.make(storeURL: dir.appending(path: "store.sqlite"))
        let saved = trade(.buy, at: 1, wallet: Wallet(usd: 9000, btc: Decimal(string: "0.01026562")!))
        try await onDisk.record(saved)

        let scratch = try PersistenceActor.make(inMemory: true)
        try await scratch.record(trade(.sell, at: 2, wallet: .initial))
        try await scratch.reset()

        #expect(try await onDisk.trades() == [saved])
    }

    @Test("reset clears trades and restores the initial wallet")
    func reset() async throws {
        let store = try PersistenceActor.make(inMemory: true)
        try await store.record(trade(.buy, at: 1, wallet: Wallet(usd: 9000, btc: 1)))

        try await store.reset()

        #expect(try await store.trades().isEmpty)
        #expect(try await store.wallet() == .initial)
    }
}
