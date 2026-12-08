//
//  RouterTests.swift
//  PaperTraderTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Testing
@testable import PaperTrader

@MainActor
@Suite("Router")
struct RouterTests {

    @Test("starts on Market with empty stacks")
    func initialState() {
        let router = Router()
        #expect(router.selectedTab == .market)
        #expect(router.path(for: .market).isEmpty)
    }

    @Test("push and pop act on the selected tab only")
    func pushPop() {
        let router = Router()
        router.push(.placeholder(title: "A"))
        router.push(.placeholder(title: "B"))
        #expect(router.path(for: .market) == [.placeholder(title: "A"), .placeholder(title: "B")])
        #expect(router.path(for: .history).isEmpty)

        router.pop()
        #expect(router.path(for: .market) == [.placeholder(title: "A")])
    }

    @Test("pop on an empty stack does nothing")
    func popEmpty() {
        let router = Router()
        router.pop()
        #expect(router.path(for: .market).isEmpty)
    }

    @Test("each tab keeps its own stack when switching")
    func perTabStacks() {
        let router = Router()
        router.push(.placeholder(title: "M"))
        router.select(.history)
        router.push(.placeholder(title: "H"))
        router.select(.market)
        #expect(router.path(for: .market) == [.placeholder(title: "M")])
        #expect(router.path(for: .history) == [.placeholder(title: "H")])
    }

    @Test("re-selecting the current tab pops it to root")
    func reselectPopsToRoot() {
        let router = Router()
        router.push(.placeholder(title: "M"))
        router.select(.market)
        #expect(router.path(for: .market).isEmpty)
    }

    @Test("setPath replaces a tab's stack (NavigationStack back swipe)")
    func setPath() {
        let router = Router()
        router.setPath([.placeholder(title: "X")], for: .portfolio)
        #expect(router.path(for: .portfolio) == [.placeholder(title: "X")])
    }
}
