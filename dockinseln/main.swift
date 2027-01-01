// Dockinseln – Start, Menüleiste, Zentrale.
import AppKit
import SwiftUI
import Carbon.HIToolbox

@MainActor final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static var s: App!; let probe: String?; private(set) var sichten: [InselSicht] = []; private var punkt: NSStatusItem!, alleWeg = false, uhr: Timer?
    init(probe: String?) { self.probe = probe }
    func applicationDidFinishLaunching(_ n: Notification) {
        if probe == nil, schonOffen() { NSApp.terminate(nil); return }
        Lager.los(probe: probe != nil); hauptmenue("Dockinseln")
        punkt = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength); punkt.button?.image = Self.symbol(); punkt.button?.setAccessibilityLabel("Dockinseln"); let m = NSMenu(); m.delegate = self; punkt.menu = m
        Lager.s.geaendert = { [weak self] _ in DispatchQueue.main.async { MainActor.assumeIsolated { self?.abgleich() } } }; abgleich()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { nach(0.4) { self?.abgleich() } } }
        for x in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] { NSWorkspace.shared.notificationCenter.addObserver(forName: x, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.sichten.forEach { $0.punkteNeu() } } } }
        let f: (NSEvent) -> Void = { [weak self] _ in MainActor.assumeIsolated { let p = NSEvent.mouseLocation; self?.sichten.forEach { $0.maus(p) } } }
        NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged], handler: f); NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { f($0); return $0 }
        let t = Timer(timeInterval: 5, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.sichten.forEach { $0.uhrNeu() } } }; t.tolerance = 1; RunLoop.main.add(t, forMode: .common); uhr = t
        Kuerzel.tu = { [weak self] in self?.alle() }; Kuerzel.setze(kVK_ANSI_I, controlKey | optionKey)
        if let p = probe { Probelauf.los(p) } else if !Lager.s.e.begruesst { Lager.s.e.begruesst = true; Fenster.s.zeigen("hilfe") }
    }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows f: Bool) -> Bool { Fenster.s.zeigen(nil); return false }
    func applicationWillTerminate(_ n: Notification) { if probe == nil { Lager.s?.sichern() } }
    func alle() { alleWeg.toggle(); abgleich() }
    private func abgleich() {
        let haupt = NSScreen.screens.first.map(schluessel) ?? ""; var soll: [(Insel, NSScreen)] = []
        if !alleWeg { for i in Lager.s.e.inseln where i.sichtbar { let da = NSScreen.screens.filter { i.schirme.contains("*") || i.schirme.contains(schluessel($0)) || (i.schirme.isEmpty && schluessel($0) == haupt) }
            for s in da.isEmpty ? Array(NSScreen.screens.prefix(1)) : da { soll.append((i, s)) } } }     // Bildschirm abgesteckt: Insel kommt auf den Hauptbildschirm
        for s in sichten where !soll.contains(where: { $0.0.id == s.id && schluessel($0.1) == s.schirm }) { s.schliessen() }
        sichten.removeAll { s in !soll.contains { $0.0.id == s.id && schluessel($0.1) == s.schirm } }
        for (i, b) in soll { if let s = sichten.first(where: { $0.id == i.id && $0.schirm == schluessel(b) }) { s.setze(i) } else { sichten.append(InselSicht(i, b)) } }
    }
    static func symbol() -> NSImage { let i = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in NSColor.black.setFill(); for r in [NSRect(x: 1.5, y: 2, width: 4, height: 10), NSRect(x: 7.5, y: 2, width: 9, height: 4), NSRect(x: 7.5, y: 12, width: 9, height: 4)] { NSBezierPath(roundedRect: r, xRadius: 1.7, yRadius: 1.7).fill() }; return true }; i.isTemplate = true; return i }
    func menuNeedsUpdate(_ m: NSMenu) { m.removeAllItems()
        for i in Lager.s.e.inseln { m.addItem(MenuPunkt(i.name, i.senkrecht ? "rectangle.portrait" : "rectangle", an: i.sichtbar) { Lager.aendere(i.id) { $0.sichtbar.toggle() } }) }
        m.addItem(.separator()); m.addItem(MenuPunkt("Neue Insel", "plus") { Fenster.s.zeigen(Lager.neue()) }); m.addItem(MenuPunkt("Einstellungen …", "gearshape") { Fenster.s.zeigen(nil) }); m.addItem(MenuPunkt((alleWeg ? "Alle einblenden" : "Alle ausblenden") + "   ⌃⌥I", alleWeg ? "eye" : "eye.slash") { [weak self] in self?.alle() })
        m.addItem(.separator()); m.addItem(MenuPunkt("Dockinseln beenden", "power") { NSApp.terminate(nil) }) }
}

@MainActor enum Probelauf { static func los(_ o: String) { Probe.gross(); Task { @MainActor in
    await Probe.warte(1.5); let frei = NSPoint(x: 640, y: 560); Probe.maus(frei); await Probe.warte(1)
    @MainActor func s(_ n: Int) -> InselSicht { App.s.sichten.first { $0.id == Lager.s.e.inseln[n].id }! }
    @MainActor func g(_ s: InselSicht, _ r: NSRect) -> NSPoint { let q = s.panel.convertToScreen(r); return NSPoint(x: q.midX, y: q.midY) }
    Probe.pruef("drei Inseln", App.s.sichten.count == 3); Probe.pruef("im Bild", App.s.sichten.allSatisfy { NSScreen.screens[0].frame.contains($0.panel.convertToScreen($0.leiste)) }, App.s.sichten.map { $0.panel.convertToScreen($0.leiste) })
    await Probe.foto(o, "01-start"); Probe.pruef("steht still", App.s.sichten.allSatisfy(\.steht))
    // Lupe waagerecht und senkrecht
    let a = s(0), e = a.elemente.filter { $0.ding.art == .app }[2]; a.messen = true; await Probe.gleite(g(a, e.r)); for _ in 0..<2 { await Probe.gleite(NSPoint(x: g(a, e.r).x + 110, y: g(a, e.r).y), .mouseMoved, 30); await Probe.gleite(g(a, e.r), .mouseMoved, 30) }; await Probe.warte(0.4); a.messen = false
    await Probe.foto(o, "02-lupe"); Probe.pruef("Lupe", e.r.width > a.T * 1.4, e.r.width / a.T); Probe.takt(a.bildzeiten); Probe.arbeit(a.arbeit)
    let c = s(2), ce = c.elemente.filter { $0.ding.art.gross }[1]; await Probe.gleite(g(c, ce.r)); await Probe.warte(0.5); await Probe.foto(o, "03-senkrecht"); Probe.pruef("Lupe senkrecht", ce.r.width > c.T * 1.4, ce.r.width / c.T); await Probe.gleite(frei); await Probe.warte(0.6); Probe.pruef("wieder klein", abs(ce.r.width - c.T) < 0.6)
    // Umsortieren, herausziehen
    let vor = Lager.s.e.inseln[0].dinge.map(\.id), p1 = g(a, a.elemente.filter { $0.ding.art == .app }[1].r); await Probe.ziehe(p1, NSPoint(x: p1.x + a.T * 2.4, y: p1.y), foto: (o, "04-ziehen")); let nach = Lager.s.e.inseln[0].dinge.map(\.id); Probe.pruef("umsortiert", vor != nach && Set(vor) == Set(nach)); await Probe.gleite(frei); await Probe.warte(0.5)
    let p2 = g(a, a.elemente.filter { $0.ding.art == .app }[1].r); await Probe.ziehe(p2, NSPoint(x: p2.x, y: p2.y + 150), foto: (o, "05-entfernen")); Probe.pruef("entfernt", Lager.s.e.inseln[0].dinge.count == vor.count - 1, Lager.s.e.inseln[0].dinge.count); Lager.zurueck(); await Probe.warte(0.6); Probe.pruef("zurückgenommen", Lager.s.e.inseln[0].dinge.map(\.id) == nach); await Probe.gleite(frei); await Probe.warte(0.4)
    // Verschieben am Griff
    if let q = a.elemente.first(where: { $0.ding.art == .griff }) { let p = g(a, q.r), y = Lager.s.e.inseln[0].y; await Probe.ziehe(p, NSPoint(x: p.x - 180, y: p.y + 160)); let i = Lager.s.e.inseln[0], b = a.panel.convertToScreen(a.leiste), h = NSScreen.screens[0].frame.height; Probe.pruef("verschoben", i.y > y + 0.1 && abs(b.midY - CGFloat(i.y) * h) < 3, "\(y) \(i.y) \(b)"); Lager.zurueck(); await Probe.gleite(frei); await Probe.warte(0.5) }
    // Einklappen
    if let q = a.elemente.first(where: { $0.ding.art == .pfeil }) { let l = a.leiste; await Probe.klick(g(a, q.r)); await Probe.gleite(frei); await Probe.warte(0.7); Probe.pruef("eingeklappt", a.leiste.width < a.T * 1.2 && abs(a.leiste.minX - l.minX) < 3, "\(l) \(a.leiste)"); await Probe.foto(o, "06-zu"); await Probe.klick(g(a, q.r)); await Probe.gleite(frei); await Probe.warte(0.7); Probe.pruef("ausgeklappt", abs(a.leiste.width - l.width) < 2) }
    // Effekte und Stile
    Lager.aendere(Lager.s.e.inseln[0].id) { $0.feuerwerk = true; $0.schnee = true; $0.groesse = 64 }; Lager.aendere(Lager.s.e.inseln[1].id) { $0.strahlen = true; $0.tonAn = true; $0.symbole = 1; $0.randFarbe = 0xD98A1F; $0.randDeckung = 0.8 }; Lager.aendere(Lager.s.e.inseln[2].id) { $0.symbole = 2; $0.stil = 2; $0.schnee = true }; await Probe.warte(6); await Probe.foto(o, "07-effekte"); await Probe.warte(5); await Probe.foto(o, "07-effekte3"); await Probe.warte(0.7); await Probe.foto(o, "07-effekte2"); Probe.pruef("Effekte ohne eigene Bilder", App.s.sichten.allSatisfy(\.steht))
    Lager.aendere(Lager.s.e.inseln[0].id) { $0.feuerwerk = false; $0.schnee = false; $0.dunkel = false; $0.symbole = 3; $0.symbolFarbe = 0x14787A }; Lager.aendere(Lager.s.e.inseln[2].id) { $0.schnee = false; $0.feuerwerk = true; $0.stil = 1; $0.dunkel = false; $0.symbole = 0 }; await Probe.warte(3); await Probe.foto(o, "08-hell")
    // Verstecken am Rand
    Lager.aendere(Lager.s.e.inseln[2].id) { $0.ebene = 2 }; await Probe.gleite(NSPoint(x: 600, y: 500)); await Probe.warte(1.3); Probe.pruef("versteckt sich", s(2).versteckt); await Probe.gleite(NSPoint(x: NSScreen.screens[0].frame.maxX - 1, y: NSScreen.screens[0].frame.midY)); await Probe.warte(0.7); Probe.pruef("kommt am Rand", !s(2).versteckt); await Probe.gleite(frei)
    // Neue Insel, Duplikat, viele Dinge
    let id = Lager.neue(wie: Lager.s.e.inseln[0]); await Probe.warte(0.5); Probe.pruef("dupliziert", App.s.sichten.count == 4); Lager.loesche(id); await Probe.warte(0.3)
    let n = Lager.neue(); let alle = (try? FileManager.default.contentsOfDirectory(atPath: "/System/Applications"))?.filter { $0.hasSuffix(".app") }.map { Ding(art: .app, pfad: "/System/Applications/" + $0) } ?? []; Lager.dazu(alle, n); await Probe.warte(3); if let v = App.s.sichten.first(where: { $0.id == n }) { let q = v.panel.convertToScreen(v.leiste); Probe.pruef("viele passen", q.minX >= 0 && q.maxX <= NSScreen.screens[0].frame.width, q) }; await Probe.foto(o, "09-viele"); Lager.loesche(n)
    for k in 0..<4 { Fenster.s.reiter = k; Fenster.s.zeigen(Lager.s.e.inseln[0].id); await Probe.warte(0.6); await Probe.foto(o, "10-fenster\(k)") }; Fenster.s.zeigen("hilfe"); await Probe.warte(0.5); await Probe.foto(o, "11-hilfe")
    NSApp.appearance = NSAppearance(named: .darkAqua); Fenster.s.reiter = 1; Fenster.s.zeigen(Lager.s.e.inseln[0].id); await Probe.warte(0.6); await Probe.foto(o, "12-dunkel")
    Lager.s.sichern(); Probe.pruef("gespeichert", (try? Data(contentsOf: Lager.s.datei)).flatMap { lies($0, Einst()) } == Lager.s.e); Probe.ende()
} } }

let arg = CommandLine.arguments; setlinebuf(stdout)
MainActor.assumeIsolated { let d = App(probe: arg.firstIndex(of: "--probelauf").map { arg[$0 + 1] }); App.s = d; NSApplication.shared.delegate = d; NSApp.setActivationPolicy(.accessory); withExtendedLifetime(d) { NSApp.run() } }
