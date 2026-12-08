//
//  Typography.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Text styles. Monospaced digits keep prices from jumping as they tick.
//

import SwiftUI

public extension Font {
    /// Large live price in the market header.
    static let priceHero = Font.system(size: 34, weight: .semibold, design: .rounded)
        .monospacedDigit()
    /// Prices inside lists and cards.
    static let priceBody = Font.body.monospacedDigit()
    /// Small captions (timestamps, labels).
    static let captionLabel = Font.caption.weight(.medium)
}
