//
//  InputPatternTests.swift
//  UtilsTests
//
//  Created by Kavindu Dissanayake on 2026-12-09.
//

import Foundation
import Testing
@testable import Utils

@Suite("InputPattern")
struct InputPatternTests {

    private let usd = InputPattern.decimalAmount(maxFractionDigits: 2, locale: Locale(identifier: "en_US"))

    // Why: the field must accept every step on the way to a valid amount, not only the finished number.
    @Test("accepts a decimal amount while it is being typed", arguments: ["", "1", "12.", "12.5", "12.50", ".5"])
    func acceptsPartialAmounts(text: String) {
        #expect(usd.matches(text))
    }

    // Why: USD has cents and nothing smaller; extra digits would be silently rounded away at the order.
    @Test("rejects extra decimals, a second separator and anything that is not a number",
          arguments: ["12.505", "1.2.3", "12a", "-5", " 5", "1,5"])
    func rejectsInvalidAmounts(text: String) {
        #expect(!usd.matches(text))
    }

    // Why: a German user types "1,5"; the pattern must follow the locale like the parser does.
    @Test("accepts the locale's decimal separator as well as the dot")
    func followsLocale() {
        let german = InputPattern.decimalAmount(maxFractionDigits: 8, locale: Locale(identifier: "de_DE"))
        #expect(german.matches("0,12345678"))
        #expect(german.matches("0.12345678"))
        #expect(!german.matches("0,123456789"))
    }

    @Test("zero fraction digits means whole numbers only")
    func wholeNumbers() {
        let whole = InputPattern.decimalAmount(maxFractionDigits: 0)
        #expect(whole.matches("42"))
        #expect(!whole.matches("42."))
    }

    @Test("an invalid regex matches nothing instead of crashing")
    func invalidRegex() {
        #expect(!InputPattern(regex: "(").matches("anything"))
    }
}
