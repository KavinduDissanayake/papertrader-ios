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
import DesignSystem

struct RootView: View {

    @Environment(\.appContainer) private var container
    @Environment(Router.self) private var router
    @Environment(BannerCenter.self) private var banners
    @Environment(PortfolioViewModel.self) private var portfolio
    @State private var showsStorageAlert = false

    var body: some View {
        let factory = ViewFactory(container: container, portfolio: portfolio)

        TabView(selection: Binding(get: { router.selectedTab }, set: { router.select($0) })) {
            ForEach(AppTab.allCases) { tab in
                NavigationStack(path: Binding(get: { router.path(for: tab) },
                                              set: { router.setPath($0, for: tab) })) {
                    factory.root(for: tab)
                        .navigationDestination(for: Destination.self) { factory.view(for: $0) }
                }
                .modifier(TabContentFade())
                .tag(tab)
                .tabItem { Label(tab.title, systemImage: tab.systemImage) }
            }
        }
        .bannerHost(banners)
        .alert("alert_storage_failed_title", isPresented: $showsStorageAlert) {
            Button("common_close") {}
        } message: {
            Text("alert_storage_failed_message")
        }
        .onAppear { showsStorageAlert = container.isLedgerTemporary }
    }
}

/// Fades a tab's content in when it is selected, instead of the hard cut between tabs.
/// Opacity only, so it is also the Reduce Motion behaviour.
private struct TabContentFade: ViewModifier {
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .onAppear { withAnimation(.easeOut(duration: 0.2)) { isVisible = true } }
            .onDisappear { isVisible = false }
    }
}

#Preview {
    RootView()
        .withPreviewDependencies()
}
