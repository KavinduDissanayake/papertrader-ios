//
//  DataTests.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Smoke test that proves the Data module compiles and links against Domain.
//  Real tests (decoding, reconnect, persistence) are added in Phases 3–5.
//

import Testing
@testable import Data

@Suite("Data module")
struct DataModuleTests {

    @Test("module links")
    func moduleLinks() {
        _ = DataModule.self
    }
}
