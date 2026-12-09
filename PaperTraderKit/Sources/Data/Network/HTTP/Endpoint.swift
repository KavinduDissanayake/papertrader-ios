//
//  Endpoint.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Builds URLRequests for the Binance public REST API. Hosts are injectable
//  so the repository can fall back to the market-data mirror
//  (data-api.binance.vision) when the main host is geo-blocked (HTTP 451).
//

import Foundation
import Domain

/// Known Binance REST hosts. The URLs live in `BinanceConfig`.
public enum BinanceHost: Sendable, CaseIterable {
    case primary
    /// Market-data-only mirror; works in regions where the main API is blocked.
    case mirror

    public var url: URL {
        switch self {
        case .primary: BinanceConfig.Host.primary
        case .mirror:  BinanceConfig.Host.mirror
        }
    }
}

/// One REST call, independent of host.
public struct Endpoint: Sendable, Equatable {
    public let path: String
    public let query: [URLQueryItem]

    public init(path: String, query: [URLQueryItem] = []) {
        self.path = path
        self.query = query
    }

    /// Resolves the endpoint against a host.
    public func request(host: BinanceHost) -> URLRequest {
        var components = URLComponents(url: host.url.appending(path: path), resolvingAgainstBaseURL: false)!
        components.queryItems = query.isEmpty ? nil : query
        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }
}

public extension Endpoint {

    /// `GET /api/v3/klines` — historical candles, oldest first.
    /// - Parameters:
    ///   - symbol: e.g. "BTCUSDT" (the UI still displays USD).
    ///   - startTime: optional lower bound (ms) used for backfill after reconnect.
    static func klines(symbol: String = BinanceConfig.symbol,
                       interval: CandleInterval,
                       limit: Int,
                       startTime: Date? = nil) -> Endpoint {
        var items = [
            URLQueryItem(name: "symbol", value: symbol),
            URLQueryItem(name: "interval", value: interval.rawValue),
            URLQueryItem(name: "limit", value: String(min(max(limit, 1), BinanceConfig.maxKlineLimit))),
        ]
        if let startTime {
            items.append(URLQueryItem(name: "startTime", value: String(Int(startTime.timeIntervalSince1970 * 1000))))
        }
        return Endpoint(path: BinanceConfig.Path.klines, query: items)
    }

    /// `GET /api/v3/ticker/price` — latest price of one symbol.
    static func tickerPrice(symbol: String = BinanceConfig.symbol) -> Endpoint {
        Endpoint(path: BinanceConfig.Path.tickerPrice, query: [URLQueryItem(name: "symbol", value: symbol)])
    }
}
