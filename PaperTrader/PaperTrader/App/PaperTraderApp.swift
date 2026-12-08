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

@main
struct PaperTraderApp: App {

    var body: some Scene {
        WindowGroup {
            RootView()
                .withAppDependencies()
        }
    }
}
