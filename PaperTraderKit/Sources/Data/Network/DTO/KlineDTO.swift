//
//  KlineDTO.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Binance returns each kline as a positional JSON array, not an object:
//  [ openTime, open, high, low, close, volume, closeTime, quoteVolume,
//    trades, takerBuyBase, takerBuyQuote, ignore ]
//  Numbers are strings to preserve precision — we decode them to Decimal.
//
//  Design note: all optional/defensive handling lives HERE. If a field is
//  missing or malformed, `toDomain()` returns nil and the row is dropped, so a bad element never
//  crashes the app and never produces an invalid Domain `Candle`.
//

import Foundation
import Domain

struct KlineDTO: Decodable, Equatable {
    // Every field is optional: the DTO mirrors the backend exactly and trusts
    // nothing. Validation happens once, in `toDomain()`.
    let openTime: Int64?
    let open: String?
    let high: String?
    let low: String?
    let close: String?
    let volume: String?
    let closeTime: Int64?

    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        openTime  = c.next(Int64.self)
        open      = c.next(String.self)
        high      = c.next(String.self)
        low       = c.next(String.self)
        close     = c.next(String.self)
        volume    = c.next(String.self)
        closeTime = c.next(Int64.self)
        // Remaining fields are not needed; leaving them undecoded is fine.
    }

    /// Converts to a Domain candle, or `nil` when any field is missing or malformed.
    func toDomain() -> Candle? {
        guard let openTime, let closeTime,
              let o = open.flatMap(Decimal.init(binance:)),
              let h = high.flatMap(Decimal.init(binance:)),
              let l = low.flatMap(Decimal.init(binance:)),
              let c = close.flatMap(Decimal.init(binance:)),
              let v = volume.flatMap(Decimal.init(binance:)),
              h >= l else { return nil }
        return Candle(
            openTime: Date(millisecondsSince1970: openTime),
            closeTime: Date(millisecondsSince1970: closeTime),
            open: o, high: h, low: l, close: c, volume: v,
            isClosed: true   // REST only returns completed candles except the last; stream marks it
        )
    }
}

// MARK: - Lenient positional decoding

private extension UnkeyedDecodingContainer {
    /// Decodes the next element as `T`, or returns `nil` (null, wrong type,
    /// or missing). Always moves past the element so later fields stay aligned.
    mutating func next<T: Decodable>(_ type: T.Type) -> T? {
        if isAtEnd { return nil }
        if let value = try? decode(T.self) { return value }
        _ = try? decode(SkipValue.self)
        return nil
    }
}

/// Consumes any single JSON value without reading it.
private struct SkipValue: Decodable {
    init(from decoder: Decoder) throws {}
}

// MARK: - Shared decoding helpers

extension Decimal {
    /// Locale-independent parse of Binance's decimal strings ("97412.50000000").
    init?(binance string: String) {
        guard let value = Decimal(string: string, locale: Locale(identifier: "en_US_POSIX")),
              value.isFinite else { return nil }
        self = value
    }
}

extension Date {
    init(millisecondsSince1970 ms: Int64) {
        self.init(timeIntervalSince1970: TimeInterval(ms) / 1000)
    }
}
