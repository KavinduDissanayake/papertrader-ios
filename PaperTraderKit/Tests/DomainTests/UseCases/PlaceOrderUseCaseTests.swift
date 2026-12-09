//
//  PlaceOrderUseCaseTests.swift
//  DomainTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
@testable import Domain

@Suite("PlaceOrderUseCase")
struct PlaceOrderUseCaseTests {

    private static let now = Date(timeIntervalSince1970: 1_000)

    private func makeUseCase(ledger: FakeLedger = FakeLedger(), tickAge: TimeInterval = 0) -> PlaceOrderUseCase {
        let tick = PriceTick(price: 50_000, tradeTime: Self.now, receivedAt: Self.now.addingTimeInterval(-tickAge))
        return PlaceOrderUseCase(ledger: ledger, market: FakeMarket(tick: tick), now: { Self.now })
    }

    @Test("buy executes at the live price and is saved")
    func buySaves() async throws {
        let ledger = FakeLedger()
        let trade = try await makeUseCase(ledger: ledger).execute(MarketOrder(side: .buy, amount: .usd(1000)))

        #expect(trade.price == 50_000)
        #expect(trade.walletAfter.usd == 9000)
        #expect(await ledger.trades == [trade])
        #expect(try await ledger.wallet() == trade.walletAfter)
    }

    @Test("stale price is refused and nothing is saved")
    func stalePrice() async {
        let ledger = FakeLedger()
        await #expect(throws: TradingError.self) {
            try await makeUseCase(ledger: ledger, tickAge: 10).execute(MarketOrder(side: .buy, amount: .usd(100)))
        }
        #expect(await ledger.trades.isEmpty)
    }

    @Test("double tap cannot spend the same dollars twice")
    func doubleTap() async {
        let ledger = FakeLedger()
        let useCase = makeUseCase(ledger: ledger)
        let order = MarketOrder(side: .buy, amount: .usd(6000))

        async let first = Result { () async throws(TradingError) in try await useCase.execute(order) }
        async let second = Result { () async throws(TradingError) in try await useCase.execute(order) }
        let results = await [first, second]

        #expect(results.filter { (try? $0.get()) != nil }.count == 1)
        #expect(await ledger.trades.count == 1)
    }

    @Test("save failure surfaces as persistenceFailed")
    func saveFails() async {
        let ledger = FakeLedger(failsOnRecord: true)
        await #expect(throws: TradingError.persistenceFailed) {
            try await makeUseCase(ledger: ledger).execute(MarketOrder(side: .buy, amount: .usd(100)))
        }
    }
}

// MARK: - Fakes

private actor FakeLedger: WalletRepository, TradeRecording {
    private(set) var trades: [Trade] = []
    private let failsOnRecord: Bool

    init(failsOnRecord: Bool = false) { self.failsOnRecord = failsOnRecord }

    func wallet() -> Wallet { trades.last?.walletAfter ?? .initial }
    func reset() { trades = [] }
    func record(_ trade: Trade) throws {
        if failsOnRecord { throw CocoaError(.fileWriteUnknown) }
        trades.append(trade)
    }
}

private struct FakeMarket: MarketSnapshotProviding {
    let tick: PriceTick?
    func latestTick() async -> PriceTick? { tick }
}

private extension Result where Failure == TradingError {
    init(_ body: () async throws(TradingError) -> Success) async {
        do { self = .success(try await body()) } catch { self = .failure(error) }
    }
}
