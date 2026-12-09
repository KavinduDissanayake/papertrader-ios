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

    private var player: AVAudioPlayer?

    func start() {
        guard player == nil else { return }
        do {
            // Mixes with other audio, so the user's music keeps playing.
            try AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
            try AVAudioSession.sharedInstance().setActive(true)
            let player = try AVAudioPlayer(data: Self.silentWAV)
            player.numberOfLoops = -1
            player.play()
            self.player = player
        } catch {
            Log.error("Keep-alive audio failed to start: \(error.localizedDescription)", category: "LiveActivity")
        }
    }

    func stop() {
        guard let player else { return }
        player.stop()
        self.player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// One second of silence: 8 kHz, mono, 16-bit PCM WAV, built in memory.
    private static var silentWAV: Data {
        let sampleRate: UInt32 = 8000
        let dataSize = sampleRate * 2
        func bytes<T: FixedWidthInteger>(_ value: T) -> Data { withUnsafeBytes(of: value.littleEndian) { Data($0) } }
        var wav = Data("RIFF".utf8) + bytes(36 + dataSize) + Data("WAVEfmt ".utf8)
        wav += bytes(UInt32(16)) + bytes(UInt16(1)) + bytes(UInt16(1))            // fmt size, PCM, mono
        wav += bytes(sampleRate) + bytes(sampleRate * 2) + bytes(UInt16(2)) + bytes(UInt16(16))
        wav += Data("data".utf8) + bytes(dataSize) + Data(count: Int(dataSize))
        return wav
    }
}
