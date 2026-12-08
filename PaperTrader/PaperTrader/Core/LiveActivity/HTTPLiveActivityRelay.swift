//
//  HTTPLiveActivityRelay.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Talks to the relay Worker: `POST /activities` to register or update,
//  `DELETE /activities/{installID}` when the activity ends.
//

import Foundation

struct HTTPLiveActivityRelay: LiveActivityRelaying {

    struct BadStatus: Error { let code: Int }

    let baseURL: URL
    var session: URLSession = .shared

    func register(_ registration: LiveActivityRegistration) async throws {
        var request = URLRequest(url: baseURL.appending(path: "activities"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(registration)
        try await send(request)
    }

    func end(installID: String) async throws {
        var request = URLRequest(url: baseURL.appending(path: "activities").appending(path: installID))
        request.httpMethod = "DELETE"
        try await send(request)
    }

    private func send(_ request: URLRequest) async throws {
        let (_, response) = try await session.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw BadStatus(code: code) }
    }
}
