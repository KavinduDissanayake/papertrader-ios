//
//  CandleCache.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Last candles per interval as JSON in Caches, so the chart shows
//  immediately (and offline) on the next launch. The OS may purge it; that
//  only costs a REST reload.
//

import Foundation
import Domain

nonisolated struct CandleCache: Sendable {

    var directory: URL = .cachesDirectory

    func load(_ interval: CandleInterval) -> [Candle] {
        guard let data = try? Data(contentsOf: url(interval)) else { return [] }
        return (try? JSONDecoder().decode([Candle].self, from: data)) ?? []
    }

    func save(_ candles: [Candle], for interval: CandleInterval) {
        guard !candles.isEmpty, let data = try? JSONEncoder().encode(candles) else { return }
        try? data.write(to: url(interval), options: .atomic)   // best effort: a lost cache is refetched
    }

    private func url(_ interval: CandleInterval) -> URL {
        directory.appending(path: "candles-\(interval.rawValue).json")
    }
}
