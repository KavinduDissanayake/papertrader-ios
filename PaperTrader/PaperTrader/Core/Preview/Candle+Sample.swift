//
//  Candle+Sample.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Preview-only sample data.
//

#if DEBUG
import Foundation
import Domain

extension Candle {
    static func sample(minute: Int = 0, close: Decimal) -> Candle {
        let open = Date(timeIntervalSince1970: 1_733_650_000 + Double(minute * 60))
        return Candle(openTime: open, closeTime: open.addingTimeInterval(59),
                      open: close - 40, high: close + 60, low: close - 80, close: close,
                      volume: 12, isClosed: true)
    }
}
#endif
