//
//  KlineDTOTests.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
@testable import Data
import Domain

@Suite("KlineDTO decoding")
struct KlineDTOTests {

    @Test("decodes positional arrays into candles with Decimal precision")
    func decodesFixture() throws {
        let rows = try JSONDecoder().decode([KlineDTO].self, from: Fixture.data("klines"))
        #expect(rows.count == 3)

        let first = try #require(rows[0].toDomain())
        #expect(first.openTime == Date(timeIntervalSince1970: 1_700_000_000))
        #expect(first.open == Decimal(string: "97000"))
        #expect(first.high == Decimal(string: "97250.5"))
        #expect(first.low == Decimal(string: "96900"))
        #expect(first.close == Decimal(string: "97100.25"))
        #expect(first.volume == Decimal(string: "12.345"))
        #expect(first.isBullish == true)
    }

    @Test("malformed numeric string yields nil instead of crashing")
    func malformedRowDropped() throws {
        let rows = try JSONDecoder().decode([KlineDTO].self, from: Fixture.data("klines_malformed"))
        #expect(rows[0].toDomain() != nil)
        #expect(rows[1].toDomain() == nil)
    }

    @Test("null, wrong-type or missing fields never throw; the row is just dropped")
    func optionalFieldsDropRow() throws {
        let json = Data("""
        [
          [1700000000000,"97000","97100","96900","97050","1.5",1700000059999],
          [null,"97000","97100","96900","97050","1.5",1700000059999],
          [1700000000000,97000,"97100","96900","97050","1.5",1700000059999],
          [1700000000000,"97000"]
        ]
        """.utf8)
        let rows = try JSONDecoder().decode([KlineDTO].self, from: json)
        #expect(rows.count == 4)
        #expect(rows[0].toDomain() != nil)
        #expect(rows[1].toDomain() == nil)
        #expect(rows[2].toDomain() == nil)
        #expect(rows[2].close == "97050")   // later fields stay aligned after a bad one
        #expect(rows[3].toDomain() == nil)
    }

    @Test("Decimal(binance:) is locale independent")
    func decimalParsing() {
        #expect(Decimal(binance: "97412.50000000") == Decimal(string: "97412.5"))
        #expect(Decimal(binance: "abc") == nil)
        #expect(Decimal(binance: "") == nil)
    }

    @Test("klines endpoint builds the expected URL")
    func endpointURL() {
        let request = Endpoint.klines(interval: .oneMinute, limit: 500).request(host: .primary)
        let url = request.url!.absoluteString
        #expect(url.hasPrefix("https://api.binance.com/api/v3/klines?"))
        #expect(url.contains("symbol=BTCUSDT"))
        #expect(url.contains("interval=1m"))
        #expect(url.contains("limit=500"))
    }

    @Test("klines endpoint clamps limit to Binance maximum")
    func endpointClampsLimit() {
        let url = Endpoint.klines(interval: .oneHour, limit: 5000).request(host: .mirror).url!.absoluteString
        #expect(url.contains("limit=1000"))
    }
}
