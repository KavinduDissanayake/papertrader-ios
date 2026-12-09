//
//  BinanceCandleRepositoryTests.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
@testable import Data
import Domain

@Suite("BinanceCandleRepository")
struct BinanceCandleRepositoryTests {

    @Test("returns candles sorted oldest first")
    func happyPath() async throws {
        let client = MockHTTPClient([.success(try Fixture.data("klines"))])
        let repo = BinanceCandleRepository(client: client)

        let candles = try await repo.candles(interval: .oneMinute, limit: 3)

        #expect(candles.count == 3)
        #expect(candles.map(\.openTime) == candles.map(\.openTime).sorted())
        #expect(client.requestedURLs.count == 1)
        #expect(client.requestedURLs[0].host == "api.binance.com")
    }

    @Test("falls back to mirror host on HTTP 451")
    func geoBlockFallback() async throws {
        let client = MockHTTPClient([
            .failure(.status(451, retryAfter: nil)),
            .success(try Fixture.data("klines")),
        ])
        let repo = BinanceCandleRepository(client: client)

        let candles = try await repo.candles(interval: .oneMinute, limit: 3)

        #expect(candles.count == 3)
        #expect(client.requestedURLs.map(\.host) == ["api.binance.com", "data-api.binance.vision"])
    }

    @Test("does NOT fall back when offline — surfaces .offline immediately")
    func offlineNoFallback() async throws {
        let client = MockHTTPClient([.failure(.offline)])
        let repo = BinanceCandleRepository(client: client)

        await #expect(throws: MarketError.offline) {
            try await repo.candles(interval: .oneMinute, limit: 3)
        }
        #expect(client.requestedURLs.count == 1)
    }

    // Why: a short rate limit should heal itself, so the chart loads without the user tapping Retry.
    @Test("waits for a short Retry-After, then succeeds on the second try")
    func waitsForRetryAfter() async throws {
        let client = MockHTTPClient([.failure(.status(429, retryAfter: 2)), .success(try Fixture.data("klines"))])
        let waited = Waits()
        let repo = BinanceCandleRepository(client: client, hosts: [.primary], symbol: BinanceConfig.symbol,
                                           sleep: { await waited.add($0) })

        let candles = try await repo.candles(interval: .oneMinute, limit: 3)

        #expect(!candles.isEmpty)
        #expect(await waited.all == [.seconds(2)])
        #expect(client.requestedURLs.count == 2)
    }

    // Why: a long Retry-After is a ban; the user must see the error instead of a frozen screen.
    @Test("does not wait for a long Retry-After")
    func longRetryAfterIsSurfaced() async throws {
        let client = MockHTTPClient([.failure(.status(418, retryAfter: 120))])
        let waited = Waits()
        let repo = BinanceCandleRepository(client: client, hosts: [.primary], symbol: BinanceConfig.symbol,
                                           sleep: { await waited.add($0) })

        await #expect(throws: MarketError.rateLimited(retryAfter: 120)) {
            try await repo.candles(interval: .oneMinute, limit: 3)
        }
        #expect(await waited.all.isEmpty)
    }

    @Test("maps 429 to rateLimited with Retry-After")
    func rateLimited() async throws {
        let client = MockHTTPClient([.failure(.status(429, retryAfter: 70))])
        let repo = BinanceCandleRepository(client: client)

        await #expect(throws: MarketError.rateLimited(retryAfter: 70)) {
            try await repo.candles(interval: .oneMinute, limit: 3)
        }
    }

    @Test("invalid JSON maps to decodingFailed")
    func decodingFailed() async throws {
        let client = MockHTTPClient([.success(Data("{\"oops\":true}".utf8))])
        let repo = BinanceCandleRepository(client: client)

        await #expect(throws: MarketError.decodingFailed) {
            try await repo.candles(interval: .oneMinute, limit: 3)
        }
    }

    @Test("malformed rows are dropped, valid ones kept")
    func partialDecode() async throws {
        let client = MockHTTPClient([.success(try Fixture.data("klines_malformed"))])
        let repo = BinanceCandleRepository(client: client)

        let candles = try await repo.candles(interval: .oneMinute, limit: 2)
        #expect(candles.count == 1)
    }

    @Test("5xx on both hosts surfaces serverError after trying each once")
    func bothHostsDown() async throws {
        let client = MockHTTPClient([
            .failure(.status(503, retryAfter: nil)),
            .failure(.status(503, retryAfter: nil)),
        ])
        let repo = BinanceCandleRepository(client: client)

        await #expect(throws: MarketError.serverError(statusCode: 503)) {
            try await repo.candles(interval: .oneMinute, limit: 3)
        }
        #expect(client.requestedURLs.count == 2)
    }

    @Test("empty array is treated as decodingFailed, not an empty chart")
    func emptyResponse() async throws {
        let client = MockHTTPClient([.success(Data("[]".utf8))])
        let repo = BinanceCandleRepository(client: client)

        await #expect(throws: MarketError.decodingFailed) {
            try await repo.candles(interval: .oneMinute, limit: 3)
        }
    }
}

/// Records the waits the repository asked for, so tests never really sleep.
private actor Waits {
    private(set) var all: [Duration] = []
    func add(_ duration: Duration) { all.append(duration) }
}
