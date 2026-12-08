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

    init() {
        // Custom fonts live in the DesignSystem package, so they are registered
        // in code once at launch instead of via Info.plist.
        FontRegistry.registerAll()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .withAppDependencies()
        }
    }
}
