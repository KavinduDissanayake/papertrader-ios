//
//  BinancePriceTicker.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One-shot REST price for places that cannot hold a WebSocket open
//  (the widget timeline).
//

import Foundation

public struct BinancePriceTicker: Sendable {

    private let client: any HTTPClient

    public init(client: any HTTPClient) {
        self.client = client
    }

    /// Latest BTC price, or `nil` when no host gives a usable answer.
    public func latestPrice() async -> Decimal? {
        for host in BinanceHost.allCases {
            if let (data, _) = try? await client.data(for: Endpoint.tickerPrice().request(host: host)),
               let ticker = try? JSONDecoder().decode(TickerPriceDTO.self, from: data),
               let price = Decimal(binance: ticker.price) {
                return price
            }
        }
        return nil
    }
}

/// `{"symbol":"BTCUSDT","price":"97412.50000000"}`
private struct TickerPriceDTO: Decodable {
    let price: String
}
