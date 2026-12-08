//
//  BackgroundKeepAlive.swift
//  PaperTrader
//
//  Created by Kavindu Dissanayake on 2026-12-08.
//
//  Demo only: plays silence so iOS does not suspend the app while the Live Activity is on,
//  which lets the price keep updating on the Lock Screen without a backend.
//  shortcut: App Review rejects silent audio used to stay awake, switch to ActivityKit push before shipping.
//

import AVFoundation
import Utils

@MainActor
final class BackgroundKeepAlive {

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var isRunning = false

    func start() {
        guard !isRunning else { return }
        do {
            // Mixes with other audio, so the user's music keeps playing.
            try AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
            try AVAudioSession.sharedInstance().setActive(true)
            let format = engine.outputNode.inputFormat(forBus: 0)
            guard let silence = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(format.sampleRate)) else { return }
            silence.frameLength = silence.frameCapacity   // one second of zeros, looped
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            try engine.start()
            player.scheduleBuffer(silence, at: nil, options: .loops)
            player.play()
            isRunning = true
        } catch {
            Log.error("Keep-alive audio failed to start: \(error.localizedDescription)", category: "LiveActivity")
        }
    }

    func stop() {
        guard isRunning else { return }
        player.stop()
        engine.stop()
        engine.detach(player)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        isRunning = false
    }
}
