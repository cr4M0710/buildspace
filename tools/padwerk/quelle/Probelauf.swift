// Padwerk – Probelauf auf einem echten Mac: Taste drücken, Finger nachspielen, Wirkung messen.
// Aufruf: Padwerk --probelauf standard.json (braucht die Freigabe für Bedienungshilfen)
import AppKit

final class Probelauf {
    let app: Padwerk
    private var gesehen: [(UInt16, UInt64)] = []
    private var fehler = 0
    private var horcher: CFMachPort?
    init(_ a: Padwerk) { app = a }

    private func pruefe(_ b: Bool, _ was: String) { print((b ? "ok: " : "FEHLER: ") + was); if !b { fehler += 1 } }
    private func warte(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
    private func taste(_ an: Bool) {
        let e = CGEvent(keyboardEventSource: nil, virtualKey: 54, keyDown: an)
        e?.type = .flagsChanged
        e?.flags = CGEventFlags(rawValue: an ? 0x10_0010 : 0)
        e?.post(tap: .cghidEventTap); warte(0.25)
    }
    private func finger(_ p: [(Double, Double)]) {
        for (x, y) in p { Trackpad.geteilt.empfaenger([Finger(id: 7, x: x, y: y)], 1.55); warte(0.008) }
        Trackpad.geteilt.empfaenger([], 1.55); warte(0.15)
    }
    private func strich(_ y: Double) { finger((0...20).map { (i: Int) -> (Double, Double) in (0.95, y - Double(i) * 0.02) }) }
    private func maus(_ p: CGPoint) {
        CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap); warte(0.15)
    }
    private var ort: CGPoint { CGEvent(source: nil)?.location ?? .zero }

    func los() {
        print("Freigabe: \(AXIsProcessTrusted()), Trackpads: \(Trackpad.geteilt.anzahl), Lautstärke: \(String(describing: Ton.wert)), Helligkeit: \(String(describing: Helligkeit.wert))")
        guard AXIsProcessTrusted() else { print("Probelauf übersprungen: keine Freigabe"); exit(0) }
        app.fenster?.orderOut(nil)
        app.erlaubt = true; app.anwenden(); warte(0.3)
        pruefe(app.waechter.laeuft, "Tastenwächter läuft")
        let ich = Unmanaged.passUnretained(self).toOpaque()
        horcher = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
                                    eventsOfInterest: 1 << CGEventType.keyDown.rawValue, callback: { _, _, e, i in
            if let i, e.getIntegerValueField(.eventSourceUserData) == Senden.marke {
                Unmanaged<Probelauf>.fromOpaque(i).takeUnretainedValue().gesehen.append((UInt16(e.getIntegerValueField(.keyboardEventKeycode)), e.flags.rawValue & 0x1E_0000))
            }
            return Unmanaged.passUnretained(e)
        }, userInfo: ich)
        if let h = horcher { CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, h, 0), .commonModes) }

        if Ton.wert != nil { Ton.wert = 0.3; warte(0.1) }
        let vorher = Ton.wert
        strich(0.9)
        pruefe(app.gesten.sitzung == nil && Ton.wert == vorher, "ohne Taste bleibt das Trackpad normal")
        maus(CGPoint(x: 300, y: 300)); maus(CGPoint(x: 340, y: 320))
        pruefe(abs(ort.x - 340) < 3, "Zeiger bewegt sich normal: \(ort)")

        taste(true)
        pruefe(app.gesten.scharf, "rechte Befehlstaste schaltet ein")
        Trackpad.geteilt.empfaenger([Finger(id: 7, x: 0.95, y: 0.8)], 1.55); warte(0.05)
        maus(CGPoint(x: 600, y: 500))
        pruefe(abs(ort.x - 340) < 3, "Zeiger steht beim Bedienen still: \(ort)")
        strich(0.8)
        if let v = vorher { pruefe(abs((Ton.wert ?? v) - v) > 0.05, "Lautstärke geändert: \(v) → \(Ton.wert ?? -1)") }

        gesehen = []
        var haken: [(Double, Double)] = []
        for i in 0...12 { let t = Double(i); haken.append((0.35 + t * 0.006, 0.6 + t * 0.013)) }
        for i in 1...20 { let t = Double(i); haken.append((0.422 + t * 0.0073, 0.756 - t * 0.0176)) }
        finger(haken)
        pruefe(gesehen.count == 1 && gesehen[0].0 == 8 && gesehen[0].1 == 0x10_0000, "Haken sendet ⌘C: \(gesehen)")
        taste(false)
        pruefe(!app.gesten.scharf, "Loslassen schaltet aus")
        maus(CGPoint(x: 500, y: 400)); warte(0.3); maus(CGPoint(x: 520, y: 410))
        pruefe(abs(ort.x - 520) < 3, "Zeiger ist wieder frei: \(ort)")
        print(fehler == 0 ? "Probelauf in Ordnung" : "Probelauf: \(fehler) Fehler")
        app.waechter.beenden()
        exit(fehler == 0 ? 0 : 1)
    }
}
