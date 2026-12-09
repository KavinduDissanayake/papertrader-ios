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
    /// When the shown price was read. With it the label counts up by itself ("Updated 2 min ago"):
    /// the system runs that timer, so it stays truthful while the app is suspended.
    var since: Date?

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: "clock.badge.exclamationmark")
                .accessibilityHidden(true)
            Group {
                if let since {
                    Text("widget_price_updated_ago \(Text(since, style: .relative))")
                } else {
                    Text("widget_price_stale")
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .monospacedDigit()
        }
        .font(.captionLabel)
        .foregroundStyle(.secondary)
    }
}

#Preview("Light") { StalePriceLabel().preferredColorScheme(.light) }
#Preview("Dark") { StalePriceLabel().preferredColorScheme(.dark) }
#Preview("Counting up") { StalePriceLabel(since: .now.addingTimeInterval(-125)) }
