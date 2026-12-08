//
//  BinanceConfig.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Single place for every Binance constant (hosts, paths, symbol, limits).
//  Nothing else in the code base hard-codes a URL or a magic string.
//
//  Why no per-environment .xcconfig (Debug / Staging / Release)?
//  - Binance market data is public: no API keys or secrets to keep apart.
//  - There is no real staging server; the testnet has unrealistic prices,
//    so every build would point at the same hosts anyway.
//  - A Swift package cannot read .xcconfig directly; values would have to
//    be routed through the app's Info.plist for no behavioural difference.
//  If a private backend or API keys are added later, the URLs below move to
//  per-configuration .xcconfig files and are injected into this module.
//

import Foundation

public enum BinanceConfig {

    public enum Host {
        /// Main REST API.
        public static let primary = URL(string: "https://api.binance.com")!
        /// Market-data-only mirror; works in regions where the main API is blocked (HTTP 451).
        public static let mirror = URL(string: "https://data-api.binance.vision")!
    }

    public enum Path {
        public static let klines = "/api/v3/klines"
    }

    /// Brief: BTC/USD. Binance quotes the pair as USDT; the UI always shows USD.
    public static let symbol = "BTCUSDT"

    /// Binance rejects `limit` above this for klines.
    public static let maxKlineLimit = 1000
}
