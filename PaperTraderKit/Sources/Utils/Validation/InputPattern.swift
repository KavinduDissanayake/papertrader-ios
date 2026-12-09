//
//  InputPattern.swift
//  Utils
//
//  Created by Kavindu Dissanayake on 2026-12-09.
//
//  Reusable regex patterns for checking text while the user types it.
//  A pattern answers one question: "may the field hold this text?". Rules that need
//  live data (balance, price age) are not patterns; they live in Domain's OrderValidationRule.
//

import Foundation

public struct InputPattern: Sendable, Equatable {

    /// The regular expression the whole text must match.
    public let regex: String

    public init(regex: String) {
        self.regex = regex
    }

    /// True when the whole text matches. An invalid `regex` matches nothing.
    public func matches(_ text: String) -> Bool {
        text.range(of: "^(?:\(regex))$", options: .regularExpression) != nil
    }

    /// A decimal amount as it is being typed: digits, then at most one decimal separator with up to
    /// `maxFractionDigits` digits after it. Empty text and a trailing separator ("12.") are allowed,
    /// because the user passes through them on the way to a full number.
    /// Both "." and the locale's own separator are accepted, the same as the amount parser.
    public static func decimalAmount(maxFractionDigits: Int, locale: Locale = .current) -> InputPattern {
        let separators = Set([".", locale.decimalSeparator ?? "."])
            .map(NSRegularExpression.escapedPattern(for:)).sorted().joined(separator: "|")
        guard maxFractionDigits > 0 else { return InputPattern(regex: #"\d*"#) }
        return InputPattern(regex: #"\d*(?:(?:\#(separators))\d{0,\#(maxFractionDigits)})?"#)
    }
}
