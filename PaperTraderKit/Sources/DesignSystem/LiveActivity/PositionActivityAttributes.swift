//
//  PositionActivityAttributes.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Live Activity contract. It lives in the package because the app (which
//  starts the activity) and the widget extension (which draws it) must
//  compile the very same type.
//

#if os(iOS)
import ActivityKit
import Domain

public struct PositionActivityAttributes: ActivityAttributes {
    public typealias ContentState = PortfolioSnapshot

    public init() {}
}
#endif
