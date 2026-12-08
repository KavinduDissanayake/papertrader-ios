//
//  GroupedCard.swift
//  DesignSystem
//
//  Card surface for screens that are not a `List`, so they line up with the
//  inset-grouped list screens (Portfolio, History): same fill, same inner inset.
//

import SwiftUI
import UIKit

public extension View {
    /// Wraps the content in an inset-grouped card. Put it on a `Color.groupedBackground` screen.
    func groupedCard() -> some View {
        padding(.horizontal, Spacing.md + Spacing.xs)   // List row inset is 20 pt
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.groupedCard, in: RoundedRectangle(cornerRadius: Radius.groupedCard))
    }
}

public extension Color {
    /// Screen background of an inset-grouped `List`.
    static let groupedBackground = Color(uiColor: .systemGroupedBackground)
    /// Section fill of an inset-grouped `List`.
    static let groupedCard = Color(uiColor: .secondarySystemGroupedBackground)
}

#Preview {
    VStack(spacing: Spacing.md) {
        Text(verbatim: "Card").groupedCard()
        Text(verbatim: "Another card").groupedCard()
    }
    .padding(Spacing.md)
    .frame(maxHeight: .infinity)
    .background(Color.groupedBackground)
}
