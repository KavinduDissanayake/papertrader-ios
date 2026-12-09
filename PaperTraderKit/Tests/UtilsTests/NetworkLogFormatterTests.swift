//
//  NetworkLogFormatterTests.swift
//  UtilsTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//

import Foundation
import Testing
@testable import Utils

@Suite("NetworkLogFormatter")
struct NetworkLogFormatterTests {

    private static let url = URL(string: "https://api.binance.com/api/v3/klines?symbol=BTCUSDT")!

    @Test("a request shows method, URL, headers and a pretty JSON body, with secrets masked")
    func request() {
        var request = URLRequest(url: Self.url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("secret-key", forHTTPHeaderField: "X-MBX-APIKEY")
        request.httpBody = Data(#"{"b":2,"a":1}"#.utf8)

        let text = NetworkLogFormatter.request(request)

        #expect(text.hasPrefix("➡️ POST https://api.binance.com/api/v3/klines?symbol=BTCUSDT"))
        #expect(text.contains("Content-Type: application/json"))
        #expect(text.contains("X-MBX-APIKEY: ••••"))
        #expect(!text.contains("secret-key"))
        #expect(text.contains("\"a\" : 1"))   // pretty-printed, keys sorted
    }

    @Test("a response shows status, time and body")
    func response() {
        let response = HTTPURLResponse(url: Self.url, statusCode: 429, httpVersion: nil, headerFields: ["Retry-After": "3"])
        let text = NetworkLogFormatter.response(to: URLRequest(url: Self.url), response: response,
                                                data: Data("busy".utf8), error: nil, duration: 0.1234)

        #expect(text.hasPrefix("⬅️ 429 GET https://api.binance.com/api/v3/klines?symbol=BTCUSDT (123 ms)"))
        #expect(text.contains("Retry-After: 3"))
        #expect(text.contains("Body: busy"))
        #expect(NetworkLogFormatter.isFailure(response, error: nil))
    }

    @Test("long bodies are cut so the console is not flooded")
    func truncates() throws {
        let body = try #require(NetworkLogFormatter.body(Data(String(repeating: "x", count: 2_500).utf8)))
        #expect(body.hasSuffix("… (500 more characters)"))
        #expect(NetworkLogFormatter.body(nil) == nil)
    }

    @Test("every level has its own emoji")
    func emojis() {
        #expect(Set(Log.Level.allCases.map(\.emoji)).count == Log.Level.allCases.count)
    }
}

@Suite("Log")
struct LogTests {

    @Test("long messages split into pieces under the unified log's limit, keeping every character")
    func chunks() {
        let text = (1...40).map { "line \($0) " + String(repeating: "x", count: 50) }.joined(separator: "\n")
        let parts = Log.chunks(text, limit: 900)

        #expect(parts.count > 1)
        #expect(parts.allSatisfy { $0.count <= 900 })
        #expect(parts.joined(separator: "\n") == text)
    }

    @Test("a single line longer than the limit is cut into pieces too")
    func longLine() {
        let parts = Log.chunks(String(repeating: "y", count: 2_000), limit: 900)
        #expect(parts.map(\.count) == [900, 900, 200])
    }

    @Test("a short message stays one piece")
    func short() {
        #expect(Log.chunks("hello") == ["hello"])
    }
}
