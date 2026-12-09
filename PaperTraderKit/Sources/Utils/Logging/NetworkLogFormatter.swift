//
//  NetworkLogFormatter.swift
//  Utils
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Turns a request or response into a readable log block: method, URL,
//  status, time, headers and a pretty-printed body. Secrets in headers are
//  masked and long bodies are cut, so a log never leaks a key or floods the console.
//

import Foundation

public enum NetworkLogFormatter {

    /// Headers whose values are never written, even in debug builds.
    static let sensitiveHeaders: Set<String> = ["authorization", "cookie", "set-cookie", "x-mbx-apikey", "proxy-authorization"]
    /// Large enough for a JSON error, small enough that 500 candles do not flood the console.
    static let bodyLimit = 2_000

    public static func request(_ request: URLRequest) -> String {
        var lines = ["➡️ \(request.httpMethod ?? "GET") \(request.url?.absoluteString ?? "?")"]
        lines += headers(request.allHTTPHeaderFields ?? [:])
        if let body = body(request.httpBody) { lines.append("Body: \(body)") }
        return lines.joined(separator: "\n")
    }

    public static func response(to request: URLRequest?, response: HTTPURLResponse?, data: Data?,
                                error: (any Error)?, duration: TimeInterval?) -> String {
        let status = response.map { "\($0.statusCode)" } ?? "—"
        let method = request?.httpMethod ?? "GET"
        let url = request?.url?.absoluteString ?? response?.url?.absoluteString ?? "?"
        let time = duration.map { " (\(Int(($0 * 1_000).rounded())) ms)" } ?? ""
        var lines = ["⬅️ \(status) \(method) \(url)\(time)"]
        if let error { lines.append("Error: \(error.localizedDescription)") }
        let responseHeaders = (response?.allHeaderFields ?? [:]).reduce(into: [String: String]()) {
            $0["\($1.key)"] = "\($1.value)"
        }
        lines += headers(responseHeaders)
        if let body = body(data) { lines.append("Body: \(body)") }
        return lines.joined(separator: "\n")
    }

    /// True for statuses the log should show as failures.
    public static func isFailure(_ response: HTTPURLResponse?, error: (any Error)?) -> Bool {
        error != nil || (response.map { !(200..<300).contains($0.statusCode) } ?? true)
    }

    static func headers(_ fields: [String: String]) -> [String] {
        guard !fields.isEmpty else { return [] }
        return ["Headers:"] + fields.sorted { $0.key.lowercased() < $1.key.lowercased() }.map { key, value in
            "  \(key): \(sensitiveHeaders.contains(key.lowercased()) ? "••••" : value)"
        }
    }

    static func body(_ data: Data?) -> String? {
        guard let data, !data.isEmpty else { return nil }
        let text: String
        if let json = try? JSONSerialization.jsonObject(with: data),
           let pretty = try? JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys]) {
            text = String(bytes: pretty, encoding: .utf8) ?? ""
        } else {
            text = String(bytes: data, encoding: .utf8) ?? "<\(data.count) bytes>"
        }
        guard text.count > bodyLimit else { return text }
        return String(text.prefix(bodyLimit)) + "… (\(text.count - bodyLimit) more characters)"
    }
}
