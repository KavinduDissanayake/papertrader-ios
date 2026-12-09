//
//  MarketError.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Failures when loading or streaming market data. Kept free of URLError /
//  HTTP details so Domain never depends on networking types; the Data layer
//  maps transport errors into these cases.
//

import Foundation

/// Errors surfaced by candle loading and the live price stream.
public enum MarketError: Error, Equatable, Sendable {

    /// Device has no network path.
    case offline

    /// Request timed out or the connection dropped.
    case connectionLost

    /// Server answered with an unexpected status (e.g. 429, 451, 5xx).
    case serverError(statusCode: Int)

    /// Exchange asked us to slow down. `retryAfter` is in seconds when provided.
    case rateLimited(retryAfter: TimeInterval?)

    /// Payload could not be decoded into domain models.
    case decodingFailed

    /// Anything else, with a short description for logging.
    case unknown(String)
}

extension MarketError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .offline:           return String(localized: "error_offline", bundle: .module)
        case .connectionLost:    return String(localized: "error_connection_lost", bundle: .module)
        case .serverError(let c): return String(localized: "error_server \(c)", bundle: .module)
        case .rateLimited:       return String(localized: "error_rate_limited", bundle: .module)
        case .decodingFailed:    return String(localized: "error_decoding_failed", bundle: .module)
        case .unknown(let m):    return m
        }
    }
}
