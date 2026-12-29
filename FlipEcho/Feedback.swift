import AVFoundation
import UIKit
import CoreHaptics

final class Feedback {
    enum Cue:CaseIterable { case flip, hit, miss, clear }
    let supportsHaptics:Bool
    private var players:[Cue:AVAudioPlayer] = [:]
    private let haptics = UIImpactFeedbackGenerator(style:.light)

    init(supportsHaptics:Bool = CHHapticEngine.capabilitiesForHardware().supportsHaptics) {
        self.supportsHaptics = supportsHaptics
        for cue in Cue.allCases {
            let player = try? AVAudioPlayer(data:Self.effect(cue))
            players[cue] = player
        }
    }
    func play(_ cue:Cue, _ prefs:Preferences) {
        if prefs.sound, let p = players[cue] {
            let session = AVAudioSession.sharedInstance()
            if session.category != .ambient { try? session.setCategory(.ambient) }
            p.currentTime = 0
            p.play()
        }
        if prefs.vibration && supportsHaptics {
            haptics.impactOccurred(intensity:cue == .flip ? 0.45 : 1)
        }
    }

    // Short, nonmusical UI transients, generated once. Ambient respects the silent switch.
    private static func effect(_ cue:Cue) -> Data {
        let length:Double
        let base:Double
        let slope:Double
        switch cue {
        case .flip: (length,base,slope) = (0.065,600,-2200)
        case .hit: (length,base,slope) = (0.18,720,1550)
        case .miss: (length,base,slope) = (0.21,255,-340)
        case .clear: (length,base,slope) = (0.38,680,1300)
        }
        var wav = Data()
        func tag(_ text:String) { wav.append(contentsOf:text.utf8) }
        func word<T:FixedWidthInteger>(_ x:T) {
            var le = x.littleEndian
            withUnsafeBytes(of:&le) { wav.append(contentsOf:$0) }
        }
        let n = Int(length*22050)
        tag("RIFF"); word(UInt32(36+2*n)); tag("WAVEfmt "); word(UInt32(16))
        word(UInt16(1)); word(UInt16(1)); word(UInt32(22050)); word(UInt32(44100))
        word(UInt16(2)); word(UInt16(16)); tag("data"); word(UInt32(n*2))
        for i in 0..<n {
            let t = Double(i)/22050
            let envelope = min(1,t*500)*pow(1-t/length,2)
            let phase = 2*Double.pi*t*(base+slope*t)
            let texture = cue == .flip ? Double.random(in:-0.85...0.85) : sin(phase*2.03)*0.22
            word(Int16((sin(phase)+texture)*envelope*5800))
        }
        return wav
    }
}
