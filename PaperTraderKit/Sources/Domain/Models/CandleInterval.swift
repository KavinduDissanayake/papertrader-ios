//
//  CandleInterval.swift
//  Domain
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Supported K-line (candlestick) intervals.
//  The raw value matches the Binance `interval` query parameter exactly,
//  so the Data layer can pass it straight through without a mapping table.
//

import Foundation

/// Time span covered by one candle.
public enum CandleInterval: String, Codable, Sendable, CaseIterable, Identifiable {
    case oneMinute     = "1m"
    case fiveMinutes   = "5m"
    case fifteenMinutes = "15m"
    case oneHour       = "1h"
    case fourHours     = "4h"
    case oneDay        = "1d"

    public var id: String { rawValue }

    /// Human readable label for pickers (e.g. "1m", "1h").
    public var displayName: String { rawValue }

    /// Duration of one candle in seconds. Used to detect gaps after a reconnect.
    public var seconds: TimeInterval {
        switch self {
        case .oneMinute:      return 60
        case .fiveMinutes:    return 5 * 60
        case .fifteenMinutes: return 15 * 60
        case .oneHour:        return 60 * 60
        case .fourHours:      return 4 * 60 * 60
        case .oneDay:         return 24 * 60 * 60
        }
    }
}
