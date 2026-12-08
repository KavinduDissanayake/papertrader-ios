//
//  FontRegistryTests.swift
//  DesignSystemTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Proves every bundled font file ships and registers. A missing font would
//  otherwise fall back to the system font silently.
//

import Testing
import UIKit
@testable import DesignSystem

@Suite("Fonts")
struct FontRegistryTests {

    @Test("every font file is in the bundle", arguments: FontRegistry.fontNames)
    func fileBundled(name: String) {
        #expect(Bundle.module.url(forResource: name, withExtension: "ttf") != nil)
    }

    @Test("every font is usable after registration", arguments: FontRegistry.fontNames)
    func registered(name: String) {
        FontRegistry.registerAll()
        #expect(UIFont(name: name, size: 12) != nil)
    }
}
