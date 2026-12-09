//
//  TradeButtonBar.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Buy / Sell bar pinned above the floating tab bar. Slim capsules with an
//  arrow icon, a haptic on tap, and a "waiting" note while trading is off.
//  Each button can be the source of the trade sheet's zoom transition.
//

import SwiftUI
import Domain
import DesignSystem

struct TradeButtonBar: View {
    let isEnabled: Bool
    /// When set, the trade sheet zooms out of the tapped button (iOS 18+).
    var zoomNamespace: Namespace.ID?
    let onTrade: (OrderSide) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Bumped on every tap so the haptic fires even when the same side is tapped twice.
    @State private var tapCount = 0
    /// Slimmer than `.large` controls (≈ 56 pt) but still well above the 44 pt touch minimum.
    private let buttonHeight: CGFloat = 50

    var body: some View {
        VStack(spacing: Spacing.sm) {
            if !isEnabled {
                // Says why the buttons are off, instead of leaving two grey slabs.
                Label("market_waiting_for_price", systemImage: "clock")
                    .font(.captionLabel)
                    .foregroundStyle(.secondary)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
            }
            HStack(spacing: Spacing.sm + Spacing.xs) {
                button(.buy, title: "trade_buy_button", systemImage: "arrow.down.left", tint: .tradeBuy)
                button(.sell, title: "trade_sell_button", systemImage: "arrow.up.right", tint: .tradeSell)
            }
            .disabled(!isEnabled)
        }
        .animation(.easeInOut(duration: 0.25), value: isEnabled)
        .sensoryFeedback(.impact(weight: .medium), trigger: tapCount)
        .padding(.horizontal, Spacing.md)
        .padding(.top, Spacing.sm)
        .padding(.bottom, Spacing.sm)   // breathing room above the floating tab bar
    }

    private func button(_ side: OrderSide, title: LocalizedStringKey, systemImage: String, tint: Color) -> some View {
        Button {
            tapCount += 1
            onTrade(side)
        } label: {
            Label(title, systemImage: systemImage)
                .font(.labelText)
                .frame(maxWidth: .infinity, minHeight: buttonHeight)
                .foregroundStyle(.white)
                .background(isEnabled ? tint : Color.secondary.opacity(0.35), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle(reduceMotion: reduceMotion))
        .zoomTransitionSource(id: side, in: zoomNamespace)
    }
}

/// Small press-down feedback; opacity only when Reduce Motion is on.
private struct PressScaleStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview("Enabled") { TradeButtonBar(isEnabled: true) { _ in } }
#Preview("Disabled") { TradeButtonBar(isEnabled: false) { _ in } }
