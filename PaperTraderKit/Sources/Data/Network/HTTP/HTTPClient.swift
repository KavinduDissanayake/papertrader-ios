//
//  HTTPClient.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Design note:
//  The app talks to the network through this one protocol. Alamofire
//  implements it in production (`AlamofireHTTPClient`); tests inject
//  `MockHTTPClient`. Nothing outside this folder imports Alamofire, so it
//  could be swapped for plain URLSession by changing one line in AppContainer. There is no
//  `.shared` singleton — AppContainer creates one instance and injects it,
//  which keeps Dependency Inversion intact and tests hermetic.
//

import Foundation

/// Minimal HTTP abstraction: send a request, get bytes + response.
public protocol HTTPClient: Sendable {
    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

/// Transport-level failures, mapped to `MarketError` by repositories.
public enum HTTPError: Error, Equatable, Sendable {
    case invalidResponse
    case status(Int, retryAfter: TimeInterval?)
    case offline
    case timedOut
    case cancelled
    case transport(String)
}
