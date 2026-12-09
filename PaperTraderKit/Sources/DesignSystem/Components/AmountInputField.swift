//
//  AmountInputField.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Large numeric field for an order amount, with its unit and an inline
//  error under it (e.g. "Insufficient USD balance.").
//

import SwiftUI

public struct AmountInputField: View {

    @Binding private var text: String
    private let unit: String
    private let error: String?
    private let focusOnAppear: Bool
    private let accepts: (String) -> Bool
    @FocusState private var isFocused: Bool
    @State private var lastAccepted = ""

    /// - Parameter accepts: decides whether the field may hold a text. A keystroke that turns an accepted
    ///   rejected text is undone. The default accepts everything.
    public init(text: Binding<String>, unit: String, error: String? = nil, focusOnAppear: Bool = false,
                accepts: @escaping (String) -> Bool = { _ in true }) {
        self.accepts = accepts
        _text = text
        self.unit = unit
        self.error = error
        self.focusOnAppear = focusOnAppear
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
                TextField("0", text: $text)
                    .keyboardType(.decimalPad)
                    .focused($isFocused)
                    .font(.priceHero)
                    .minimumScaleFactor(0.5)
                    .accessibilityLabel(String(localized: "amount_accessibility \(unit)", bundle: .module))
                Text(unit)
                    .font(.priceBody)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, Spacing.md + Spacing.xs)   // same 20 pt inset as grouped cards
            .padding(.vertical, Spacing.md)
            .background(Color.groupedCard, in: RoundedRectangle(cornerRadius: Radius.groupedCard))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.groupedCard)
                    .stroke(error == nil ? Color.clear : Color.priceDown, lineWidth: 1)
            }

            if let error {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(Color.priceDown)
                    .accessibilityLabel(String(localized: "amount_error_accessibility \(error)", bundle: .module))
            }
        }
        .onAppear { if focusOnAppear { isFocused = true } }
        .onAppear { lastAccepted = text }
        // Undone here, after the change, because a text field ignores a value reverted while it is being set.
        // It goes back to the last accepted text, not the previous one, so a fast burst of keys cannot
        // slip through. Deleting is always allowed, so text the rule no longer fits can be edited away.
        .onChange(of: text) { _, new in
            if accepts(new) || new.count < lastAccepted.count { lastAccepted = new } else { text = lastAccepted }
        }
    }
}

#Preview("Empty and with error") {
    VStack(spacing: Spacing.lg) {
        AmountInputField(text: .constant(""), unit: "USD")
        AmountInputField(text: .constant("12000"), unit: "USD", error: "Insufficient USD balance.")
    }
    .padding()
}
