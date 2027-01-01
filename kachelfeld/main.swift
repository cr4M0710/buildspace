// Kachelfeld – Start, Kürzel, Ecke, Trackpad-Geste.
import AppKit
import SwiftUI
import Carbon.HIToolbox

/// Erkennt das Zusammenziehen mit vier oder fünf Fingern. MultitouchSupport ist ein privates Apple-Framework und wird deshalb zur Laufzeit geladen; fehlt es, entfällt nur die Geste.
struct Kneifer { private var start = 0.0, feuer = false, n = 0
    /// +1 zusammengezogen, −1 gespreizt, 0 nichts
    mutating func bild(_ p: [(Double, Double)]) -> Int {
        guard p.count >= 4 else { start = 0; feuer = false; n = 0; return 0 }
        let x = p.map(\.0).reduce(0, +) / Double(p.count), y = p.map(\.1).reduce(0, +) / Double(p.count), w = p.map { hypot(($0.0 - x) * 1.55, $0.1 - y) }.reduce(0, +) / Double(p.count)
        if p.count != n { n = p.count; start = w; return 0 }; if feuer || start < 0.01 { return 0 }
        if w < start * 0.72, start > 0.14 { feuer = true; return 1 }; if w > start * 1.4, w > 0.18 { feuer = true; return -1 }; return 0 } }
@MainActor final class Trackpad { static let s = Trackpad(); private var k = Kneifer(), listen: [CFArray] = [], geraete: [UnsafeMutableRawPointer] = []; var tu: (Int) -> Void = { _ in }
    private typealias Ruf = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
    private static let lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_LAZY)
    private static func hol<T>(_ n: String, _ t: T.Type) -> T? { guard let lib, let s = dlsym(lib, n) else { return nil }; return unsafeBitCast(s, to: t) }
    static var da: Bool { hol("MTDeviceCreateList", (@convention(c) () -> Unmanaged<CFArray>?).self) != nil && hol("MTDeviceStart", (@convention(c) (UnsafeMutableRawPointer, Int32) -> Int32).self) != nil }
    private static let ruf: Ruf = { _, d, n, _, _ in guard n >= 3 || n == 0 else { return 0 }; var p: [(Double, Double)] = []
        if let d { for i in 0..<Int(n) { let q = d + i * 96, z = q.load(fromByteOffset: 20, as: Int32.self); if z == 3 || z == 4 { p.append((Double(q.load(fromByteOffset: 32, as: Float.self)), Double(q.load(fromByteOffset: 36, as: Float.self)))) } } }
        DispatchQueue.main.async { MainActor.assumeIsolated { let r = Trackpad.s.k.bild(p); if r != 0 { Trackpad.s.tu(r) } } }; return 0 }
    func an(_ ja: Bool) { if let h = Self.hol("MTDeviceStop", (@convention(c) (UnsafeMutableRawPointer) -> Int32).self) { geraete.forEach { _ = h($0) } }; geraete = []
        guard ja, let l = Self.hol("MTDeviceCreateList", (@convention(c) () -> Unmanaged<CFArray>?).self)?()?.takeRetainedValue(), let m = Self.hol("MTRegisterContactFrameCallback", (@convention(c) (UnsafeMutableRawPointer, Ruf) -> Void).self), let st = Self.hol("MTDeviceStart", (@convention(c) (UnsafeMutableRawPointer, Int32) -> Int32).self) else { return }
        listen.append(l); if listen.count > 4 { listen.removeFirst() }; for i in 0..<CFArrayGetCount(l) { if let r = CFArrayGetValueAtIndex(l, i) { let z = UnsafeMutableRawPointer(mutating: r); geraete.append(z); m(z, Self.ruf); _ = st(z, 0) } } } }

@MainActor final class App: NSObject, NSApplicationDelegate, NSMenuDelegate { let probe: String?; private var punkt: NSStatusItem!, eckeSeit: Date?, eckeFertig = false
    init(probe: String?) { self.probe = probe }
    func applicationDidFinishLaunching(_ n: Notification) {
        if probe == nil, schonOffen() { NSApp.terminate(nil); return }
        let ereignis = NSAppleEventManager.shared().currentAppleEvent, anmeldung = ereignis?.eventID == AEEventID(kAEOpenApplication) && ereignis?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
        Lager.los(probe: probe != nil); hauptmenue("Kachelfeld"); punkt = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength); punkt.button?.image = NSImage(systemSymbolName: "square.grid.3x3.fill", accessibilityDescription: "Kachelfeld"); let m = NSMenu(); m.delegate = self; punkt.menu = m
        Lager.fertig = { Feld.s.neuLaden(); Bilder.vorladen() }
        Lager.s.geaendert = { [weak self] alt in let e = Lager.s.e; if alt.symbole != e.symbole || alt.symbolFarbe != e.symbolFarbe { Feld.s.bilderNeu(); Bilder.vorladen() }; if alt.taste != e.taste || alt.geste != e.geste { self?.eingabe() } }
        Kuerzel.tu = { Feld.s.umschalten() }; Trackpad.s.tu = { if $0 > 0 { Feld.s.zeige() } else { Feld.s.zu() } }; eingabe()
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { n in let p = (n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier; MainActor.assumeIsolated { if let p, let a = Lager.bestand.values.first(where: { $0.kennung == p }) { Lager.benutzt(a.pfad) } } }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { nach(2) { self?.eingabe() } } }
        NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { [weak self] _ in MainActor.assumeIsolated { self?.ecke() } }
        if let p = probe { Probelauf.los(p) } else if !Lager.s.e.begruesst { Lager.s.e.begruesst = true; Fenster.s.zeigen(2) } else if !anmeldung { nach(0.3) { Feld.s.zeige() } }
    }
    private func eingabe() { let t = TASTEN[min(max(Lager.s.e.taste, 0), TASTEN.count - 1)]; Kuerzel.setze(t.1, t.2); Trackpad.s.an(Lager.s.e.geste && probe == nil) }
    private func ecke() { let n = Lager.s.e.ecke; guard n > 0, NSEvent.pressedMouseButtons == 0 else { return }; let p = NSEvent.mouseLocation; guard let f = NSScreen.screens.first(where: { $0.frame.insetBy(dx: -1, dy: -1).contains(p) })?.frame else { return }
        let drin = (n % 2 == 1 ? p.x <= f.minX + 3 : p.x >= f.maxX - 3) && (n <= 2 ? p.y >= f.maxY - 3 : p.y <= f.minY + 3)
        if !drin { eckeSeit = nil; eckeFertig = false; return }; if eckeSeit == nil, !eckeFertig { eckeSeit = Date(); nach(0.16) { [weak self] in guard let self, self.eckeSeit != nil else { return }; self.eckeFertig = true; self.eckeSeit = nil; Feld.s.umschalten() } } }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows f: Bool) -> Bool { Feld.s.umschalten(); return false }
    func applicationWillTerminate(_ n: Notification) { if probe == nil { Lager.s?.sichern() } }
    func menuNeedsUpdate(_ m: NSMenu) { m.removeAllItems(); let t = TASTEN[min(max(Lager.s.e.taste, 0), TASTEN.count - 1)]; m.addItem(MenuPunkt("Kachelfeld öffnen" + (t.1 == nil ? "" : "   " + t.0), "square.grid.3x3.fill") { nach(0.1) { Feld.s.zeige() } }); m.addItem(MenuPunkt("Apps automatisch ordnen …", "sparkles") { Fenster.s.zeigen(1) }); m.addItem(MenuPunkt("Einstellungen …", "gearshape") { Fenster.s.zeigen(0) }); m.addItem(.separator()); m.addItem(MenuPunkt("Kachelfeld beenden", "power") { NSApp.terminate(nil) }) }
}

@MainActor enum Probelauf { static func los(_ o: String) { Probe.gross(); Task { @MainActor in let P = Probe.self, f = Feld.s
    for (a, b) in [("2+3*4", "14"), ("3,5·(12+4)", "56"), ("19%·250", "47,5"), ("2^10", "1.024"), ("0,1+0,2", "0,3"), ("√81", "9"), ("-4^2", "-16"), ("10/4", "2,5")] { P.pruef("Rechnen \(a)", Rechner.rechne(a) == b, Rechner.rechne(a) ?? "nil") }; for a in ["1/0", "Mail", "42", "2+", "(1+2", "-5", "2..3+1"] { P.pruef("kein Ergebnis \(a)", Rechner.rechne(a) == nil, Rechner.rechne(a) ?? "") }
    do { var k = Kneifer(); func b(_ w: Double, _ n: Int) -> [(Double, Double)] { var l: [(Double, Double)] = []; for i in 0..<n { let t: Double = Double(i) * 1.5, x: Double = 0.5 + w * cos(t) / 1.55, y: Double = 0.5 + w * sin(t); l.append((x, y)) }; return l }; var r: [Int] = []; for i in 0...20 { r.append(k.bild(b(0.34 - 0.011 * Double(i), 5))) }; P.pruef("Geste zusammen, genau einmal", r.filter { $0 == 1 }.count == 1 && !r.contains(-1)); _ = k.bild([]); r = []; for i in 0...20 { r.append(k.bild(b(0.12 + 0.01 * Double(i), 4))) }; P.pruef("Geste auseinander", r.filter { $0 == -1 }.count == 1 && !r.contains(1)); _ = k.bild([]); r = []; for i in 0...20 { r.append(k.bild(b(0.34 - 0.011 * Double(i), 3))) }; P.pruef("drei Finger tun nichts", r.allSatisfy { $0 == 0 }); P.pruef("Trackpad-Zugriff vorhanden", Trackpad.da) }
    await P.warte(2.5); let n0 = Lager.bestand.count; print("Apps: \(n0), Seiten: \(Lager.s.e.seiten.count)"); P.pruef("Apps gefunden", n0 > 25, n0); for p in ["/System/Applications/Notes.app", "/System/Applications/Mail.app", "/System/Applications/Calendar.app", "/System/Applications/Photos.app", "/Applications/Safari.app"] { Lager.benutzt(p) }
    @MainActor func namen() -> [String] { Lager.s.e.seiten.flatMap { $0 }.flatMap { $0.apps ?? [$0.id] } }
    P.maus(NSPoint(x: 30, y: 300)); f.zeige(); f.messen = true; await P.warte(0.05); await P.foto(o, "00-auf"); await P.warte(1.6); f.messen = false; await P.foto(o, "01-feld"); P.takt(f.bildzeiten); P.arbeit(f.arbeit); P.pruef("offen und still", f.panel.isVisible && f.steht, f.steht); P.pruef("Suchfeld aktiv", f.panel.isKeyWindow && f.suche.currentEditor() != nil)
    f.bildzeiten = []; f.arbeit = []; f.messen = true; f.geh(1); await P.warte(0.16); await P.foto(o, "02-blaettern"); await P.warte(0.8); f.messen = false; P.pruef("zweite Seite", f.seite == 1); P.takt(f.bildzeiten); P.arbeit(f.arbeit); await P.foto(o, "02-seite2"); f.geh(0); await P.warte(0.8)
    // Suche
    P.taste(45); P.taste(31); await P.warte(0.7); P.pruef("Tippen sucht", f.treffer?.isEmpty == false && f.suche.stringValue.lowercased() == "no", f.suche.stringValue); await P.foto(o, "03-suche"); P.taste(53); await P.warte(0.5); P.pruef("Esc leert", f.treffer == nil && f.offenJetzt)
    for (t, n) in [("3,5·(12+4)", "04-rechnen"), ("Pythagoras Beweis", "05-fragen")] { f.suche.stringValue = t; f.controlTextDidChange(Notification(name: .init("x"), object: f.suche)); await P.warte(0.6); await P.foto(o, n) }; f.suche.stringValue = ""; f.controlTextDidChange(Notification(name: .init("x"), object: f.suche)); await P.warte(0.6)
    // Umsortieren, Ordner bauen
    let l = f.seiten[0].map(\.id), a = f.mitte(l[1])!, b = f.mitte(l[4])!; await P.ziehe(a, NSPoint(x: b.x + 62, y: b.y), halt: 0.6); P.pruef("umsortiert", f.seiten[0].map(\.id) != l && Set(f.seiten[0].map(\.id)) == Set(l)); await P.warte(0.4)
    let m = f.seiten[0].map(\.id); await P.ziehe(f.mitte(m[2])!, f.mitte(m[10])!, halt: 0.6, foto: (o, "06-ziehen")); await P.warte(0.9); let ord = f.seiten[0].first { $0.istOrdner }; P.pruef("Ordner angelegt", ord?.apps?.count == 2 && ord!.apps!.contains(m[2]) && ord!.apps!.contains(m[10]), f.seiten[0].filter(\.istOrdner)); P.pruef("Ordner offen", f.offen == ord?.id); await P.foto(o, "07-ordner-neu"); P.taste(53); await P.warte(0.2); P.taste(53); await P.warte(0.7); P.pruef("Ordner zu", f.offen == nil && f.offenJetzt); P.pruef("keine App verloren", Set(namen()).count == n0 && namen().count == n0, "\(namen().count) von \(n0)")
    // App aus dem Ordner ziehen
    if let ord { f.oeffneOrdner(ord.id); await P.warte(0.7); let x = ord.apps![0]; if let q = f.mitte(x) { await P.ziehe(q, { let r = f.seiten[0].map(\.id), u = f.mitte(r[28])!, v = f.mitte(r[29])!; return NSPoint(x: (u.x + v.x) / 2, y: 92) }(), halt: 0.8) }; P.pruef("App herausgezogen, Ordner löst sich auf", f.seiten.flatMap { $0 }.contains { $0.id == x } && !f.seiten.flatMap { $0 }.contains(where: \.istOrdner)); P.pruef("keine App verloren 2", Set(namen()).count == n0 && namen().count == n0, "\(namen().count) von \(n0)") }
    // Auf die nächste Seite ziehen
    await P.warte(0.5); if f.seiten.count > 1 { let x = f.seiten[0][3].id; if let q = f.mitte(x) { await P.ziehe(q, NSPoint(x: f.panel.frame.maxX - 20, y: q.y), halt: 0.75) }; P.pruef("auf Seite 2 gezogen", f.seiten[1].contains { $0.id == x }, f.seite); f.geh(0); await P.warte(0.6) }
    await P.klick(NSPoint(x: 18, y: 380)); await P.warte(0.6); P.pruef("Klick daneben schließt", !f.offenJetzt && !f.panel.isVisible)
    // Ordnen
    let vor = Lager.s.e.seiten; Fenster.s.zeigen(1); await P.warte(1); await P.foto(o, "08-ordnen"); Lager.ordne(Lager.vorschlag(frei: true)); Fenster.s.win?.orderOut(nil); f.zeige(); await P.warte(1.2); await P.foto(o, "09-geordnet"); P.pruef("alle Apps einsortiert", Set(namen()).count == n0 && namen().count == n0, namen().count)
    if let g = f.seiten[0].filter(\.istOrdner).max(by: { $0.apps!.count < $1.apps!.count }), let q = f.mitte(g.id) { await P.klick(q); await P.warte(0.7); P.pruef("großer Ordner", f.offen == g.id); await P.foto(o, "10-ordner"); f.ordnerZu(); await P.warte(0.6) }
    print("Gruppen: " + Lager.vorschlag(frei: false).gruppen.map { "\($0.name) \($0.apps!.count)" }.joined(separator: ", ")); for a in Lager.bestand.values where a.art == "Weitere" { print("  Weitere: \(a.name) \(a.kennung)") }
    Lager.ordnenZurueck(); f.neuLaden(); P.pruef("Ordnen rückgängig", Lager.s.e.seiten == vor); await P.warte(0.6)
    for (s, n) in [(1, "11-rauch"), (2, "12-punkte"), (3, "13-farbe")] { Lager.s.e.symbole = s; if s == 2 { Lager.s.e.grund = 1; Lager.s.e.namen = 2 }; if s == 3 { Lager.s.e.grundFarbe = 0xF4F5F2; Lager.s.e.namen = 0; Lager.s.e.symbolFarbe = 0x14787A }; f.neuLaden(); await P.warte(2.2); await P.foto(o, n) }
    Lager.dichte(0); f.neuLaden(); await P.warte(0.9); await P.foto(o, "14-kompakt"); Lager.s.e.grund = 0; Lager.s.e.symbole = 0; Lager.dichte(2); f.neuLaden(); await P.warte(1.2); await P.foto(o, "15-geraeumig"); P.pruef("nichts verloren", Set(namen()).count == n0); f.zu(); await P.warte(0.5)
    Lager.s.e.symbole = 1; for k in [0, 2, 3] { Fenster.s.zeigen(k); await P.warte(0.9); await P.foto(o, "16-fenster\(k)") }; NSApp.appearance = NSAppearance(named: .darkAqua); Fenster.s.zeigen(0); await P.warte(0.6); await P.foto(o, "17-dunkel")
    Lager.s.sichern(); P.pruef("gespeichert", (try? Data(contentsOf: Lager.s.datei)).flatMap { lies($0, Einst()) } == Lager.s.e); P.ende()
} } }

let arg = CommandLine.arguments; setlinebuf(stdout)
MainActor.assumeIsolated { let d = App(probe: arg.firstIndex(of: "--probelauf").map { arg[$0 + 1] }); NSApplication.shared.delegate = d; NSApp.setActivationPolicy(.accessory); withExtendedLifetime(d) { NSApp.run() } }
