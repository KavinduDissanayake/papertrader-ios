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

    @Test("maps 429 to rateLimited with Retry-After")
    func rateLimited() async throws {
        let client = MockHTTPClient([.failure(.status(429, retryAfter: 7))])
        let repo = BinanceCandleRepository(client: client)

        await #expect(throws: MarketError.rateLimited(retryAfter: 7)) {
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
