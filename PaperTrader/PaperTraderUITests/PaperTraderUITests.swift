//
//  PaperTraderUITests.swift
//  PaperTraderUITests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  End-to-end flows on the real screens. The wallet is in memory (`-uiTesting`), so every test starts
//  from $10,000 and leaves nothing behind. The price is the live Binance feed: flows that trade are
//  skipped, not failed, when there is no network.
//

import XCTest

final class PaperTraderUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Flows

    // Why: the brief fixes the starting state ($10,000, 0 BTC, empty ledger). This needs no network,
    // so it also proves the app is usable offline on first launch.
    @MainActor
    func testFreshAccountStartsWithTenThousandAndNoTrades() {
        let app = launch()

        app.tabBars.buttons["Portfolio"].tap()
        XCTAssertTrue(app.staticTexts["$10,000.00"].waitForExistence(timeout: 5))

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["No trades yet"].waitForExistence(timeout: 5))
    }

    // Why: the main user journey across three screens (Market, trade sheet, History). Unit tests cover
    // each view model; only this shows the screens are wired to the same ledger.
    @MainActor
    func testBuyAtMarketAppearsInHistory() throws {
        let app = launch()
        try buyQuarter(app)

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["Buy"].waitForExistence(timeout: 5))
        XCTAssertTrue(text(in: app, containing: "$2,500.00").exists)
    }

    // Why: Sell and the Max chip use the BTC balance the buy just produced, so this catches rounding
    // that would leave dust behind or refuse a full sell.
    @MainActor
    func testBuyThenSellAllLeavesNoBTC() throws {
        let app = launch()
        try buyQuarter(app)

        app.buttons["Sell BTC"].tap()
        app.buttons["Max"].tap()
        app.buttons["Sell at market"].tap()
        XCTAssertTrue(text(in: app, startingWith: "Sold").waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["Sell"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Buy"].exists)

        app.tabBars.buttons["Portfolio"].tap()
        XCTAssertTrue(text(in: app, containing: "0.00 BTC").waitForExistence(timeout: 5))
    }

    // Why: reset is the only destructive action in the app. It must go through the confirmation and
    // update Portfolio and History together.
    @MainActor
    func testResetAccountClearsHistoryAndRestoresBalance() throws {
        let app = launch()
        try buyQuarter(app)

        app.tabBars.buttons["Portfolio"].tap()
        XCTAssertTrue(text(in: app, containing: "USD, $7,500.00").waitForExistence(timeout: 5))
        app.buttons["Reset account"].tap()
        app.buttons["Reset"].tap()
        XCTAssertTrue(text(in: app, containing: "USD, $10,000.00").waitForExistence(timeout: 5))

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["No trades yet"].waitForExistence(timeout: 5))
    }

    // Why: launch time is the first thing a user feels; this records a baseline so a slow start shows up in review.
    @MainActor
    func testLaunchPerformance() throws {
        // One measured launch: collecting the launch metric takes minutes per iteration on the simulator.
        let options = XCTMeasureOptions()
        options.iterationCount = 1
        measure(metrics: [XCTApplicationLaunchMetric()], options: options) {
            XCUIApplication().launch()
        }
    }

    // MARK: - Helpers

    @MainActor private static var hasWarmedUp = false

    @MainActor
    private func launch() -> XCUIApplication {
        // The first launch after install can be slow enough that the runner falls back to activating the
        // app without launch arguments, which would open the saved wallet. Take that slow launch here.
        if !Self.hasWarmedUp {
            XCUIApplication().launch()
            Self.hasWarmedUp = true
        }
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()
        return app
    }

    /// Buys BTC with 25% of the starting balance ($2,500) and closes the sheet.
    @MainActor
    private func buyQuarter(_ app: XCUIApplication) throws {
        let buy = app.buttons["Buy BTC"]
        XCTAssertTrue(buy.waitForExistence(timeout: 10))
        // Trading is disabled until a live price arrives.
        let enabled = expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: buy)
        guard XCTWaiter().wait(for: [enabled], timeout: 20) == .completed else {
            throw XCTSkip("No live price: the Binance feed is not reachable from this machine.")
        }
        buy.tap()
        app.buttons["25%"].tap()
        app.buttons["Buy at market"].tap()
        XCTAssertTrue(text(in: app, startingWith: "Bought").waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
    }

    @MainActor
    private func text(in app: XCUIApplication, startingWith prefix: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    @MainActor
    private func text(in app: XCUIApplication, containing part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }
}
