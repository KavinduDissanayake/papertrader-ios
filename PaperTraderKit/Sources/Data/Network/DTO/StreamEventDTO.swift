//
//  StreamEventDTO.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One message from Binance's combined stream:
//  { "stream": "btcusdt@trade", "data": { "e": "trade", "p": "97412.50", "T": 1733... } }
//  { "stream": "btcusdt@kline_1m", "data": { "e": "kline", "k": { "t", "T", "o", "h", "l", "c", "v", "x" } } }
//  Same rule as KlineDTO: every field is optional and `toDomain` drops anything malformed.
//

import Foundation
import Domain

struct StreamEventDTO: Decodable {
    let data: Payload?

    struct Payload: Decodable {
        let e: String?
        let p: String?
        let T: Int64?
        let k: Kline?
    }

    struct Kline: Decodable {
        let t: Int64?
        let T: Int64?
        let o, h, l, c, v: String?
        let x: Bool?
    }

    /// Decodes a raw stream message, or `nil` when it is not a usable trade or kline.
    static func event(from text: String, receivedAt: Date) -> MarketEvent? {
        guard let dto = try? JSONDecoder().decode(StreamEventDTO.self, from: Data(text.utf8)) else { return nil }
        return dto.toDomain(receivedAt: receivedAt)
    }

    func toDomain(receivedAt: Date) -> MarketEvent? {
        switch data?.e {
        case "trade":
            guard let price = data?.p.flatMap(Decimal.init(binance:)), price > 0,
                  let tradeTime = data?.T else { return nil }
            return .price(PriceTick(price: price,
                                    tradeTime: Date(millisecondsSince1970: tradeTime),
                                    receivedAt: receivedAt))
        case "kline":
            guard let k = data?.k, let t = k.t, let closeTime = k.T, let isClosed = k.x,
                  let o = k.o.flatMap(Decimal.init(binance:)),
                  let h = k.h.flatMap(Decimal.init(binance:)),
                  let l = k.l.flatMap(Decimal.init(binance:)),
                  let c = k.c.flatMap(Decimal.init(binance:)),
                  let v = k.v.flatMap(Decimal.init(binance:)),
                  h >= l else { return nil }
            return .candle(Candle(openTime: Date(millisecondsSince1970: t),
                                  closeTime: Date(millisecondsSince1970: closeTime),
                                  open: o, high: h, low: l, close: c, volume: v,
                                  isClosed: isClosed))
        default:
            return nil
        }
    }
}
