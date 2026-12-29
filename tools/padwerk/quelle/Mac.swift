// Padwerk – Verbindung zum Mac: Trackpad lesen, Tasten beobachten, Tasten senden, Haptik.
import AppKit
import Carbon.HIToolbox
import CoreAudio
import AudioToolbox

// MARK: Trackpad (MultitouchSupport ist ein privates Apple-Framework, deshalb zur Laufzeit geladen)

private typealias MTRueckruf = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
private typealias MTListe = @convention(c) () -> Unmanaged<CFArray>?
private typealias MTAnmelden = @convention(c) (UnsafeMutableRawPointer, MTRueckruf) -> Void
private typealias MTStart = @convention(c) (UnsafeMutableRawPointer, Int32) -> Int32
private typealias MTStop = @convention(c) (UnsafeMutableRawPointer) -> Int32
private typealias MTGeraeteID = @convention(c) (UnsafeMutableRawPointer, UnsafeMutablePointer<UInt64>) -> Int32
private typealias MTMasse = @convention(c) (UnsafeMutableRawPointer, UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Int32
private typealias MTAktorNeu = @convention(c) (UInt64) -> Unmanaged<CFTypeRef>?
private typealias MTAktorAuf = @convention(c) (CFTypeRef) -> Int32
private typealias MTAktorTick = @convention(c) (CFTypeRef, Int32, UInt32, Float, Float) -> Int32

private let mtGriff = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_LAZY)
func hole<T>(_ griff: UnsafeMutableRawPointer?, _ name: String, _ typ: T.Type) -> T? {
    guard let griff, let s = dlsym(griff, name) else { return nil }
    return unsafeBitCast(s, to: typ)
}

final class Trackpad {
    static let geteilt = Trackpad()
    private struct Geraet { let zeiger: UnsafeMutableRawPointer, id: UInt64, verhaeltnis: Double }
    private var geraete: [Geraet] = []
    private var stand: [UInt: [Finger]] = [:]
    private var listen: [CFArray] = []       // Referenzen behalten, sonst greift der Rückruf ins Leere
    private var aktoren: [UInt64: CFTypeRef] = [:]
    private var zuletzt: UInt64 = 0
    var empfaenger: ([Finger], Double) -> Void = { _, _ in }
    var anzahl: Int { geraete.count }

    static var symboleDa: Bool {
        let namen: [String] = ["MTDeviceCreateList", "MTRegisterContactFrameCallback", "MTDeviceStart", "MTDeviceStop"]
        return mtGriff != nil && namen.allSatisfy { (n: String) in dlsym(mtGriff, n) != nil }
    }

    private static let rueckruf: MTRueckruf = { geraet, daten, anzahl, _, _ in
        guard let geraet else { return 0 }
        var finger: [Finger] = []
        if let daten, anzahl > 0 {
            for i in 0..<Int(anzahl) {
                let p = daten + i * 96      // Größe eines Kontakts
                let zustand = p.load(fromByteOffset: 20, as: Int32.self)
                guard zustand == 3 || zustand == 4 else { continue }   // liegt auf
                let nr = Int(p.load(fromByteOffset: 16, as: Int32.self))
                let x = Double(p.load(fromByteOffset: 32, as: Float.self))
                let y = Double(p.load(fromByteOffset: 36, as: Float.self))
                finger.append(Finger(id: nr, x: clamp(x, 0, 1), y: clamp(1 - y, 0, 1)))
            }
        }
        let schluessel = UInt(bitPattern: geraet)
        DispatchQueue.main.async { Trackpad.geteilt.neuesBild(schluessel, finger) }
        return 0
    }

    private func neuesBild(_ schluessel: UInt, _ finger: [Finger]) {
        guard let i = geraete.firstIndex(where: { UInt(bitPattern: $0.zeiger) == schluessel }) else { return }
        if finger.isEmpty && (stand[schluessel] ?? []).isEmpty { return }
        stand[schluessel] = finger.map { Finger(id: $0.id + i * 1000, x: $0.x, y: $0.y) }
        if !finger.isEmpty { zuletzt = geraete[i].id }
        empfaenger(stand.values.flatMap { $0 }, geraete[i].verhaeltnis)
    }

    func starten() {
        guard let neu = hole(mtGriff, "MTDeviceCreateList", MTListe.self),
              let anmelden = hole(mtGriff, "MTRegisterContactFrameCallback", MTAnmelden.self),
              let los = hole(mtGriff, "MTDeviceStart", MTStart.self),
              let liste = neu()?.takeRetainedValue() else { return }
        anhalten()
        listen.append(liste)
        if listen.count > 4 { listen.removeFirst() }
        for i in 0..<CFArrayGetCount(liste) {
            guard let roh = CFArrayGetValueAtIndex(liste, i) else { continue }
            let z = UnsafeMutableRawPointer(mutating: roh)
            var id: UInt64 = 0
            _ = hole(mtGriff, "MTDeviceGetDeviceID", MTGeraeteID.self)?(z, &id)
            var b: Int32 = 0, h: Int32 = 0
            _ = hole(mtGriff, "MTDeviceGetSensorSurfaceDimensions", MTMasse.self)?(z, &b, &h)
            let v = b > 0 && h > 0 ? Double(b) / Double(h) : 1.55
            if h > 0 && h < 3000 { continue }    // Touch Bar u. Ä. überspringen (Maße in 1/100 mm)
            geraete.append(Geraet(zeiger: z, id: id, verhaeltnis: clamp(v, 1, 2.2)))
            anmelden(z, Trackpad.rueckruf)
            _ = los(z, 0)
        }
    }

    func anhalten() {
        if let halt = hole(mtGriff, "MTDeviceStop", MTStop.self) { geraete.forEach { _ = halt($0.zeiger) } }
        geraete = []; stand = [:]
        empfaenger([], 1.55)
    }

    /// Neu angeschlossenes Magic Trackpad bemerken.
    func pruefen() {
        guard let neu = hole(mtGriff, "MTDeviceCreateList", MTListe.self), let l = neu()?.takeRetainedValue(),
              let gid = hole(mtGriff, "MTDeviceGetDeviceID", MTGeraeteID.self) else { return }
        var ids = Set<UInt64>()
        for i in 0..<CFArrayGetCount(l) {
            guard let r = CFArrayGetValueAtIndex(l, i) else { continue }
            var id: UInt64 = 0
            _ = gid(UnsafeMutableRawPointer(mutating: r), &id); ids.insert(id)
        }
        if ids != bekannt { bekannt = ids; starten() }
    }
    private var bekannt = Set<UInt64>()

    /// Leichtes Ticken im Trackpad.
    func ticken(_ staerke: Int, kraeftig: Bool = false) {
        let muster: Int32 = kraeftig ? 6 : [1: 3, 2: 4, 3: 6][staerke] ?? 4
        if let tick = hole(mtGriff, "MTActuatorActuate", MTAktorTick.self), let a = aktor(zuletzt),
           tick(a, muster, 0, 0, 0) == 0 { return }
        NSHapticFeedbackManager.defaultPerformer.perform(kraeftig ? .levelChange : .alignment, performanceTime: .now)
    }

    private func aktor(_ id: UInt64) -> CFTypeRef? {
        if let a = aktoren[id] { return a }
        guard id != 0, let neu = hole(mtGriff, "MTActuatorCreateFromDeviceID", MTAktorNeu.self),
              let auf = hole(mtGriff, "MTActuatorOpen", MTAktorAuf.self),
              let a = neu(id)?.takeRetainedValue(), auf(a) == 0 else { return nil }
        aktoren[id] = a
        return a
    }
}

// MARK: Tastatur – Zeichen passend zum eingestellten Layout (deutsch: Z und Y vertauscht)

enum Tastatur {
    private static var karte: [String: (CGKeyCode, Bool)] = [:]
    private static var layoutID = ""

    static func zeichen(_ code: CGKeyCode, umschalt: Bool = false) -> String? {
        guard let q = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let roh = TISGetInputSourceProperty(q, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let daten = Unmanaged<CFData>.fromOpaque(roh).takeUnretainedValue()
        guard let bytes = CFDataGetBytePtr(daten) else { return nil }
        return bytes.withMemoryRebound(to: UCKeyboardLayout.self, capacity: 1) { layout in
            var tot: UInt32 = 0, laenge = 0
            var puffer = [UniChar](repeating: 0, count: 4)
            let ok = UCKeyTranslate(layout, code, UInt16(kUCKeyActionDown), umschalt ? UInt32(shiftKey >> 8) : 0,
                                    UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask),
                                    &tot, 4, &laenge, &puffer)
            guard ok == noErr, laenge > 0 else { return nil }
            return String(utf16CodeUnits: puffer, count: laenge)
        }
    }

    static func taste(_ c: String) -> (CGKeyCode, Bool)? {
        let q = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue()
        var id = "?"
        if let q, let p = TISGetInputSourceProperty(q, kTISPropertyInputSourceID) {
            id = Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
        }
        if id != layoutID {
            layoutID = id; karte = [:]
            for um in [false, true] {
                for code in CGKeyCode(0)...50 where ![36, 48, 49].contains(code) {
                    if let z = zeichen(code, umschalt: um)?.lowercased(), karte[z] == nil { karte[z] = (code, um) }
                }
            }
        }
        return karte[c.lowercased()]
    }

    static let namen: [Int: String] = [36: "↩", 48: "⇥", 49: "Leertaste", 51: "⌫", 53: "esc", 117: "⌦",
        123: "←", 124: "→", 125: "↓", 126: "↑", 115: "↖", 119: "↘", 116: "⇞", 121: "⇟",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8",
        101: "F9", 109: "F10", 103: "F11", 111: "F12"]

    static func name(_ code: Int) -> String { namen[code] ?? zeichen(CGKeyCode(code))?.uppercased() ?? "Taste \(code)" }
}

// MARK: Tasten senden

enum Senden {
    static let marke: Int64 = 0x5041_4457   // „PADW“: eigene Ereignisse erkennen
    static let quelle: CGEventSource? = {
        let q = CGEventSource(stateID: .privateState)
        q?.userData = marke
        return q
    }()

    static func flaggen(_ m: [String]) -> CGEventFlags {
        var f: CGEventFlags = []
        if m.contains("cmd") { f.insert(.maskCommand) }
        if m.contains("shift") { f.insert(.maskShift) }
        if m.contains("alt") { f.insert(.maskAlternate) }
        if m.contains("ctrl") { f.insert(.maskControl) }
        if m.contains("fn") { f.insert(.maskSecondaryFn) }
        return f
    }

    static func taste(_ code: CGKeyCode, _ f: CGEventFlags = []) {
        var f = f
        if (123...126).contains(code) { f.insert(.maskSecondaryFn); f.insert(.maskNumericPad) }
        for unten in [true, false] {
            let e = CGEvent(keyboardEventSource: quelle, virtualKey: code, keyDown: unten)
            e?.flags = f
            e?.post(tap: .cghidEventTap)
        }
    }

    static func zeichen(_ c: String, _ m: [String]) {
        guard let (code, um) = Tastatur.taste(c) else { return }
        taste(code, flaggen(um ? m + ["shift"] : m))
    }

    static func sondertaste(_ code: CGKeyCode, unten: Bool, _ f: CGEventFlags) {
        let e = CGEvent(keyboardEventSource: quelle, virtualKey: code, keyDown: unten)
        e?.type = .flagsChanged
        e?.flags = f
        e?.post(tap: .cghidEventTap)
    }

    static func text(_ t: String) {
        let einheiten = Array(t.utf16)
        var i = 0
        while i < einheiten.count {
            var bis = min(i + 16, einheiten.count)
            if bis < einheiten.count, UTF16.isLeadSurrogate(einheiten[bis - 1]) { bis -= 1 }
            let teil = Array(einheiten[i..<bis])
            for unten in [true, false] {
                let e = CGEvent(keyboardEventSource: quelle, virtualKey: 0, keyDown: unten)
                e?.flags = []
                e?.keyboardSetUnicodeString(stringLength: teil.count, unicodeString: teil)
                e?.post(tap: .cghidEventTap)
            }
            i = bis
        }
    }

    /// Medien- und Helligkeitstasten der Tastatur
    static func medien(_ nr: Int32) {
        for zustand in [0xA, 0xB] {
            let e = NSEvent.otherEvent(with: .systemDefined, location: .zero,
                                       modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(zustand << 8)),
                                       timestamp: 0, windowNumber: 0, context: nil, subtype: 8,
                                       data1: Int((Int(nr) << 16) | (zustand << 8)), data2: -1)
            let c = e?.cgEvent
            c?.setIntegerValueField(.eventSourceUserData, value: marke)
            c?.post(tap: .cghidEventTap)
        }
    }

    static func scrollen(_ dy: Int32, _ dx: Int32 = 0) {
        let e = CGEvent(scrollWheelEvent2Source: quelle, units: .pixel, wheelCount: 2, wheel1: dy, wheel2: dx, wheel3: 0)
        e?.flags = []
        e?.post(tap: .cghidEventTap)
    }
}

// MARK: Lautstärke und Helligkeit

enum Ton {
    private static func geraet() -> AudioDeviceID? {
        var id = AudioDeviceID(0), g = UInt32(MemoryLayout<AudioDeviceID>.size)
        var a = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                           mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        let ok = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &g, &id)
        return ok == noErr && id != 0 ? id : nil
    }
    private static func adresse(_ s: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: s, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
    }
    static var wert: Double? {
        get {
            guard let d = geraet() else { return nil }
            var a = adresse(kAudioHardwareServiceDeviceProperty_VirtualMainVolume)
            var v = Float32(0), g = UInt32(MemoryLayout<Float32>.size), frei: DarwinBoolean = false
            guard AudioObjectHasProperty(d, &a), AudioObjectIsPropertySettable(d, &a, &frei) == noErr, frei.boolValue,
                  AudioObjectGetPropertyData(d, &a, 0, nil, &g, &v) == noErr else { return nil }
            return Double(v)
        }
        set {
            guard let d = geraet(), let n = newValue else { return }
            var a = adresse(kAudioHardwareServiceDeviceProperty_VirtualMainVolume)
            var v = Float32(clamp(n, 0, 1))
            AudioObjectSetPropertyData(d, &a, 0, nil, UInt32(MemoryLayout<Float32>.size), &v)
            if n > 0 {     // wer lauter schiebt, will etwas hören
                var m = adresse(kAudioDevicePropertyMute)
                var aus = UInt32(0)
                if AudioObjectHasProperty(d, &m) { AudioObjectSetPropertyData(d, &m, 0, nil, 4, &aus) }
            }
        }
    }
}

enum Helligkeit {
    private static let griff = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY)
    private typealias Lesen = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias Setzen = @convention(c) (CGDirectDisplayID, Float) -> Int32
    private static var bildschirm: CGDirectDisplayID {
        var ids = [CGDirectDisplayID](repeating: 0, count: 8), n: UInt32 = 0
        CGGetOnlineDisplayList(8, &ids, &n)
        return ids.prefix(Int(n)).first { CGDisplayIsBuiltin($0) != 0 } ?? CGMainDisplayID()
    }
    static var wert: Double? {
        get {
            var v: Float = 0
            guard let f = hole(griff, "DisplayServicesGetBrightness", Lesen.self), f(bildschirm, &v) == 0 else { return nil }
            return Double(v)
        }
        set {
            guard let n = newValue, let f = hole(griff, "DisplayServicesSetBrightness", Setzen.self) else { return }
            _ = f(bildschirm, Float(clamp(n, 0, 1)))
        }
    }
}

// MARK: Auslösetaste und Mauszeiger

final class Waechter {
    // Gerätebits der linken und rechten Sondertasten
    static let bits: [String: UInt64] = ["lctrl": 0x1, "lshift": 0x2, "rshift": 0x4, "lcmd": 0x8, "rcmd": 0x10,
                                         "lalt": 0x20, "ralt": 0x40, "rctrl": 0x2000, "fn": 0x80_0000]
    private var abgriff: CFMachPort?
    private var gehalten = false, unterdrueckt = false, geschluckt = false
    private var anker: CGPoint?
    private var letzterDruck = 0.0, nachlauf = 0.0, gedruecktSeit = 0.0
    private var gemischt = false
    var tasten = ["rcmd"], modus = "halten"
    let gesten: Gestensteuerung
    var scharf: (Bool) -> Void = { _ in }
    var laeuft: Bool { abgriff != nil }

    init(_ g: Gestensteuerung) { gesten = g }

    @discardableResult func starten() -> Bool {
        if abgriff != nil { return true }
        let arten: [CGEventType] = [.flagsChanged, .keyDown, .mouseMoved, .leftMouseDown, .leftMouseUp,
                                    .leftMouseDragged, .rightMouseDown, .rightMouseUp, .rightMouseDragged]
        let maske = arten.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let ich = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                          eventsOfInterest: maske, callback: { _, art, ereignis, info in
            guard let info else { return Unmanaged.passUnretained(ereignis) }
            return Unmanaged<Waechter>.fromOpaque(info).takeUnretainedValue().pruefe(art, ereignis)
        }, userInfo: ich) else { return false }
        abgriff = tap
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func beenden() {
        ausschalten()
        if let t = abgriff { CGEvent.tapEnable(tap: t, enable: false); CFMachPortInvalidate(t) }
        abgriff = nil
    }

    func ausschalten() {
        gehalten = false
        if gesten.scharf { gesten.entschaerfen(); scharf(false) }
        loslassen()
    }

    private func einschalten() {
        guard !gesten.scharf else { return }
        scharf(true)            // zuerst Belegung der vorderen App wählen
        gesten.schaerfen()
    }

    /// Zeiger festhalten, solange der Finger etwas bedient.
    func festhalten() {
        anker = CGEvent(source: nil)?.location
        CGAssociateMouseAndMouseCursorPosition(0)
    }
    func loslassen() {
        guard anker != nil else { return }
        anker = nil
        nachlauf = zeit() + 0.35
        CGAssociateMouseAndMouseCursorPosition(1)
    }
    private func zeit() -> Double { ProcessInfo.processInfo.systemUptime }

    private func passt(_ f: UInt64) -> Bool {
        let familien = ["cmd", "alt", "ctrl", "shift"]
        let alleBits = Self.bits.values.reduce(0, |)
        var erlaubt: UInt64 = 0
        for t in tasten {
            let b = familien.contains(t) ? (Self.bits["l" + t]! | Self.bits["r" + t]!) : Self.bits[t] ?? 0
            if b == 0 || f & b == 0 { return false }
            erlaubt |= b
        }
        return !tasten.isEmpty && f & alleBits & ~erlaubt == 0     // keine weitere Sondertaste dabei
    }

    private func pruefe(_ art: CGEventType, _ e: CGEvent) -> Unmanaged<CGEvent>? {
        let weiter = Unmanaged.passUnretained(e)
        if art == .tapDisabledByTimeout || art == .tapDisabledByUserInput {
            if let t = abgriff { CGEvent.tapEnable(tap: t, enable: true) }
            return weiter
        }
        if e.getIntegerValueField(.eventSourceUserData) == Senden.marke { return weiter }
        switch art {
        case .flagsChanged:
            let jetzt = passt(e.flags.rawValue)
            if modus == "doppelt" { doppelt(jetzt) }
            else if jetzt != gehalten {
                gehalten = jetzt
                if jetzt { einschalten() } else { ausschalten() }
            }
        case .keyDown:
            gemischt = true
            if modus == "doppelt" {
                if gesten.scharf && e.getIntegerValueField(.keyboardEventKeycode) == 53 { ausschalten(); return nil }
            } else if gehalten {
                // Normales Tastenkürzel mit derselben Sondertaste: Padwerk hält sich raus.
                gesten.abbrechen(); if gesten.scharf { gesten.entschaerfen(); scharf(false) }; loslassen()
            }
        case .mouseMoved, .leftMouseDragged, .rightMouseDragged:
            if let a = anker {
                if geschluckt || !gesten.klickErlaubt || art == .mouseMoved { CGWarpMouseCursorPosition(a); return nil }
            }
        case .leftMouseDown, .rightMouseDown:
            if anker != nil {
                if !gesten.klickErlaubt { geschluckt = true; return nil }
                e.flags = e.flags.subtracting(sonderFlaggen())
            } else if zeit() < nachlauf && nachlaufSchluckt { geschluckt = true; return nil }
            else if zeit() < nachlauf { e.flags = e.flags.subtracting(sonderFlaggen()) }
        case .leftMouseUp, .rightMouseUp:
            if geschluckt { geschluckt = false; return nil }
        default: break
        }
        return weiter
    }
    /// War die letzte Berührung eine Bedienung, gehört ein verspäteter Tipp-Klick noch dazu.
    var nachlaufSchluckt = false

    private func sonderFlaggen() -> CGEventFlags {
        guard modus == "halten" else { return [] }
        var f: CGEventFlags = []
        for t in tasten {
            if t.hasSuffix("cmd") { f.insert(.maskCommand) }
            if t.hasSuffix("alt") { f.insert(.maskAlternate) }
            if t.hasSuffix("ctrl") { f.insert(.maskControl) }
            if t.hasSuffix("shift") { f.insert(.maskShift) }
        }
        return f
    }

    private func doppelt(_ jetzt: Bool) {
        if jetzt && !gehalten { gedruecktSeit = zeit(); gemischt = false }
        if !jetzt && gehalten && !gemischt && zeit() - gedruecktSeit < 0.35 {
            if gesten.scharf { ausschalten(); letzterDruck = 0; gehalten = jetzt; return }
            if zeit() - letzterDruck < 0.45 { letzterDruck = 0; einschalten() } else { letzterDruck = zeit() }
        }
        gehalten = jetzt
    }
}
