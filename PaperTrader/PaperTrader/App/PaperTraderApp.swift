//
//  PaperTraderApp.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  App entry point. `.withAppDependencies()` creates the composition root and
//  router once and puts them in the SwiftUI environment for the whole tree.
//

import SwiftUI
import DesignSystem

@main
struct PaperTraderApp: App {

    /// Covers the app with the animated continuation of the launch screen, once per launch.
    @State private var isSplashing = true

    init() {
        // Custom fonts live in the DesignSystem package, so they are registered
        // in code once at launch instead of via Info.plist.
        FontRegistry.registerAll()
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                    .withAppDependencies()
                if isSplashing {
                    SplashView { isSplashing = false }
                }
            }
        }
    }
}
