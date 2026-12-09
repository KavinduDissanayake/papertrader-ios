//
//  NetworkLogger.swift
//  Data
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Alamofire event monitor: logs every request and its response (status,
//  time, headers, body) through `Log`. Attached in debug builds only.
//

import Foundation
import Alamofire
import Utils

final class NetworkLogger: EventMonitor, @unchecked Sendable {
    // `@unchecked`: the only stored property is an immutable serial queue.

    let queue = DispatchQueue(label: "PaperTraderKit.NetworkLogger")

    func request(_ request: Request, didCreateURLRequest urlRequest: URLRequest) {
        Log.network(NetworkLogFormatter.request(urlRequest))
    }

    func request<Value>(_ request: DataRequest, didParseResponse response: DataResponse<Value, AFError>) {
        let text = NetworkLogFormatter.response(to: response.request, response: response.response, data: response.data,
                                                error: response.error, duration: response.metrics?.taskInterval.duration)
        if NetworkLogFormatter.isFailure(response.response, error: response.error) {
            Log.error(text, category: "Network")
        } else {
            Log.network(text)
        }
    }
}
