//
//  Router.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Design note — Router pattern
//  -----------------------------
//  Navigation state lives in ONE observable object instead of being scattered
//  across views (`@State var showDetail`, nested NavigationLinks…).
//
//  • One `[Destination]` path per tab, so switching tabs never loses where
//    you were in another tab.
//  • Views ask the router to navigate (`router.push(.x)`); they never build
//    the destination view themselves — `ViewFactory` does that.
//  • The router holds ONLY navigation state. App data (wallet, trades, prices)
//    lives in use cases / ViewModels, never here.
//
//  Injected through the environment by `PaperTraderApp`; not a singleton.
//

import Foundation
import Observation

@MainActor
@Observable
final class Router {

    /// Currently selected tab.
    var selectedTab: AppTab = .market

    /// Navigation stack per tab.
    var paths: [AppTab: [Destination]] = [:]

    // MARK: - Navigation

    /// Push a screen onto the current tab's stack.
    func push(_ destination: Destination) {
        paths[selectedTab, default: []].append(destination)
    }

    /// Go back one screen in the current tab.
    func pop() {
        guard paths[selectedTab]?.isEmpty == false else { return }
        paths[selectedTab]?.removeLast()
    }

    /// Back to the tab's root screen.
    func popToRoot() {
        paths[selectedTab] = []
    }

    /// Switch tab. Tapping the already-selected tab pops it to root (iOS convention).
    func select(_ tab: AppTab) {
        if tab == selectedTab { popToRoot() }
        selectedTab = tab
    }

    /// Two-way binding for `NavigationStack(path:)` of one tab.
    func path(for tab: AppTab) -> [Destination] {
        paths[tab] ?? []
    }

    func setPath(_ path: [Destination], for tab: AppTab) {
        paths[tab] = path
    }
}
