//
//  ColorAssetTests.swift
//  DesignSystemTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Guards against a token pointing at a colour set that doesn't exist in
//  Colors.xcassets (SwiftUI would silently render nothing).
//

import Testing
import UIKit
@testable import DesignSystem

@Suite("Color assets")
struct ColorAssetTests {

    @Test("every ColorAsset exists in the asset catalog", arguments: ColorAsset.allCases)
    func assetExists(asset: ColorAsset) {
        #expect(UIColor(named: asset.rawValue, in: .module, compatibleWith: nil) != nil)
    }
}
