//
//  FontRegistry.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Registers the bundled custom fonts (Inter + JetBrains Mono, both SIL Open
//  Font License) with Core Text at runtime.
//
//  Why at runtime? Fonts inside a Swift package can't be listed in the app's
//  Info.plist (`UIAppFonts`), because they live in the package's own resource
//  bundle. Registering them here keeps the package self-contained: the app,
//  widget and previews all call `FontRegistry.registerAll()` once.
//

import CoreText
import Foundation

public enum FontRegistry {

    /// PostScript names of every bundled font file (file name == PostScript name).
    static let fontNames: [String] = [
        "Inter-Regular", "Inter-Medium", "Inter-SemiBold", "Inter-Bold",
        "JetBrainsMono-Regular", "JetBrainsMono-Medium", "JetBrainsMono-SemiBold", "JetBrainsMono-Bold",
    ]

    /// Registered once per process; safe to call many times.
    private static let registration: Void = {
        for name in fontNames {
            guard let url = Bundle.module.url(forResource: name, withExtension: "ttf") else {
                assertionFailure("Missing font file \(name).ttf in DesignSystem resources")
                continue
            }
            // `.process` scope = available to this process only. Error is ignored
            // when the font is already registered (e.g. previews re-running).
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()

    /// Call once at launch (App init, widget entry, previews).
    public static func registerAll() {
        _ = registration
    }
}
