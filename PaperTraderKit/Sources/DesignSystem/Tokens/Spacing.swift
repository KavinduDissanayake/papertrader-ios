//
//  Spacing.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  4-pt spacing scale and corner radii.
//

import SwiftUI

public enum Spacing {
    public static let xs: CGFloat = 4
    public static let sm: CGFloat = 8
    public static let md: CGFloat = 16
    public static let lg: CGFloat = 24
    public static let xl: CGFloat = 32
}

public enum Radius {
    public static let card: CGFloat = 16
    public static let control: CGFloat = 12
    public static let pill: CGFloat = 999
    /// Matches an inset-grouped `List` section on iOS 26, so cards and list screens look alike.
    public static let groupedCard: CGFloat = 26
}
