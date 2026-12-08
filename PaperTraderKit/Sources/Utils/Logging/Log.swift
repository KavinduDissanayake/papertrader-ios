//
//  Log.swift
//  Utils
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  One logging call for the whole app and package, instead of `print`.
//  Debug builds: each line goes to the unified log with an emoji per level;
//  Xcode's console also tints warnings yellow and errors red.
//  Release builds: every call compiles to nothing and its message is never
//  built, so App Store builds log nothing at all.
//

import Foundation
import OSLog

public enum Log {

    public enum Level: Sendable, CaseIterable {
        case debug, info, network, success, warning, error

        public var emoji: String {
            switch self {
            case .debug:   "🐛"
            case .info:    "ℹ️"
            case .network: "🌐"
            case .success: "✅"
            case .warning: "⚠️"
            case .error:   "❌"
            }
        }

        /// Xcode's console tints `.error` yellow and `.fault` red, which gives warnings and errors their colour.
        var osLogType: OSLogType {
            switch self {
            case .debug, .network: .debug
            case .info, .success:  .info
            case .warning:         .error
            case .error:           .fault
            }
        }
    }

    /// True in debug builds only: release builds compile every log call away.
    public static var isEnabled: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    public static func debug(_ message: @autoclosure () -> String, category: String = "App") {
        write(.debug, message, category)
    }

    public static func info(_ message: @autoclosure () -> String, category: String = "App") {
        write(.info, message, category)
    }

    public static func network(_ message: @autoclosure () -> String, category: String = "Network") {
        write(.network, message, category)
    }

    public static func success(_ message: @autoclosure () -> String, category: String = "App") {
        write(.success, message, category)
    }

    public static func warning(_ message: @autoclosure () -> String, category: String = "App") {
        write(.warning, message, category)
    }

    public static func error(_ message: @autoclosure () -> String, category: String = "App") {
        write(.error, message, category)
    }

    public static func write(_ level: Level, _ message: () -> String, _ category: String) {
        #if DEBUG
        let logger = Logger(subsystem: subsystem, category: category)
        let parts = chunks(message())
        for (index, part) in parts.enumerated() {
            let marker = parts.count > 1 ? " [\(index + 1)/\(parts.count)]" : ""
            logger.log(level: level.osLogType, "\(level.emoji)\(marker) \(part, privacy: .public)")
        }
        #endif
    }

    /// The unified log cuts a message at about 1 KB, so long ones (a response body) go out in line-aligned pieces.
    static func chunks(_ text: String, limit: Int = 900) -> [String] {
        var parts: [String] = []
        var current = ""
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            for piece in stride(from: 0, to: max(line.count, 1), by: limit).map({ line.dropFirst($0).prefix(limit) }) {
                if !current.isEmpty, current.count + piece.count + 1 > limit {
                    parts.append(current)
                    current = ""
                }
                current += current.isEmpty ? String(piece) : "\n" + piece
            }
        }
        parts.append(current)
        return parts
    }

    private static let subsystem = Bundle.main.bundleIdentifier ?? "PaperTrader"
}
