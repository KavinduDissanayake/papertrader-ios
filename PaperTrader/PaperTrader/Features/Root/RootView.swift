//
//  RootView.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Top-level navigation: one TabView, one NavigationStack per tab, each bound
//  to the Router's path for that tab. Destinations are resolved by ViewFactory.
//

import SwiftUI

struct RootView: View {

    @Environment(\.appContainer) private var container
    @Environment(Router.self) private var router

    var body: some View {
        let factory = ViewFactory(container: container)

        TabView(selection: Binding(get: { router.selectedTab }, set: { router.select($0) })) {
            ForEach(AppTab.allCases) { tab in
                NavigationStack(path: Binding(get: { router.path(for: tab) },
                                              set: { router.setPath($0, for: tab) })) {
                    factory.root(for: tab)
                        .navigationDestination(for: Destination.self) { factory.view(for: $0) }
                }
                .tag(tab)
                .tabItem { Label(tab.title, systemImage: tab.systemImage) }
            }
        }
    }
}

#Preview {
    RootView()
        .withPreviewDependencies()
}
