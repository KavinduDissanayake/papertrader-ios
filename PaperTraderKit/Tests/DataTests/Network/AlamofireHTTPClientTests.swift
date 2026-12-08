//
//  AlamofireHTTPClientTests.swift
//  DataTests
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Runs the real Alamofire client against a stub URLProtocol, so the status
//  and error mapping is tested end-to-end without touching the network.
//

import Foundation
import Testing
@testable import Data

/// Intercepts every request made by a session configured with it.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            guard let handler = Self.handler else { throw URLError(.unknown) }
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
    override func stopLoading() {}
}

@Suite("AlamofireHTTPClient", .serialized)
struct AlamofireHTTPClientTests {

    let url = URL(string: "https://api.binance.com/api/v3/ping")!

    func makeClient() -> AlamofireHTTPClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return AlamofireHTTPClient(session: AlamofireHTTPClient.makeDefaultSession(configuration: config))
    }

    func respond(status: Int, body: String = "{}", headers: [String: String]? = nil) {
        StubURLProtocol.handler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: headers)!, Data(body.utf8))
        }
    }

    @Test("2xx returns body and response")
    func success() async throws {
        respond(status: 200, body: #"{"ok":true}"#)
        let (data, response) = try await makeClient().data(for: URLRequest(url: url))
        #expect(String(bytes: data, encoding: .utf8) == #"{"ok":true}"#)
        #expect(response.statusCode == 200)
    }

    @Test("429 maps to status with Retry-After")
    func rateLimited() async {
        respond(status: 429, headers: ["Retry-After": "7"])
        await #expect(throws: HTTPError.status(429, retryAfter: 7)) {
            try await makeClient().data(for: URLRequest(url: self.url))
        }
    }

    @Test("451 geo-block maps to status without Retry-After")
    func geoBlocked() async {
        respond(status: 451)
        await #expect(throws: HTTPError.status(451, retryAfter: nil)) {
            try await makeClient().data(for: URLRequest(url: self.url))
        }
    }

    @Test("no internet maps to .offline")
    func offline() async {
        StubURLProtocol.handler = { _ in throw URLError(.notConnectedToInternet) }
        await #expect(throws: HTTPError.offline) {
            try await makeClient().data(for: URLRequest(url: self.url))
        }
    }

    @Test("timeout maps to .timedOut")
    func timeout() async {
        StubURLProtocol.handler = { _ in throw URLError(.timedOut) }
        await #expect(throws: HTTPError.timedOut) {
            try await makeClient().data(for: URLRequest(url: self.url))
        }
    }
}
