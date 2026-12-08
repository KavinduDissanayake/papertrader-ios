//
//  DesignSystemTests.swift
//  DesignSystemTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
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
