//
//  BannerCenter.swift
//  DesignSystem
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Shows one `Banner` at a time at the top of the screen. Put one instance in
//  the environment, attach `.bannerHost(center)` to the root view, and call
//  `show(...)` from any screen. Banners auto-dismiss, can be swiped up, and are
//  announced to VoiceOver.
//

import SwiftUI

@MainActor
@Observable
public final class BannerCenter {

    public struct Item: Identifiable, Equatable {
        public let id = UUID()
        public let style: Banner.Style
        public let title: String
        public let message: String?
    }

    /// Long enough to read a title and one line of message.
    public static let displayDuration: Duration = .seconds(3)

    public private(set) var current: Item?
    @ObservationIgnored private var dismissTask: Task<Void, Never>?

    public init() {}

    /// Replaces any banner on screen and restarts the auto-dismiss timer.
    public func show(_ style: Banner.Style, title: String, message: String? = nil) {
        current = Item(style: style, title: title, message: message)
        AccessibilityNotification.Announcement(message.map { "\(title). \($0)" } ?? title).post()
        dismissTask?.cancel()
        dismissTask = Task { [weak self] in
            try? await Task.sleep(for: Self.displayDuration)
            guard !Task.isCancelled else { return }
            self?.dismiss()
        }
    }

    public func dismiss() {
        dismissTask?.cancel()
        current = nil
    }
}

struct BannerHost: ViewModifier {
    let center: BannerCenter
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragOffset: CGFloat = 0
    /// Upward drag needed to dismiss.
    private let dismissDistance: CGFloat = 30

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            ZStack {
                if let item = center.current {
                    Banner(style: item.style, title: item.title, message: item.message)
                        .padding(.horizontal, Spacing.md)
                        .offset(y: dragOffset)
                        .gesture(swipeUp)
                        // On iPad the banner sits over the top tab bar, so a tap must clear it at once.
                        .onTapGesture { center.dismiss() }
                        .accessibilityAction(.escape) { center.dismiss() }
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                        .id(item.id)
                }
            }
            .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.4, bounce: 0.2),
                       value: center.current)
        }
    }

    private var swipeUp: some Gesture {
        DragGesture()
            .onChanged { dragOffset = min(0, $0.translation.height) }
            .onEnded { value in
                if value.translation.height < -dismissDistance { center.dismiss() }
                withAnimation(.spring(duration: 0.3)) { dragOffset = 0 }
            }
    }
}

public extension View {
    /// Overlays the banners posted to `center` at the top of this view.
    func bannerHost(_ center: BannerCenter) -> some View {
        modifier(BannerHost(center: center))
    }
}

#Preview {
    @Previewable @State var center = BannerCenter()
    Button { center.show(.success, title: "Bought 0.0123 BTC") } label: { Text(verbatim: "Show banner") }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .bannerHost(center)
}
