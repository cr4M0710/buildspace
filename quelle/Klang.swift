// Dockwerk – Hintergrundklänge, auf dem Mac berechnet (keine Tondateien).
import AVFoundation
import SwiftUI

/// Rechnet im Ton-Thread. Werte von außen sind einzelne Float/Int-Zellen, ohne Sperren.
final class Rauschen: @unchecked Sendable {
    let art = UnsafeMutablePointer<Int>.allocate(capacity: 1), ziel = UnsafeMutablePointer<Float>.allocate(capacity: 1)
    private var laut: Float = 0, z: UInt32 = 0x9E3779B9, rosa = [Float](repeating: 0, count: 7), braun: Float = 0, tief: Float = 0, hoch: Float = 0, t: Float = 0, tropfen: Float = 0, ton: Float = 0, phase: Float = 0, knack: Float = 0
    init() { art.pointee = 0; ziel.pointee = 0 }
    private func w() -> Float { z ^= z << 13; z ^= z >> 17; z ^= z << 5; return Float(z) / 2147483648 - 1 }
    func naechster(_ rate: Float) -> Float {
        laut += (ziel.pointee - laut) * (4 / rate); if laut < 0.00002 && ziel.pointee == 0 { return 0 }
        let x = w(); t += 1 / rate; if t > 628.3185 { t -= 628.3185 }
        rosa[0] = 0.99886 * rosa[0] + x * 0.0555179; rosa[1] = 0.99332 * rosa[1] + x * 0.0750759; rosa[2] = 0.969 * rosa[2] + x * 0.153852; rosa[3] = 0.8665 * rosa[3] + x * 0.3104856; rosa[4] = 0.55 * rosa[4] + x * 0.5329522; rosa[5] = -0.7616 * rosa[5] - x * 0.016898
        let p = (rosa[0] + rosa[1] + rosa[2] + rosa[3] + rosa[4] + rosa[5] + rosa[6] + x * 0.5362) * 0.11; rosa[6] = x * 0.115926
        braun = (braun + 0.02 * x) / 1.02; let b = braun * 3.4
        var a: Float
        switch art.pointee {
        case 1: hoch += (p - hoch) * 0.06; if w() > 0.99965 { tropfen = 0.5 + 0.5 * abs(w()); ton = 1800 + 2600 * abs(w()) }; phase += ton * 6.2831853 / rate; if phase > 6.2831853 { phase -= 6.2831853 }; tropfen *= 0.9965; a = (p - hoch) * 1.1 + sin(phase) * tropfen * 0.05 + b * 0.12
        case 2: let s = 0.5 + 0.5 * sin(t * 0.55), s2 = 0.5 + 0.5 * sin(t * 0.36 + 1.3); tief += (p - tief) * (0.03 + 0.25 * s * s); a = tief * (0.35 + 1.5 * s * s * s) + b * (0.35 + 0.45 * s2)
        case 3: if w() > 0.99985 { knack = 0.4 + 0.6 * abs(w()) }; knack *= 0.988; a = b * (0.55 + 0.15 * sin(t * 1.7) * sin(t * 0.63)) + x * knack * 0.45
        case 4: a = p * 1.2
        default: a = b
        }
        return max(-0.95, min(0.95, a * laut))
    }
}
let KLAENGE: [(name: String, symbol: String, farbe: UInt32)] = [("Braunes Rauschen", "waveform", 0x9A6B4B), ("Regen", "cloud.rain.fill", 0x4F87B8), ("Meer", "water.waves", 0x1F8A8C), ("Kamin", "flame.fill", 0xD0622F), ("Rosa Rauschen", "wind", 0xA9779B)]
@MainActor final class Klang: ObservableObject {
    static let s = Klang()
    @Published var laeuft = false
    @Published var art = 1 { didSet { r.art.pointee = art; Speicher.s.defaults.set(art, forKey: "klang") } }
    @Published var laut = 0.5 { didSet { if laeuft { r.ziel.pointee = Float(laut * laut) }; Speicher.s.defaults.set(laut, forKey: "klangLaut") } }
    private let r = Rauschen(); private var m: AVAudioEngine?, stopp: DispatchWorkItem?
    func start() { let d = Speicher.s.defaults; if d.object(forKey: "klang") != nil { art = min(max(d.integer(forKey: "klang"), 0), KLAENGE.count - 1); laut = d.double(forKey: "klangLaut") }; r.art.pointee = art }
    func umschalten() { laeuft ? aus() : an() }
    func an() {
        stopp?.cancel()
        if m == nil {
            let e = AVAudioEngine(), rate = e.outputNode.outputFormat(forBus: 0).sampleRate; guard rate > 0, let f = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2) else { return }
            let r = self.r, q = AVAudioSourceNode(format: f) { _, _, n, l in
                let b = UnsafeMutableAudioBufferListPointer(l)
                for i in 0..<Int(n) { let x = r.naechster(Float(rate)); for c in b { c.mData?.assumingMemoryBound(to: Float.self)[i] = x } }
                return noErr }
            e.attach(q); e.connect(q, to: e.mainMixerNode, format: f); m = e
            NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: e, queue: .main) { _ in MainActor.assumeIsolated { let k = Klang.s; k.m?.stop(); k.m = nil; if k.laeuft { k.an() } } }   // Kopfhörer rein oder raus
        }
        if m?.isRunning == false { guard (try? m?.start()) != nil else { return } }
        r.ziel.pointee = Float(laut * laut); laeuft = true
    }
    func aus() { r.ziel.pointee = 0; laeuft = false; let w = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.m?.pause() } }; stopp = w; DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: w) }
}
