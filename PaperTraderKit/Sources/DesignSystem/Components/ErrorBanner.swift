//
//  ErrorBanner.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Inline, non-blocking error with an optional retry action.
//

import SwiftUI

public struct ErrorBanner: View {

    private let message: String
    private let retry: (() -> Void)?

    public init(message: String, retry: (() -> Void)? = nil) {
        self.message = message
        self.retry = retry
    }

    public var body: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.footnote)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let retry {
                Button(String(localized: "error_retry", bundle: .module), action: retry)
                    .font(.footnote.weight(.semibold))
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
        .padding(Spacing.md)
        .background(Color.groupedCard, in: RoundedRectangle(cornerRadius: Radius.groupedCard))
        .accessibilityElement(children: .combine)
    }
}

#Preview("With and without retry") {
    VStack(spacing: Spacing.md) {
        ErrorBanner(message: "Connection lost. Reconnecting…")
        ErrorBanner(message: "Could not load chart data.", retry: {})
    }
    .padding()
}
