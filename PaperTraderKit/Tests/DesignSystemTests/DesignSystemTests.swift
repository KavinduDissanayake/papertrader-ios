//
//  DesignSystemTests.swift
//  DesignSystemTests
//
//  Smoke test that proves the DesignSystem module compiles and links.
//  Formatter tests are added in Phase 3.
//

import Testing
@testable import DesignSystem

@Suite("DesignSystem module")
struct DesignSystemModuleTests {

    @Test("module links")
    func moduleLinks() {
        _ = DesignSystemModule.self
    }
}
