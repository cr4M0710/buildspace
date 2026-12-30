// Randnotiz – Diktat auf dem Gerät und Kurzbefehle.
import AppKit
import Speech
import AVFoundation
import Carbon.HIToolbox

@MainActor final class Diktat: ObservableObject {
    static let s = Diktat()
    @Published var laeuft = false
    @Published var pegel: CGFloat = 0
    @Published var fehler: String?
    private let motor = AVAudioEngine()
    private var anfrage: SFSpeechAudioBufferRecognitionRequest?, aufgabe: SFSpeechRecognitionTask?
    private var schrift = Mitschrift(), bereich = NSRange(), lauf = 0, gewollt = false
    private weak var feld: NotizText?

    func start(_ rand: Rand) {
        guard !laeuft, !gewollt else { return }
        gewollt = true; fehler = nil; lauf += 1
        let l = lauf
        SFSpeechRecognizer.requestAuthorization { st in
            AVCaptureDevice.requestAccess(for: .audio) { mik in
                DispatchQueue.main.async { MainActor.assumeIsolated {
                    guard self.gewollt, self.lauf == l else { return }
                    guard st == .authorized, mik else { self.scheitern("Diktat braucht Mikrofon und Spracherkennung. Erlaube beides unter Systemeinstellungen › Datenschutz & Sicherheit."); return }
                    self.beginne(rand, l)
                } }
            }
        }
    }
    private func scheitern(_ t: String) { fehler = t; gewollt = false; laeuft = false; pegel = 0 }
    private func beginne(_ rand: Rand, _ l: Int) {
        guard let feld = rand.editor, let r = SFSpeechRecognizer(locale: Locale(identifier: rand.ablage.e.sprache)), r.isAvailable else { return scheitern("Die Spracherkennung ist gerade nicht verfügbar.") }
        // Nur auf dem Mac erkennen. Fehlt das Sprachpaket, wird nichts an Apple geschickt.
        guard r.supportsOnDeviceRecognition else { return scheitern("Das Sprachpaket fehlt noch. Schalte unter Systemeinstellungen › Tastatur das Diktat für diese Sprache ein; der Mac lädt es dann.") }
        let a = SFSpeechAudioBufferRecognitionRequest()
        a.requiresOnDeviceRecognition = true; a.shouldReportPartialResults = true; a.addsPunctuation = true
        let ein = motor.inputNode, f = ein.outputFormat(forBus: 0)
        guard f.sampleRate > 0, f.channelCount > 0 else { return scheitern("Es ist kein Mikrofon angeschlossen.") }
        self.feld = feld; schrift = Mitschrift(); anfrage = a
        let w = feld.selectedRange()
        let vor = w.location > 0 ? (feld.string as NSString).character(at: w.location - 1) : 32
        if ![32, 10, 9].contains(vor) { feld.ersetze(w, " "); bereich = NSRange(location: w.location + 1, length: 0) } else { bereich = w }
        Self.zapfe(ein, f, a) { p in DispatchQueue.main.async { MainActor.assumeIsolated { self.pegel = p } } }
        aufgabe = r.recognitionTask(with: a) { erg, err in
            let t = erg?.bestTranscription.formattedString, ende = erg?.isFinal ?? false
            DispatchQueue.main.async { MainActor.assumeIsolated {
                guard self.lauf == l else { return }
                if let t, !t.isEmpty { self.schreibe(self.schrift.neu(t)) }
                if ende || err != nil { self.ganzAus() }
            } }
        }
        motor.prepare()
        do { try motor.start(); laeuft = true } catch { ganzAus(); scheitern("Das Mikrofon ließ sich nicht starten.") }
    }
    /// Außerhalb des Hauptstrangs, weil der Ton auf einem eigenen Strang ankommt.
    nonisolated private static func zapfe(_ n: AVAudioInputNode, _ f: AVAudioFormat, _ a: SFSpeechAudioBufferRecognitionRequest, _ pegel: @escaping (CGFloat) -> Void) {
        n.removeTap(onBus: 0)
        n.installTap(onBus: 0, bufferSize: 2048, format: f) { b, _ in
            a.append(b)
            guard let d = b.floatChannelData?[0], b.frameLength > 0 else { return }
            var s: Float = 0; for i in 0..<Int(b.frameLength) { s += d[i] * d[i] }
            pegel(CGFloat(min(1, (s / Float(b.frameLength)).squareRoot() * 9)))
        }
    }
    private func schreibe(_ t: String) {
        guard let f = feld, NSMaxRange(bereich) <= (f.string as NSString).length else { return }
        if f.ersetze(bereich, t) { bereich.length = t.utf16.count; f.setSelectedRange(NSRange(location: NSMaxRange(bereich), length: 0)); f.scrollRangeToVisible(f.selectedRange()) }
    }
    func stopp() {
        gewollt = false
        guard laeuft else { return }
        laeuft = false; pegel = 0
        motor.stop(); motor.inputNode.removeTap(onBus: 0)
        anfrage?.endAudio()             // das letzte Wort kommt noch nach
        let l = lauf
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { MainActor.assumeIsolated { if self.lauf == l { self.ganzAus() } } }
    }
    private func ganzAus() {
        if motor.isRunning { motor.stop(); motor.inputNode.removeTap(onBus: 0) }
        aufgabe?.cancel(); aufgabe = nil; anfrage = nil; laeuft = false; gewollt = false; pegel = 0; lauf += 1
    }
}

@MainActor final class Tasten {
    static let s = Tasten()
    private var refs: [EventHotKeyRef?] = [], tun: [UInt32: (Bool) -> Void] = [:], eingerichtet = false
    private(set) var belegt = Set<String>()     // Kurzbefehle, die macOS nicht hergibt

    func setze(_ l: [(name: String, k: Kuerzel, tu: (Bool) -> Void)]) {
        if !eingerichtet {
            eingerichtet = true
            var t = [EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)), EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased))]
            InstallEventHandler(GetApplicationEventTarget(), { _, e, _ in
                var id = EventHotKeyID()
                GetEventParameter(e, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
                let runter = GetEventKind(e) == UInt32(kEventHotKeyPressed), nr = id.id
                MainActor.assumeIsolated { Tasten.s.tun[nr]?(runter) }
                return noErr
            }, 2, &t, nil, nil)
        }
        for r in refs { if let r { UnregisterEventHotKey(r) } }
        refs = []; tun = [:]; belegt = []
        for (i, x) in l.enumerated() where x.k.code != UInt32.max {
            var r: EventHotKeyRef?
            let st = RegisterEventHotKey(x.k.code, x.k.mods, EventHotKeyID(signature: OSType(0x524E_4F54), id: UInt32(i + 1)), GetApplicationEventTarget(), 0, &r)
            if st == noErr { refs.append(r); tun[UInt32(i + 1)] = x.tu } else { belegt.insert(x.name) }
        }
    }
    static func text(_ k: Kuerzel) -> String {
        if k.code == UInt32.max { return "–" }
        var s = ""
        if k.mods & UInt32(controlKey) != 0 { s += "⌃" }; if k.mods & UInt32(optionKey) != 0 { s += "⌥" }; if k.mods & UInt32(shiftKey) != 0 { s += "⇧" }; if k.mods & UInt32(cmdKey) != 0 { s += "⌘" }
        let fest: [UInt32: String] = [49: "Leertaste", 36: "↩", 48: "⇥", 51: "⌫", 123: "←", 124: "→", 125: "↓", 126: "↑", 122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12"]
        if let f = fest[k.code] { return s + f }
        guard let q = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(), let p = TISGetInputSourceProperty(q, kTISPropertyUnicodeKeyLayoutData) else { return s + "\(k.code)" }
        let d = Unmanaged<CFData>.fromOpaque(p).takeUnretainedValue() as Data
        var tot: UInt32 = 0, n = 0, c = [UniChar](repeating: 0, count: 4)
        d.withUnsafeBytes { b in _ = UCKeyTranslate(b.bindMemory(to: UCKeyboardLayout.self).baseAddress!, UInt16(k.code), UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit), &tot, 4, &n, &c) }
        return s + String(utf16CodeUnits: c, count: n).uppercased()
    }
}
