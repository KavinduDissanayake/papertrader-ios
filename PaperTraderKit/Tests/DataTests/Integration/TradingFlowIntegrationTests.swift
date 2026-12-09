//
//  TradingFlowIntegrationTests.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  The real pieces wired together: WebSocket messages -> price stream -> market store ->
//  order use case -> trading engine -> SwiftData ledger on disk. Only the socket is faked.
//

import Foundation
import Testing
@testable import Data
import Domain

@Suite("Trading flow (integration)")
struct TradingFlowIntegrationTests {

    private static let now = Date(timeIntervalSince1970: 1_733_650_001)

    private static func tradeMessage(price: String) -> String {
        #"{"stream":"btcusdt@trade","data":{"e":"trade","p":"\#(price)","T":1733650000000}}"#
    }

    /// A stream over scripted socket messages, with no reconnect delay and a fixed clock.
    private func makeStream(_ scripts: [[String]]) -> BinancePriceStream {
        BinancePriceStream(connector: MockWebSocketConnector(scripts), backoff: { _ in .zero },
                           now: { Self.now }, reachability: MockReachability(online: true))
    }

    /// Feeds the stream into the store, like the Market screen does, until the next price has arrived.
    private func pumpToNextPrice(_ events: inout AsyncStream<MarketEvent>.Iterator, into store: MarketStore) async {
        while let event = await events.next() {
            await store.apply(event)
            if case .price = event { return }
        }
    }

    /// A store that has received one price from a scripted socket.
    private func makeStore(price: String) async -> MarketStore {
        let store = MarketStore()
        var events = makeStream([[Self.tradeMessage(price: price)]]).events(interval: .oneMinute).makeAsyncIterator()
        await pumpToNextPrice(&events, into: store)
        return store
    }

    private func makeStoreURL() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appending(path: "store.sqlite")
    }

    // Why: the brief's core rule is "fill at the exact live WebSocket price, save it, survive a restart".
    // Unit tests prove each layer alone; this proves the price is not lost or rounded between them.
    @Test("a WebSocket price fills a market order, and the trade is on disk after a restart")
    func socketPriceFillsOrderAndPersists() async throws {
        let url = try makeStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let store = await makeStore(price: "97412.50")

        let ledger = try PersistenceActor.make(storeURL: url)
        let orders = PlaceOrderUseCase(ledger: ledger, market: store, now: { Self.now })
        let trade = try await orders.execute(MarketOrder(side: .buy, amount: .usd(1000)))

        #expect(trade.price == Decimal(string: "97412.50"))   // the exact socket price, not a rounded or UI value
        #expect(trade.usdAmount == 1000)
        #expect(trade.walletAfter.usd == 9000)
        #expect(trade.walletAfter.btc == trade.btcAmount)

        let reopened = try PersistenceActor.make(storeURL: url)   // a new launch
        #expect(try await reopened.trades() == [trade])
        #expect(try await reopened.wallet() == trade.walletAfter)
    }

    // Why: after a network drop the app must trade on the new connection's price, never on the last
    // price from the dead socket. Buying at 50k and selling at 60k also checks the wallet arithmetic end to end.
    @Test("after a dropped connection the order fills at the price from the new connection")
    func reconnectPriceIsUsed() async throws {
        let store = MarketStore()
        // First socket sends one price and drops; the second sends a newer one and stays open.
        let stream = makeStream([[Self.tradeMessage(price: "50000")], [Self.tradeMessage(price: "60000")]])
        var events = stream.events(interval: .oneMinute).makeAsyncIterator()
        let ledger = try PersistenceActor.make(inMemory: true)
        let orders = PlaceOrderUseCase(ledger: ledger, market: store, now: { Self.now })

        await pumpToNextPrice(&events, into: store)
        let buy = try await orders.execute(MarketOrder(side: .buy, amount: .usd(5000)))
        await pumpToNextPrice(&events, into: store)
        let sell = try await orders.execute(MarketOrder(side: .sell, amount: .btc(buy.btcAmount)))

        #expect(buy.price == 50_000)
        #expect(sell.price == 60_000)
        #expect(sell.walletAfter == Wallet(usd: 11_000, btc: 0))   // 0.1 BTC bought at 50k, sold at 60k
        #expect(try await ledger.trades().count == 2)
    }

    // Why: a quiet socket is the dangerous case, the screen still shows a price. A refused order must
    // leave the ledger untouched, or the wallet and the history would disagree.
    @Test("an order on a stale price is refused and nothing is written")
    func stalePriceWritesNothing() async throws {
        let store = await makeStore(price: "50000")
        let ledger = try PersistenceActor.make(inMemory: true)
        let later = Self.now.addingTimeInterval(30)   // the socket went quiet 30 s ago
        let orders = PlaceOrderUseCase(ledger: ledger, market: store, now: { later })

        await #expect(throws: TradingError.self) {
            try await orders.execute(MarketOrder(side: .buy, amount: .usd(1000)))
        }
        #expect(try await ledger.trades().isEmpty)
        #expect(try await ledger.wallet() == .initial)
    }

    // Why: a double tap or two screens can send orders at the same moment. With real persistence under
    // the use case, both must not read the same balance and spend it twice.
    @Test("two orders sent together cannot spend the same balance twice")
    func concurrentOrdersAreSerialized() async throws {
        let store = await makeStore(price: "50000")
        let ledger = try PersistenceActor.make(inMemory: true)
        let orders = PlaceOrderUseCase(ledger: ledger, market: store, now: { Self.now })

        async let first = orders.execute(MarketOrder(side: .buy, amount: .usd(6000)))
        async let second = orders.execute(MarketOrder(side: .buy, amount: .usd(6000)))
        let results = await [try? first, try? second]

        // $10,000 cannot pay for both: exactly one fills, the other is refused for balance.
        #expect(results.compactMap { $0 }.count == 1)
        #expect(try await ledger.trades().count == 1)
        #expect(try await ledger.wallet().usd == 4000)
    }
}
