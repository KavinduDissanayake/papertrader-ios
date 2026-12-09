//
//  BinanceCandleRepository.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Implements `CandleProviding` against the Binance klines endpoint.
//
//  Resilience:
//  - Tries the primary host; on 451 (geo-block) or a transport error it
//    retries once on the market-data mirror.
//  - Maps every HTTPError to a Domain `MarketError` so callers never see
//    transport types.
//  - Drops malformed rows instead of failing the whole response.
//

import Foundation
import Domain

public struct BinanceCandleRepository: CandleProviding {

    private let client: any HTTPClient
    private let hosts: [BinanceHost]
    private let symbol: String
    private let decoder = JSONDecoder()
    private let sleep: @Sendable (Duration) async -> Void
    /// Longest `Retry-After` worth waiting for; a longer one is a ban, so the error goes to the user instead.
    static let maxRetryWait: TimeInterval = 10

    public init(client: any HTTPClient,
                hosts: [BinanceHost] = [.primary, .mirror],
                symbol: String = BinanceConfig.symbol) {
        self.init(client: client, hosts: hosts, symbol: symbol, sleep: { try? await Task.sleep(for: $0) })
    }

    init(client: any HTTPClient, hosts: [BinanceHost], symbol: String, sleep: @escaping @Sendable (Duration) async -> Void) {
        self.sleep = sleep
        self.client = client
        self.hosts = hosts
        self.symbol = symbol
    }

    public func candles(interval: CandleInterval, limit: Int) async throws(MarketError) -> [Candle] {
        try await candles(interval: interval, limit: limit, since: nil)
    }

    /// Backfill variant: candles from `since` onward (used after a reconnect).
    /// When rate-limited with a short `Retry-After`, waits that long and tries once more.
    public func candles(interval: CandleInterval, limit: Int, since: Date?) async throws(MarketError) -> [Candle] {
        do {
            return try await fetch(interval: interval, limit: limit, since: since)
        } catch .rateLimited(let wait?) where wait <= Self.maxRetryWait {
            await sleep(.seconds(wait))
            return try await fetch(interval: interval, limit: limit, since: since)
        }
    }

    private func fetch(interval: CandleInterval, limit: Int, since: Date?) async throws(MarketError) -> [Candle] {
        let endpoint = Endpoint.klines(symbol: symbol, interval: interval, limit: limit, startTime: since)
        var lastError: MarketError = .unknown("No hosts configured")

        for host in hosts {
            do {
                let (data, _) = try await client.data(for: endpoint.request(host: host))
                return try decode(data)
            } catch let error as MarketError {
                lastError = error
                guard shouldTryNextHost(error) else { throw error }
            } catch let error as HTTPError {
                lastError = Self.map(error)
                guard shouldTryNextHost(lastError) else { throw lastError }
            } catch {
                lastError = .unknown(error.localizedDescription)
            }
        }
        throw lastError
    }

    // MARK: - Private

    private func decode(_ data: Data) throws(MarketError) -> [Candle] {
        do {
            let rows = try decoder.decode([KlineDTO].self, from: data)
            let candles = rows.compactMap { $0.toDomain() }
            guard !rows.isEmpty, !candles.isEmpty else { throw MarketError.decodingFailed }
            return candles.sorted { $0.openTime < $1.openTime }
        } catch let error as MarketError {
            throw error
        } catch {
            throw .decodingFailed
        }
    }

    /// Only fall back for problems the mirror could fix (blocked region, dead host).
    private func shouldTryNextHost(_ error: MarketError) -> Bool {
        switch error {
        case .serverError(let code): return code == 451 || code >= 500
        case .connectionLost, .unknown: return true
        case .offline, .rateLimited, .decodingFailed: return false
        }
    }

    static func map(_ error: HTTPError) -> MarketError {
        switch error {
        case .offline:                      return .offline
        case .timedOut, .cancelled:         return .connectionLost
        case .invalidResponse:              return .decodingFailed
        case .status(let code, let retry):
            return (code == 429 || code == 418) ? .rateLimited(retryAfter: retry) : .serverError(statusCode: code)
        case .transport(let message):       return .unknown(message)
        }
    }
}
