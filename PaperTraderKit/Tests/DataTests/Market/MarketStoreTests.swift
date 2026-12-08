//
//  MarketStoreTests.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
@testable import Data
import Domain

@Suite("MarketStore")
struct MarketStoreTests {

    @Test("keeps the latest price tick and ignores other events")
    func keepsLatestTick() async {
        let store = MarketStore()
        #expect(await store.latestTick() == nil)

        let tick = PriceTick(price: 97_000, tradeTime: .now, receivedAt: .now)
        await store.apply(.price(tick))
        await store.apply(.connection(.reconnecting(attempt: 1)))

        #expect(await store.latestTick() == tick)
    }
}
