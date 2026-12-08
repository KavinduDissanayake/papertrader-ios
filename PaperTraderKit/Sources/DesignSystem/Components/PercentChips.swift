//
//  PercentChips.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  25 % / 50 % / 75 % / Max shortcuts for an order amount. Reports the
//  fraction (0.25 … 1); the caller turns it into an amount.
//

import SwiftUI

public struct PercentChips: View {

    private static let options: [(label: String, fraction: Decimal)] = [
        ("25%", Decimal(string: "0.25")!), ("50%", Decimal(string: "0.5")!),
        ("75%", Decimal(string: "0.75")!), (String(localized: "percent_max", bundle: .module), 1),
    ]

    private let onSelect: (Decimal) -> Void

    public init(onSelect: @escaping (Decimal) -> Void) {
        self.onSelect = onSelect
    }

    public var body: some View {
        HStack(spacing: Spacing.sm) {
            ForEach(Self.options, id: \.label) { option in
                Button(option.label) { onSelect(option.fraction) }
                    .font(.footnote.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
            }
        }
    }
}

#Preview {
    PercentChips { _ in }
        .padding()
}
