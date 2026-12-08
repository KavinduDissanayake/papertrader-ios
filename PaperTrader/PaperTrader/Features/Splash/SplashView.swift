//
//  SplashView.swift
//  PaperTrader
//
//  Continues LaunchScreen.storyboard (a launch screen cannot animate): it starts with the
//  same logo, size and centre, so the hand-off is invisible, then zooms through to the app.
//

import SwiftUI

struct SplashView: View {
    var onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = Phase.resting

    /// Must match the 200 pt image view in LaunchScreen.storyboard.
    private let logoSize: CGFloat = 200

    private enum Phase { case resting, gathering, leaving }

    var body: some View {
        ZStack {
            Color(.launchBackground)
            Image(.launchLogo)
                .resizable()
                .scaledToFit()
                .frame(width: logoSize, height: logoSize)
                .scaleEffect(scale)
        }
        .ignoresSafeArea()
        .opacity(phase == .leaving ? 0 : 1)
        .accessibilityHidden(true)
        .task { await play() }
    }

    private var scale: CGFloat {
        if reduceMotion { return 1 }
        switch phase {
        case .resting: return 1
        case .gathering: return 0.86
        case .leaving: return 6
        }
    }

    private func play() async {
        try? await Task.sleep(for: .seconds(0.15))   // let the first frame match the launch screen
        if !reduceMotion {
            withAnimation(.spring(duration: 0.35, bounce: 0.3)) { phase = .gathering }
            try? await Task.sleep(for: .seconds(0.3))
        }
        withAnimation(.easeIn(duration: 0.4)) { phase = .leaving }
        try? await Task.sleep(for: .seconds(0.4))
        onFinished()
    }
}

#Preview {
    SplashView {}
}
