//
//  Fixture.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Loads recorded Binance JSON responses from the test bundle.
//

import Foundation

enum Fixture {
    static func data(_ name: String) throws -> Data {
        let url = try requireURL(name)
        return try Data(contentsOf: url)
    }

    private static func requireURL(_ name: String) throws -> URL {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return url
    }
}
