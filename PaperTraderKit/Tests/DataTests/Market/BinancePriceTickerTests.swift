//
//  BinancePriceTickerTests.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
@testable import Data

@Suite("BinancePriceTicker")
struct BinancePriceTickerTests {

    @Test("reads the price, falling back to the mirror host when the primary fails")
    func fallsBackToMirror() async {
        let client = MockHTTPClient([
            .failure(.status(451, retryAfter: nil)),
            .success(Data(#"{"symbol":"BTCUSDT","price":"97412.50000000"}"#.utf8)),
        ])

        let price = await BinancePriceTicker(client: client).latestPrice()

        #expect(price == Decimal(string: "97412.5"))
        #expect(client.requestedURLs.map(\.host) == ["api.binance.com", "data-api.binance.vision"])
        #expect(client.requestedURLs[0].query == "symbol=BTCUSDT")
    }

    @Test("gives no price when every host fails or the payload is unusable")
    func noPrice() async {
        let client = MockHTTPClient([.failure(.offline), .success(Data(#"{"price":"abc"}"#.utf8))])

        #expect(await BinancePriceTicker(client: client).latestPrice() == nil)
    }
}
