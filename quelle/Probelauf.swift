// Randnotiz – bedient die laufende App mit nachgespielter Maus und Tastatur und fotografiert das Ergebnis.
import AppKit

@MainActor enum Probelauf {
    static var fehler = 0
    static func pruef(_ n: String, _ ok: Bool, _ x: Any = "") { print((ok ? "ok      " : "FEHLER  ") + n + (ok ? "" : " \(x)")); if !ok { fehler += 1 } }
    static func warte(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
    /// p in AppKit-Koordinaten
    static func maus(_ p: NSPoint, _ t: CGEventType = .mouseMoved) { let h = NSScreen.screens[0].frame.height; CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: CGPoint(x: p.x, y: h - p.y), mouseButton: .left)?.post(tap: .cghidEventTap) }
    static func gleite(_ z: NSPoint) async { let a = NSEvent.mouseLocation; for i in 1...12 { let f = CGFloat(i) / 12; maus(NSPoint(x: a.x + (z.x - a.x) * f, y: a.y + (z.y - a.y) * f)); await warte(0.012) } }
    static func klick(_ p: NSPoint) async { await gleite(p); await warte(0.1); maus(p, .leftMouseDown); await warte(0.06); maus(p, .leftMouseUp); await warte(0.25) }
    static func taste(_ c: CGKeyCode, _ f: CGEventFlags = []) async { for r in [true, false] { let e = CGEvent(keyboardEventSource: nil, virtualKey: c, keyDown: r); e?.flags = f; e?.post(tap: .cghidEventTap); await warte(0.02) } }
    static func tipp(_ s: String) async { for c in s { if c == "\n" { await taste(36); continue }; for r in [true, false] { let e = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: r); var u = Array(String(c).utf16); e?.flags = []; e?.keyboardSetUnicodeString(stringLength: u.count, unicodeString: &u); e?.post(tap: .cghidEventTap); await warte(0.012) } }; await warte(0.2) }
    static func foto(_ o: String, _ n: String) async { let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); p.arguments = ["-x", "\(o)/\(n).png"]; try? p.run(); p.waitUntilExit() }
    static func mitte(_ r: NSRect) -> NSPoint { NSPoint(x: r.midX, y: r.midY) }

    /// Zeichnet ein Fenster in dreifacher Auflösung mit durchsichtigem Grund.
    static func bild(_ w: NSWindow, _ o: String, _ n: String) {
        guard let v = w.contentView, let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(v.bounds.width) * 3, pixelsHigh: Int(v.bounds.height) * 3, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
        r.size = v.bounds.size; v.cacheDisplay(in: v.bounds, to: r)
        try? r.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(o)/\(n).png"))
    }
    /// Beispielnotizen für Webseite und Anleitung.
    static func bilder(_ o: String) async {
        let r = Rand.s!, a = Ablage.s!, id = a.aktive.map(\.id)
        func text(_ i: Int, _ name: String, _ t: String) { a.aendere(id[i]) { n in n.name = name; n.text = t; n.ids = []; n.stile = []; n.termine = []; n.setze(n.zeilen.map { z in var z = z; if z.istAufgabe, let (p, d) = Zeitfinder.finde(z.inhalt) { z.termin = Termin(o: p.location, l: p.length, wann: d) }; return z }) } }
        text(0, "Schnell", "Beamer in Raum 204 flackert\n\nKlassenkasse: 24*3,50= 84")
        text(1, "To-dos", "\(FERTIG)Arbeit 7C korrigieren\n\(OFFEN)Material kopieren morgen 7:15\n\(OFFEN)Elternbrief Fr 14 Uhr\n\(OFFEN)Halle reservieren\n\nFürs nächste Mal:\n\(PUNKT)Zirkel mitbringen\n\(PUNKT)Plakate aufhängen")
        text(2, "Klassenfahrt", "\(FERTIG)Bus angefragt\n\(OFFEN)Zimmerliste\n\(OFFEN)Packliste austeilen")
        for (thema, k) in [(2, "dunkel"), (1, "hell")] {
            a.e.thema = thema; await warte(0.4)
            r.namen = true; r.zeigt = 1; try? await Task.sleep(nanoseconds: 200_000_000); r.namen = true; r.zeigt = 1; await warte(0.02); bild(r.reiter, o, "bild-namen-\(k)")
            for i in 0..<3 { r.oeffnen(id[i], tasten: false); await warte(0.7); bild(r.karte, o, "bild-karte\(i)-\(k)"); if i == 1 { bild(r.reiter, o, "bild-reiter-\(k)") } }
            r.schliessen(sofort: true); await warte(0.3)
            Fenster.s.wahl = id[1]; Fenster.s.zeigen(.suche); await warte(0.8); bild(Fenster.s.win!, o, "bild-suche-\(k)"); Fenster.s.win?.close(); await warte(0.3)
        }
    }

    static func los(_ o: String) {
        if CommandLine.arguments.contains("--bilder") { Task { @MainActor in maus(NSPoint(x: 300, y: 300)); await warte(1); await bilder(o); exit(0) }; return }
        Task { @MainActor in
            let r = Rand.s!, a = Ablage.s!, frei = NSPoint(x: 400, y: 400)
            @MainActor func reiter(_ i: Int, gross: Bool = false) -> NSPoint { mitte(r.geo.global(gross ? r.geo.gross(i) : r.geo.klein(i))) }
            await warte(1); maus(frei); await warte(0.5)
            pruef("Reiter sichtbar", r.reiter.isVisible && r.geo.anzahl == 3); await foto(o, "1-reiter")
            await gleite(reiter(1)); pruef("Namen erscheinen", r.namen); await warte(0.12); await foto(o, "2-namen")
            await warte(0.9); pruef("Notiz öffnet", r.offen == a.aktive[1].id && r.da, r.offen ?? "zu"); await foto(o, "3-offen")
            var k = r.kartenInhalt(r.offen ?? ""); await gleite(NSPoint(x: k.midX, y: k.midY - 60)); await warte(0.3)
            pruef("schreibbereit", r.karte.isKeyWindow && r.karte.firstResponder === r.editor, r.karte.firstResponder as Any)
            await tipp("\nBrot kaufen heute 23:59"); pruef("tippen", a.aktive[1].text.contains("\(OFFEN)Brot kaufen heute 23:59"), a.aktive[1].text)
            pruef("Zeit erkannt", a.aktive[1].termine.count == 2, a.aktive[1].termine)
            if let e = r.editor { let z = e.kasten(NSRange(location: 0, length: 3)), p = r.karte.convertPoint(toScreen: e.convert(NSPoint(x: z.midX, y: z.midY), to: nil)); await klick(p) }
            pruef("abhaken per Klick", a.aktive[1].text.hasPrefix(FERTIG), a.aktive[1].text); await foto(o, "4-abgehakt")
            await gleite(frei); await warte(1.1); pruef("fährt ein", r.offen == nil && !r.karte.isVisible)
            a.aendere(a.aktive[1].id) { n in n.termine[n.termine.count - 1].wann = Date().addingTimeInterval(-60); n.rev += 1 }; await warte(1.5)
            pruef("leuchtet", r.faellig.contains(a.aktive[1].id)); await foto(o, "5-faellig")
            r.oeffnen(a.aktive[1].id, tasten: true); await warte(0.8); await foto(o, "6-faellig-offen")
            k = r.kartenInhalt(r.offen!); await gleite(mitte(k)); await warte(0.2); await gleite(reiter(2)); await warte(0.7); pruef("wechselt", r.offen == a.aktive[2].id)
            await gleite(NSPoint(x: k.midX, y: k.midY)); await warte(0.2); await foto(o, "7-leer-vorlagen")
            await klick(NSPoint(x: k.midX, y: k.midY)); await tipp("Klassenkasse: 24*3,50="); pruef("rechnet", a.aktive[2].text == "Klassenkasse: 24*3,50= 84", a.aktive[2].text)
            r.klappe = "schrift"; await warte(0.7); await foto(o, "8-schrift"); r.klappe = "erinnerung"; await warte(0.7); await foto(o, "9-erinnerung"); r.klappe = nil; await warte(0.3)
            await klick(NSPoint(x: k.midX, y: k.midY)); await taste(53); await warte(0.5); pruef("esc schließt", r.offen == nil)
            await gleite(frei); await warte(0.5)
            a.aendere(a.aktive[0].id) { $0.timerEnde = Date().addingTimeInterval(272) }; await warte(0.4); await foto(o, "10-timer")
            await klick(reiter(3)); pruef("Plus legt an", a.aktive.count == 4 && r.offen == a.aktive[3].id, a.aktive.count); if a.aktive.count == 4 { a.loeschenEndgueltig(a.aktive[3].id) }; await warte(0.3); await gleite(frei); await warte(0.8)
            // Zeile mit der Maus verschieben
            r.oeffnen(a.aktive[1].id, tasten: true); await warte(0.6)
            if let e = r.editor { let q = { (o: Int) in let z = e.kasten(NSRange(location: o, length: 2)); return r.karte.convertPoint(toScreen: e.convert(NSPoint(x: z.midX, y: z.midY), to: nil)) }; let v = q(0), n = NSPoint(x: v.x, y: v.y - 50); let erste = a.aktive[1].zeilen[0].inhalt
                await gleite(v); maus(v, .leftMouseDown); await warte(0.05); for i in 1...10 { maus(NSPoint(x: v.x, y: v.y + (n.y - v.y) * CGFloat(i) / 10), .leftMouseDragged); await warte(0.02) }; maus(n, .leftMouseUp); await warte(0.3)
                pruef("Zeile gezogen", a.aktive[1].zeilen[0].inhalt != erste && a.aktive[1].zeilen.contains { $0.inhalt == erste }, a.aktive[1].text) }
            r.schliessen(sofort: true); await gleite(frei)
            // Reiter nach links ziehen
            let start = reiter(0); await gleite(start); await warte(0.2); maus(start, .leftMouseDown); await warte(0.1)
            for i in 1...20 { maus(NSPoint(x: start.x - (start.x - 12) * CGFloat(i) / 20, y: start.y), .leftMouseDragged); await warte(0.02) }
            maus(NSPoint(x: 12, y: start.y), .leftMouseUp); await warte(0.4); pruef("an andere Seite gezogen", a.e.seite == .links, a.e.seite)
            await gleite(frei); await warte(0.6)
            a.e.thema = 1; await warte(0.3); await gleite(reiter(1)); await warte(1.1); pruef("öffnet links", r.offen == a.aktive[1].id); await foto(o, "11-links-hell")
            r.schliessen(sofort: true); a.e.seite = .unten; maus(frei); await warte(0.6); await gleite(reiter(1)); await warte(0.15); await foto(o, "12-unten"); await gleite(frei); await warte(0.5)
            a.e.seite = .oben; await warte(0.4); await gleite(reiter(0)); await warte(0.15); await foto(o, "13-oben"); await gleite(reiter(0, gross: true)); await warte(0.7); pruef("öffnet oben", r.offen == a.aktive[0].id, "\(r.offen ?? "zu") namen=\(r.namen) zeigt=\(String(describing: r.zeigt)) maus=\(NSEvent.mouseLocation) knopf=\(NSEvent.pressedMouseButtons) zone=\(r.geo.grossZone)"); r.schliessen(sofort: true); await gleite(frei)
            a.e.seite = .rechts; a.e.thema = 2; await warte(0.4)
            await taste(4, [.maskControl, .maskAlternate]); await warte(0.4); pruef("Kurzbefehl blendet aus", r.versteckt && !r.reiter.isVisible); r.allesUmschalten(); await warte(0.3); pruef("wieder da", r.reiter.isVisible)
            NSPasteboard.general.clearContents(); NSPasteboard.general.setString("Aus der Zwischenablage", forType: .string); r.letzte = a.aktive[0].id; r.ausZwischenablage(); await warte(0.4); pruef("Zwischenablage", a.aktive[0].text.hasSuffix("Aus der Zwischenablage"), a.aktive[0].text); r.schliessen(sofort: true)
            for (i, b) in Bereich.allCases.enumerated() { Fenster.s.wahl = a.aktive[1].id; Fenster.s.zeigen(b); await warte(0.7); await foto(o, "20-\(i)-\(b.rawValue)") }
            a.e.thema = 1; Fenster.s.zeigen(.suche); await warte(0.6); await foto(o, "30-hell")
            print("Probelauf: \(fehler) Fehler"); fflush(stdout); exit(fehler == 0 ? 0 : 1)
        }
    }
}
