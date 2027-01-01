// Dockwerk – bedient die laufende App mit nachgespielter Maus und fotografiert das Ergebnis.
import AppKit
import SwiftUI
@MainActor enum Probelauf {
    static var fehler = 0
    static func pruef(_ n: String, _ ok: Bool, _ x: Any = "") { print((ok ? "ok      " : "FEHLER  ") + n + (ok ? "" : " \(x)")); fflush(stdout); if !ok { fehler += 1 } }
    static func warte(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
    static func maus(_ p: NSPoint, _ t: CGEventType = .mouseMoved, _ k: CGMouseButton = .left) { let h = NSScreen.screens[0].frame.height; CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: CGPoint(x: p.x, y: h - p.y), mouseButton: k)?.post(tap: .cghidEventTap) }
    static func gleite(_ z: NSPoint, _ t: CGEventType = .mouseMoved, _ n: Int = 16) async { let a = NSEvent.mouseLocation; for i in 1...n { let f = CGFloat(i) / CGFloat(n); maus(NSPoint(x: a.x + (z.x - a.x) * f, y: a.y + (z.y - a.y) * f), t); await warte(0.012) } }
    static func klick(_ p: NSPoint) async { await gleite(p); await warte(0.35); maus(p, .leftMouseDown); await warte(0.07); maus(p, .leftMouseUp); await warte(0.3) }
    static func foto(_ o: String, _ n: String) async { let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); p.arguments = ["-x", "\(o)/\(n).png"]; try? p.run(); while p.isRunning { await warte(0.03) } }
    static func beispiel() {
        let k = Calendar.current, h = k.date(from: DateComponents(year: 2027, month: 1, day: 11, hour: 10, minute: 9, second: 36))!; Takt.s.fest = h; Takt.s.jetzt = h
        let t0 = k.startOfDay(for: h).timeIntervalSince1970, c = [3, 61, 61, 3, 2, 1, 0, 2]
        var zeit: [Double] = [], grad: [Double] = [], code: [Int] = [], nass: [Double?] = [], hell: [Int] = []
        for i in 0..<48 { let w: Double = (Double(i) - 8) / 24 * 2 * Double.pi; zeit.append(t0 + Double(i) * 3600); grad.append(3 + 5 * sin(w)); code.append(c[i % 8]); nass.append(Double(i * 7 % 60)); hell.append((8...16).contains(i % 24) ? 1 : 0) }
        var tage: [Double] = [], auf: [Double] = [], unter: [Double] = []
        for i in 0..<7 { let t: Double = t0 + Double(i) * 86400; tage.append(t); auf.append(t + 30000); unter.append(t + 60000) }
        let jetzt = WetterDaten.Jetzt(temperature_2m: 6.4, apparent_temperature: 3.1, weather_code: 2, is_day: 1, wind_speed_10m: 14, relative_humidity_2m: 71)
        let st = WetterDaten.Stunden(time: zeit, temperature_2m: grad, weather_code: code, precipitation_probability: nass, is_day: hell)
        let tg = WetterDaten.Tage(time: tage, weather_code: [2, 61, 3, 0, 1, 71, 73], temperature_2m_max: [8, 7, 9, 11, 10, 3, 2], temperature_2m_min: [2, 3, 4, 1, 2, -2, -4], precipitation_probability_max: [10, 80, 30, 0, 5, 70, 80], sunrise: auf, sunset: unter)
        Wetter.s.probe = true; Wetter.s.d = WetterDaten(current: jetzt, hourly: st, daily: tg)
        Kal.s.probe = true; Kal.s.darfTermine = true; Kal.s.darfAufgaben = true
        func termin(_ n: String, _ st: Int, _ mi: Int, _ d: Double, _ f: NSColor) -> Termin { let v = k.date(bySettingHour: st, minute: mi, second: 0, of: h)!; return Termin(id: n, titel: n, von: v, bis: v.addingTimeInterval(d * 60), ganztags: false, farbe: f) }
        Kal.s.termine = [termin("Mathe 7C", 10, 25, 45, .systemBlue), termin("Fachkonferenz", 13, 30, 90, .systemOrange), termin("Training", 18, 30, 90, .systemGreen)]
        Kal.s.aufgaben = [Aufgabe(id: "1", titel: "Arbeit 7C korrigieren", wann: h.addingTimeInterval(9000)), Aufgabe(id: "2", titel: "iPads aufladen"), Aufgabe(id: "3", titel: "Hallenzeiten melden")]
        let m = Musik.s; m.probe = true; m.quelle = .spotify; m.titel = "Morgenlicht"; m.wer = "Beispielband"; m.dauer = 214; m.stelle = 83; m.stelleUm = h; m.laeuft = true
        m.setze(NSImage(size: NSSize(width: 300, height: 300), flipped: false) { r in NSGradient(colors: [NSColor(hex: 0xF29F4B), NSColor(hex: 0xB43E63), NSColor(hex: 0x2B2A5E)])!.draw(in: r, angle: -60); NSColor(hex: 0xFFE3A8).setFill(); NSBezierPath(ovalIn: NSRect(x: 95, y: 110, width: 110, height: 110)).fill(); return true })
        let s = System.s; s.probe = true; s.cpu = 0.27; s.ram = 0.62; s.frei = 312_000_000_000; s.ganz = 994_000_000_000; s.akku = 0.83; s.hatAkku = true; s.rest = 412; s.rein = 1_840_000; s.raus = 212_000
        for i in 0..<40 { let x = Double(i); let a: Double = 0.13 * sin(x * 0.7), b: Double = 0.08 * sin(x * 1.9); s.vCpu[i] = 0.22 + a + b; s.vRam[i] = 0.6 + 0.02 * sin(x * 0.4); s.vRein[i] = max(0, 1.1e6 + 1e6 * sin(x * 0.45)); s.vRaus[i] = max(0, 2e5 + 1.6e5 * cos(x * 0.6)) }
        s.prozesse = [("Safari", 12.4, 812), ("Musik", 3.1, 241), ("Mail", 1.2, 388), ("Finder", 0.6, 143), ("Kalender", 0.3, 118)]
    }
    /// Scharfe Einzelbilder ohne Hintergrund für Webseite und Anleitung.
    static func bilder(_ o: String) {
        func schreib<V: View>(_ v: V, _ n: String) { if let c = Leiste.rendern(v, 3) { try? NSBitmapImageRep(cgImage: c).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(o)/\(n).png")) } }
        let apps = ["/System/Library/CoreServices/Finder.app", "/Applications/Safari.app", "/System/Applications/Mail.app", "/System/Applications/Calendar.app", "/System/Applications/Notes.app"].map { Ding(art: .app, pfad: $0) }
        for (i, v) in Vorlage.alle.enumerated() { var r = Raum(name: v.name); r.dinge = Array(apps.prefix(i == 0 ? 5 : 3)); v.anwenden(&r); schreib(MiniLeiste(r: r, T: 56).environment(\.colorScheme, .light), "bild-leiste-\(v.name)") }
        schreib(HStack(spacing: 14) { ForEach([Ding(art: .musik, groesse: 2), Ding(art: .termine, groesse: 2), Ding(art: .stunde), Ding(art: .cpu, groesse: 2), Ding(art: .wetter)]) { ObenW(d: $0) } }.padding(.horizontal, 12).padding(.vertical, 3).environment(\.colorScheme, .dark), "bild-oben"); schreib(FensterBild(app: NSWorkspace.shared.icon(forFile: "/System/Applications/Notes.app")), "bild-fenster")
        for (d, n) in [(Art.wetter, "wetter"), (.fokus, "fokus"), (.cpu, "system"), (.stunde, "stunde")] { schreib(BlasenInhalt(d: Ding(art: d)).padding(18).background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color(hex: 0xF7F8F8))).environment(\.colorScheme, .light), "bild-karte-\(n)") }
    }
    static func los(_ o: String) {
        // Größter Bildschirm, den die Bau-Maschine hergibt, damit die Fotos scharf sind
        if let l = CGDisplayCopyAllDisplayModes(CGMainDisplayID(), [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary) as? [CGDisplayMode] { print("Auflösungen: " + Set(l.map { "\($0.width)x\($0.height)@\($0.pixelWidth)" }).sorted().joined(separator: " ")); if let b = l.filter({ $0.width >= 1280 && $0.width <= 1728 && $0.isUsableForDesktopGUI() }).max(by: { ($0.pixelWidth, $0.width) < ($1.pixelWidth, $1.width) }) { CGDisplaySetDisplayMode(CGMainDisplayID(), b, nil) } }
        Task { @MainActor in
            await warte(1.5); maus(NSPoint(x: 400, y: 600)); await warte(1.2)
            if arg.contains("--mit-dock") { let vor = AppleDock.wert("autohide") as? Bool ?? false; Zentrale.s.ersetzen(true); await warte(2); CFPreferencesAppSynchronize("com.apple.dock" as CFString); pruef("Apple-Dock ausgeblendet", AppleDock.wert("autohide") as? Bool == true && AppleDock.wert("autohide-delay") as? Double == 1000); await foto(o, "0-ersetzt"); print("vorher \(vor) \(Zentrale.s.sicherung().path)"); fflush(stdout); abort() }     // Absturz: der Wächter muss aufräumen
            let s = Speicher.s!, l = Zentrale.s.leisten[0], frei = NSPoint(x: 500, y: 620); s.e.verhalten = 0; s.e.haptik = false
            let wenig = ["Finder", "Safari", "Mail", "Calendar", "Notes", "Photos", "Music"]; for r in s.e.raeume { s.aendere(r.id) { r in r.dinge.removeAll { d in d.art == .app && !wenig.contains { d.pfad!.hasSuffix("/" + $0 + ".app") } } } }
            await warte(1); await foto(o, "00-echt"); pruef("Leiste da", l.panel.isVisible && l.elemente.count > 8, l.elemente.count); pruef("passt auf den Bildschirm", l.leisteR.minX > 0 && l.leisteR.maxX < l.panel.frame.width, l.leisteR)
            Takt.s.an(false); beispiel(); await warte(0.6); await foto(o, "01-alltag")
            pruef("steht still, wenn nichts passiert", l.steht)
            bilder(o)
            // Safari ist nur ein Verweis und darf trotzdem nicht doppelt erscheinen
            _ = try? await NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: "/Applications/Safari.app"), configuration: NSWorkspace.OpenConfiguration()); await warte(5); let saf = l.elemente.filter { $0.ding.pfad?.hasSuffix("/Safari.app") == true }
            pruef("Safari einmal, mit Punkt", saf.count == 1 && saf[0].punkt != nil, saf.map { "\($0.ding.pfad ?? "") \($0.punkt != nil)" }); NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Safari").forEach { $0.forceTerminate() }; await warte(1.5); pruef("Punkt wieder weg", saf.first?.punkt == nil)
            // Lupe und Bildrate
            let app = l.elemente.filter { $0.ding.art == .app }[2], q = l.panel.convertToScreen(app.r); l.bildzeiten = []; l.messen = true; let t0 = CACurrentMediaTime()
            await gleite(NSPoint(x: q.midX, y: q.midY)); for _ in 0..<2 { await gleite(NSPoint(x: q.midX + 200, y: q.midY), .mouseMoved, 40); await gleite(NSPoint(x: q.midX, y: q.midY), .mouseMoved, 40) }
            l.messen = false; await warte(0.4); await foto(o, "02-lupe"); pruef("Lupe", app.r.width > l.T * 1.38, app.r.width / l.T)
            let z = zip(l.bildzeiten.dropFirst(), l.bildzeiten).map { $0 - $1 }.sorted(); print("Bilder \(l.bildzeiten.count), erstes nach \(String(format: "%.0f", ((l.bildzeiten.first ?? 0) - t0) * 1000)) ms")
            if z.count > 20 { print(String(format: "Bildabstand Median %.1f ms, 95 Prozent unter %.1f ms, längster %.1f ms", z[z.count / 2] * 1000, z[z.count * 95 / 100] * 1000, z.last! * 1000)) }
            let w = l.arbeit.sorted(); if let x = w.last { print(String(format: "Rechenzeit je Bild: Median %.2f ms, längste %.2f ms", w[w.count / 2] * 1000, x * 1000)) }
            await gleite(frei); await warte(0.6); pruef("wieder ruhig", l.steht && abs(app.r.width - l.T) < 0.5)
            // Karten
            for (a, n) in [(Art.uhr, "kalender"), (.wetter, "wetter")] { if let p = l.mitte(a) { await klick(p); await warte(0.5); pruef("Karte \(n)", l.blaseOffen && (l.blase?.fenster.frame.width ?? 0) > 250 && (l.blase?.fenster.frame.height ?? 0) > 200, l.blase?.fenster.frame ?? .zero); await foto(o, "03-\(n)"); await klick(p); await warte(0.4); pruef("Karte \(n) zu", !l.blaseOffen) } }
            // Widgets oben in der Menüleiste
            for a in [Art.wetter, .stunde, .termine, .cpu, .netz, .fokus, .musik] { s.obenDazu(Ding(art: a, groesse: [.termine, .cpu, .musik].contains(a) ? 2 : 1)) }; await warte(1.6); pruef("oben sieben Widgets", Oben.s.anzahl == 7, Oben.s.anzahl)
            let breiten = [Art.wetter, .stunde, .termine, .cpu, .netz, .fokus, .musik].compactMap { Oben.s.rahmen($0) }; pruef("oben sichtbar und breit genug", breiten.count == 7 && breiten.allSatisfy { $0.width > 22 && $0.minY > NSScreen.screens[0].frame.height - 60 }, breiten); print("Breiten oben: \(breiten.map { Int($0.width) })"); await foto(o, "13-oben")
            if let r = Oben.s.rahmen(.wetter) { await klick(NSPoint(x: r.midX, y: r.midY)); await warte(0.5); let f = Oben.s.blase?.fenster.frame ?? .zero; pruef("Karte unter der Menüleiste", f.height > 200 && f.maxY < r.minY + 30 && f.maxY > r.minY, "\(f) \(r)"); await foto(o, "13-oben-karte"); await klick(NSPoint(x: r.midX, y: r.midY)); await warte(0.4); pruef("Karte oben zu", Oben.s.blase == nil) }
            s.entferne(s.e.oben.last!.id); await warte(0.5); pruef("oben entfernt", Oben.s.anzahl == 6); await gleite(frei)
            // Minimierte Fenster
            print("Bedienungshilfen: \(Minis.frei)"); NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications")); await warte(2.5)
            if Minis.frei, let fi = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first { var v: CFTypeRef?; AXUIElementCopyAttributeValue(AXUIElementCreateApplication(fi.processIdentifier), kAXWindowsAttribute as CFString, &v); let w = (v as? [AXUIElement] ?? []).first
                if let w { AXUIElementSetAttributeValue(w, kAXMinimizedAttribute as CFString, kCFBooleanTrue) }; await warte(2.4); let e = l.elemente.first { $0.ding.art == .minimiert && !$0.geht }; pruef("minimiertes Fenster in der Leiste", e != nil && l.elemente.last?.ding.art == .papierkorb, "\(Minis.s.liste.count) \(w != nil)"); await foto(o, "14-minimiert")
                if let p = l.mitte(.minimiert) { await gleite(p); await warte(0.5); await foto(o, "14-minimiert-name"); await klick(p); await warte(1.6); var m: CFTypeRef?; AXUIElementCopyAttributeValue(w!, kAXMinimizedAttribute as CFString, &m); pruef("Klick holt es zurück", m as? Bool == false && l.mitte(.minimiert) == nil); await foto(o, "14-zurueck"); var c: CFTypeRef?; if AXUIElementCopyAttributeValue(w!, kAXCloseButtonAttribute as CFString, &c) == .success { AXUIElementPerformAction(c as! AXUIElement, kAXPressAction as CFString) } } }
            await gleite(frei); await warte(0.8)
            // Umsortieren
            let vor = l.raum.dinge.map(\.id), e = l.elemente.filter { $0.ding.art == .app }[1], r1 = l.panel.convertToScreen(e.r); await gleite(NSPoint(x: r1.midX, y: r1.midY)); await warte(0.4); let g = l.panel.convertToScreen(e.r); maus(NSPoint(x: g.midX, y: g.midY), .leftMouseDown); await warte(0.05); await gleite(NSPoint(x: g.midX + l.T * 2.6, y: g.midY + 6), .leftMouseDragged, 24); await warte(0.35); await foto(o, "04-ziehen"); maus(NSEvent.mouseLocation, .leftMouseUp); await warte(0.6)
            let nach = l.raum.dinge.map(\.id); pruef("umsortiert", nach != vor && Set(nach) == Set(vor), "\(vor.firstIndex(of: e.ding.id) ?? -1) → \(nach.firstIndex(of: e.ding.id) ?? -1)")
            // Entfernen und zurück
            let r2 = l.panel.convertToScreen(e.r); await gleite(NSPoint(x: r2.midX, y: r2.midY)); await warte(0.3); maus(NSPoint(x: r2.midX, y: r2.midY), .leftMouseDown); await warte(0.05); await gleite(NSPoint(x: r2.midX, y: r2.midY + 190), .leftMouseDragged, 20); await warte(0.3); await foto(o, "05-entfernen"); maus(NSEvent.mouseLocation, .leftMouseUp); await warte(0.6); pruef("herausgezogen", l.raum.dinge.count == nach.count - 1); s.zurueck(); await warte(0.6); pruef("zurückgenommen", l.raum.dinge.map(\.id) == nach); await gleite(frei)
            // Räume
            for (i, r) in s.e.raeume.enumerated().dropFirst() { Zentrale.s.wechsel(l.schirm, um: 1); await warte(0.9); pruef("Raum \(r.name)", l.raum.id == r.id && l.elemente.allSatisfy { !$0.geht }); await foto(o, "06-raum\(i)") }
            // Knopf im Widget (Fokus-Raum)
            if let e = l.elemente.first(where: { $0.ding.art == .fokus }), let z = zonen(e.ding).first { let r = l.panel.convertToScreen(e.r); await klick(NSPoint(x: r.minX + z.r.midX * l.T, y: r.maxY - z.r.midY * l.T)); pruef("Timer läuft", Fokus.s.laeuft && !l.blaseOffen); Fokus.s.umschalten() }
            for (a, n) in [(Art.fokus, "fokus"), (.musik, "musik"), (.klang, "klang")] { if let e = l.elemente.first(where: { $0.ding.art == a }) { l.zeigeBlase(e); await warte(0.6); await foto(o, "07-\(n)"); l.blaseZu(); await warte(0.3) } }
            for v in ["Technik", "Bernstein", "Papier"] { s.aendere(l.raum.id) { Vorlage.alle.first { $0.name == v }!.anwenden(&$0) }; await warte(0.9); await foto(o, "08-\(v)") }
            s.aendere(l.raum.id) { $0.grund = 1 }; await warte(0.6); await foto(o, "08-klar"); s.aendere(l.raum.id) { Vorlage.alle[3].anwenden(&$0) }; await warte(0.7); if let e = l.elemente.first(where: { $0.ding.art == .cpu }) { l.zeigeBlase(e); await warte(0.6); await foto(o, "09-system"); l.blaseZu() }
            if let e = l.elemente.first(where: { $0.ding.art == .ordner }) { try? "a".write(toFile: NSHomeDirectory() + "/Downloads/Beispiel.txt", atomically: true, encoding: .utf8); l.zeigeBlase(e); await warte(1.4); await foto(o, "10-ordner"); l.blaseZu(); await warte(0.4) }
            Zentrale.s.wechsel(l.schirm, zu: s.e.raeume[1].id); await warte(0.7); for a in [Art.stunde, .aufgaben] { if let e = l.elemente.first(where: { $0.ding.art == a }) { l.zeigeBlase(e); await warte(0.6); await foto(o, "11-\(a.rawValue)"); l.blaseZu(); await warte(0.3) } }
            // Ausblenden und am Rand holen
            Zentrale.s.wechsel(l.schirm, zu: s.e.raeume[0].id); s.e.verhalten = 2; await gleite(frei); await warte(1.2); pruef("blendet aus", l.versteckt && l.panel.alphaValue == 0, l.versteckt); await gleite(NSPoint(x: 512, y: 0)); await warte(0.8); pruef("kommt am Rand", !l.versteckt); s.e.verhalten = 0; await gleite(frei); await warte(0.5)
            // Viele Dinge
            for _ in 0..<12 { s.dazu(Ding(art: .cpu, groesse: 2), raum: l.raum.id) }; await warte(0.8); pruef("viele passen", l.leisteR.minX >= 0 && l.leisteR.maxX <= l.panel.frame.width, l.leisteR); await foto(o, "12-viele"); for _ in 0..<12 { s.zurueck() }; await warte(0.6)
            for b in Bereich.allCases { Fenster.s.zeigen(b); await warte(0.7); await foto(o, "20-\(b.rawValue)") }
            NSApp.appearance = NSAppearance(named: .darkAqua); Fenster.s.zeigen(.widgets); await warte(0.7); await foto(o, "21-dunkel"); Fenster.s.win?.close(); await warte(0.4); await foto(o, "22-dunkel-alltag")
            if let e = l.elemente.first(where: { $0.ding.art == .wetter }) { l.zeigeBlase(e); await warte(0.6); await foto(o, "23-dunkel-wetter"); l.blaseZu() }
            pruef("gespeichert", { s.sichern(); return (try? Data(contentsOf: s.datei)).flatMap(Einst.lies) == s.e }())
            print("Probelauf: \(fehler) Fehler"); fflush(stdout); exit(fehler == 0 ? 0 : 1)
        }
    }
}
extension Leiste { var steht: Bool { taktSteht } }
