//
//  PaperTraderUITests.swift
//  PaperTraderUITests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One end-to-end flow on the real screens. The wallet is in memory (`-uiTesting`); the price is the
//  live Binance feed, so the flow is skipped, not failed, when there is no network.
//

import XCTest

final class PaperTraderUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testBuyAtMarketAppearsInHistory() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()

        let buy = app.buttons["Buy BTC"]
        XCTAssertTrue(buy.waitForExistence(timeout: 10))
        // Trading is disabled until a live price arrives.
        let enabled = expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: buy)
        guard XCTWaiter().wait(for: [enabled], timeout: 20) == .completed else {
            throw XCTSkip("No live price: the Binance feed is not reachable from this machine.")
        }
        buy.tap()

        app.buttons["25%"].tap()                       // $2,500 of the $10,000 starting balance
        app.buttons["Buy at market"].tap()
        let bought = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Bought'")).firstMatch
        XCTAssertTrue(bought.waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["Buy"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '$2,500.00'")).firstMatch.exists)
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
