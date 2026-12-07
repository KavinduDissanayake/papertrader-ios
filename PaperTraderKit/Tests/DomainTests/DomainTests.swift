//
//  DomainTests.swift
//  DomainTests
//
//  Smoke test that proves the Domain module compiles and links.
//  Real tests (TradingEngine, rules, use cases) are added in Phase 1.
//

import Testing
@testable import Domain

@Suite("Domain module")
struct DomainModuleTests {

    @Test("module links")
    func moduleLinks() {
        _ = DomainModule.self
    }
}
