//
//  View+ZoomTransition.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  iOS 18 zoom transition (a sheet grows out of the control that opened it)
//  with a plain fallback, so call sites need no `#available` checks.
//  Pass a nil namespace to opt out, e.g. when Reduce Motion is on.
//

import SwiftUI

public extension View {
    /// Marks this view as the place a zoom transition starts from (iOS 18+).
    @ViewBuilder
    func zoomTransitionSource(id: some Hashable, in namespace: Namespace.ID?) -> some View {
        if #available(iOS 18, *), let namespace {
            matchedTransitionSource(id: id, in: namespace)
        } else {
            self
        }
    }

    /// Presents this sheet / pushed view by zooming out of its source (iOS 18+); default transition otherwise.
    @ViewBuilder
    func zoomTransition(sourceID: some Hashable, in namespace: Namespace.ID?) -> some View {
        if #available(iOS 18, *), let namespace {
            navigationTransition(.zoom(sourceID: sourceID, in: namespace))
        } else {
            self
        }
    }
}
