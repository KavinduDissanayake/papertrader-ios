//
//  EmptyStateView.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Friendly placeholder for empty lists (no trades yet, etc.).
//

import SwiftUI

public struct EmptyStateView: View {

    private let title: String
    private let message: String
    private let systemImage: String

    public init(title: String, message: String, systemImage: String) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
    }

    public var body: some View {
        ContentUnavailableView(title, systemImage: systemImage, description: Text(message))
    }
}

#Preview {
    EmptyStateView(title: "No trades yet",
                   message: "Your buy and sell orders will appear here.",
                   systemImage: "list.bullet.rectangle")
}
