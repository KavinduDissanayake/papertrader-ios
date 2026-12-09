//
//  BinancePriceStreamTests.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
@testable import Data
import Domain

@Suite("BinancePriceStream")
struct BinancePriceStreamTests {

    static let trade = #"{"stream":"btcusdt@trade","data":{"e":"trade","p":"97412.50","T":1733650000000}}"#
    // swiftlint:disable:next line_length
    static let kline = #"{"stream":"btcusdt@kline_1m","data":{"e":"kline","k":{"t":1733650000000,"T":1733650059999,"o":"97000","h":"97500","l":"96900","c":"97412.5","v":"12.3","x":false}}}"#

    @Test("parses a trade into a price tick")
    func parsesTrade() {
        let now = Date(timeIntervalSince1970: 1)
        guard case .price(let tick) = StreamEventDTO.event(from: Self.trade, receivedAt: now) else {
            Issue.record("expected price"); return
        }
        #expect(tick.price == Decimal(string: "97412.50"))
        #expect(tick.tradeTime == Date(timeIntervalSince1970: 1_733_650_000))
        #expect(tick.receivedAt == now)
    }

    @Test("parses a forming kline into an open candle")
    func parsesKline() {
        guard case .candle(let candle) = StreamEventDTO.event(from: Self.kline, receivedAt: .now) else {
            Issue.record("expected candle"); return
        }
        #expect(candle.close == Decimal(string: "97412.5"))
        #expect(candle.isClosed == false)
    }

    @Test("drops malformed and unknown messages", arguments: [
        "not json",
        #"{"data":{"e":"trade","p":"abc","T":1}}"#,
        #"{"data":{"e":"trade","p":"-1","T":1}}"#,
        #"{"data":{"e":"kline","k":{"t":1,"T":2,"o":"1","h":"1","l":"5","c":"1","v":"1","x":true}}}"#,
        #"{"data":{"e":"depthUpdate"}}"#,
    ])
    func dropsBadMessages(text: String) {
        #expect(StreamEventDTO.event(from: text, receivedAt: .now) == nil)
    }

    @Test("emits connection states and reconnects after a drop")
    func reconnects() async {
        let connector = MockWebSocketConnector([[Self.trade], [Self.kline]])
        let stream = BinancePriceStream(connector: connector, backoff: { _ in .zero }, now: { .now },
                                        reachability: MockReachability(online: true))

        var states: [ConnectionState] = []
        var dataEvents = 0
        for await event in stream.events(interval: .oneMinute) {
            if case .connection(let state) = event { states.append(state) } else { dataEvents += 1 }
            if dataEvents == 2 { break }
        }

        #expect(states == [.connecting, .connected, .reconnecting(attempt: 1), .connected])
        #expect(connector.connectedURLs.first?.absoluteString
                == "wss://stream.binance.com:9443/stream?streams=btcusdt@trade/btcusdt@kline_1m")
    }

    // Why: where the main stream host is blocked, the app must still get live prices from the mirror.
    @Test("switches to the mirror host when the main one never answers, and stays there")
    func fallsBackToMirrorHost() async {
        let connector = MockWebSocketConnector([[], [Self.trade], [Self.trade]])
        let stream = BinancePriceStream(connector: connector, backoff: { _ in .zero }, now: { .now },
                                        reachability: MockReachability(online: true))

        var prices = 0
        for await event in stream.events(interval: .oneMinute) {
            if case .price = event { prices += 1 }
            if prices == 2 { break }
        }

        let mirror = "data-stream.binance.vision"
        #expect(connector.connectedURLs.map(\.host) == ["stream.binance.com", mirror, mirror])
    }

    @Test("reconnects at once when the server announces a shutdown")
    func serverShutdown() async {
        let shutdown = #"{"e":"serverShutdown","E":1733650000000}"#
        let stream = BinancePriceStream(connector: MockWebSocketConnector([[Self.trade, shutdown], [Self.kline]]),
                                        backoff: { _ in .seconds(3600) }, now: { .now },
                                        reachability: MockReachability(online: true))

        var states: [ConnectionState] = []
        var dataEvents = 0
        for await event in stream.events(interval: .oneMinute) {
            if case .connection(let state) = event { states.append(state) } else { dataEvents += 1 }
            if dataEvents == 2 { break }
        }

        #expect(states == [.connecting, .connected, .connecting, .connected])
    }

    @Test("reports offline and connects as soon as the network returns")
    func offlineThenOnline() async {
        let reachability = MockReachability(online: false)
        let stream = BinancePriceStream(connector: MockWebSocketConnector([[Self.trade]]),
                                        backoff: { _ in .seconds(3600) }, now: { .now },
                                        reachability: reachability)

        var states: [ConnectionState] = []
        for await event in stream.events(interval: .oneMinute) {
            guard case .connection(let state) = event else { break }
            states.append(state)
            if state == .offline { reachability.goOnline() }
        }

        #expect(states == [.offline, .connecting, .connected])
    }
}
