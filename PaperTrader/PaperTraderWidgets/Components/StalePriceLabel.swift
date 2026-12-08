//
//  StalePriceLabel.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Shown when the system marks the Live Activity content as out of date.
//

import SwiftUI
import DesignSystem

struct StalePriceLabel: View {
    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: "clock.badge.exclamationmark")
                .accessibilityHidden(true)
            Text("widget_price_stale")
                .lineLimit(1)
        }
        .font(.captionLabel)
        .foregroundStyle(.secondary)
    }
}

#Preview("Light") { StalePriceLabel().preferredColorScheme(.light) }
#Preview("Dark") { StalePriceLabel().preferredColorScheme(.dark) }
