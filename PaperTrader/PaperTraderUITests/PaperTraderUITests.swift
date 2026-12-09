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

        tab("Portfolio", in: app).tap()
        XCTAssertTrue(app.staticTexts["$10,000.00"].waitForExistence(timeout: 5))

        tab("History", in: app).tap()
        XCTAssertTrue(app.staticTexts["No trades yet"].waitForExistence(timeout: 5))
    }

    // Why: the main user journey across three screens (Market, trade sheet, History). Unit tests cover
    // each view model; only this shows the screens are wired to the same ledger.
    @MainActor
    func testBuyAtMarketAppearsInHistory() throws {
        let app = launch()
        try buyQuarter(app)

        tab("History", in: app).tap()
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
        fillAndConfirm(app, chip: "Max", confirm: "Sell at market")
        XCTAssertTrue(text(in: app, startingWith: "Sold").waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        tab("History", in: app).tap()
        XCTAssertTrue(app.staticTexts["Sell"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Buy"].exists)

        tab("Portfolio", in: app).tap()
        XCTAssertTrue(text(in: app, containing: "0.00 BTC").waitForExistence(timeout: 5))
    }

    // Why: reset is the only destructive action in the app. It must go through the confirmation and
    // update Portfolio and History together.
    @MainActor
    func testResetAccountClearsHistoryAndRestoresBalance() throws {
        let app = launch()
        try buyQuarter(app)

        tab("Portfolio", in: app).tap()
        XCTAssertTrue(text(in: app, containing: "USD, $7,500.00").waitForExistence(timeout: 5))
        app.buttons["Reset account"].tap()
        app.buttons["Reset"].tap()
        XCTAssertTrue(text(in: app, containing: "USD, $10,000.00").waitForExistence(timeout: 5))

        tab("History", in: app).tap()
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

    /// iPhone shows the tabs in a bottom tab bar; iPad shows them as plain buttons at the top.
    @MainActor
    private func tab(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let inTabBar = app.tabBars.buttons[name]
        let button = inTabBar.exists ? inTabBar : app.buttons[name].firstMatch
        // On iPad a banner can cover the top tabs for a few seconds; wait until the tab can take a tap.
        _ = XCTWaiter().wait(for: [expectation(for: NSPredicate(format: "isHittable == true"), evaluatedWith: button)],
                             timeout: 6)
        return button
    }

    /// Fills the amount with a percent chip and places the order.
    /// On iPad the sheet is still sliding in when its buttons first exist, and a tap during that slide is
    /// lost. So the chip is tapped until the order button enables, which proves the amount was filled in.
    @MainActor
    private func fillAndConfirm(_ app: XCUIApplication, chip: String, confirm title: String) {
        let confirm = app.buttons[title]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        for _ in 0..<3 where !confirm.isEnabled {
            app.buttons[chip].tap()
            _ = XCTWaiter().wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: confirm)],
                                 timeout: 2)
        }
        confirm.tap()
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
        fillAndConfirm(app, chip: "25%", confirm: "Buy at market")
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
