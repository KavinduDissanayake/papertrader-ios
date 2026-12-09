//
//  AlamofireHTTPClient.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Production `HTTPClient` backed by Alamofire.
//
//  Design note (SOLID)
//  -------------------
//  • D — repositories depend on the `HTTPClient` protocol, not on Alamofire.
//  • L — `MockHTTPClient` (tests) and this type are interchangeable.
//  • S — this type only sends requests and maps errors; decoding lives in DTOs.
//  Alamofire types (`Session`, `AFError`) never leave this file: every failure
//  is translated into our own `HTTPError`.
//
//  One `Session` is created by AppContainer and injected — no `AF` singleton.
//

import Foundation
import Alamofire
import Utils

public struct AlamofireHTTPClient: HTTPClient, @unchecked Sendable {
    // `@unchecked`: Alamofire's `Session` is internally thread-safe (it serialises
    // work on its own queues), and this struct never mutates it.

    private let session: Session

    public init(session: Session = AlamofireHTTPClient.makeDefaultSession()) {
        self.session = session
    }

    /// Ephemeral config (no cookies / disk cache needed for market data) with
    /// short timeouts. We fail fast and let our own retry logic decide.
    public static func makeDefaultSession(configuration: URLSessionConfiguration = .ephemeral) -> Session {
        configuration.timeoutIntervalForRequest = 10
        configuration.timeoutIntervalForResource = 20
        configuration.waitsForConnectivity = false
        // Request/response logging in debug builds; release builds get no monitor at all.
        return Session(configuration: configuration, eventMonitors: Log.isEnabled ? [NetworkLogger()] : [])
    }

    public func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let response = await session
            .request(request)
            .serializingData(emptyResponseCodes: [200, 204, 205])
            .response

        if let error = response.error {
            throw Self.map(error)
        }
        guard let http = response.response, let data = response.data else {
            throw HTTPError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw HTTPError.status(http.statusCode, retryAfter: Self.retryAfter(from: http))
        }
        return (data, http)
    }

    // MARK: - Error mapping

    /// Translates Alamofire / URLSession failures into our transport errors.
    static func map(_ error: AFError) -> HTTPError {
        if error.isExplicitlyCancelledError { return .cancelled }
        if let urlError = error.underlyingError as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return .offline
            case .timedOut:
                return .timedOut
            case .cancelled:
                return .cancelled
            default:
                return .transport(urlError.localizedDescription)
            }
        }
        return .transport(error.localizedDescription)
    }

    /// Parses `Retry-After` (seconds) when the exchange rate-limits us (429 / 418).
    static func retryAfter(from response: HTTPURLResponse) -> TimeInterval? {
        response.value(forHTTPHeaderField: "Retry-After").flatMap(TimeInterval.init)
    }
}
