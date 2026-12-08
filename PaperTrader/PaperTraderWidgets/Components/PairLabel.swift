//
//  PairLabel.swift
//  PaperTraderWidgets
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Bitcoin symbol in the brand accent with the "BTC / USD" caption.
//

import SwiftUI
import DesignSystem

struct PairLabel: View {
    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: "bitcoinsign.circle.fill")
                .foregroundStyle(Color.accent)
                .accessibilityHidden(true)
            Text("widget_pair")
                .font(.captionLabel)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

#Preview("Light") { PairLabel().preferredColorScheme(.light) }
#Preview("Dark") { PairLabel().preferredColorScheme(.dark) }
