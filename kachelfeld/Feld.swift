// Kachelfeld – die Vollbild-Ansicht: Raster, Seiten, Ordner, Suche, Ziehen.
import AppKit
import SwiftUI
import QuartzCore

final class FeldPanel: NSPanel { override var canBecomeKey: Bool { true }; override var canBecomeMain: Bool { false }; var taste: (NSEvent) -> Bool = { _ in false }
    override func performKeyEquivalent(with e: NSEvent) -> Bool { taste(e) || super.performKeyEquivalent(with: e) } }
@MainActor final class Zustand: ObservableObject { @Published var zuletzt: [String] = []; @Published var bilder: [String: CGImage] = [:]; @Published var antwort: String?; @Published var leer: String?; @Published var kopiert = false; @Published var seiten = 1; @Published var seite = 0; @Published var hell = true }

@MainActor final class Kachel { let id: String; var ordner: Bool; let bild = CALayer(), text = CATextLayer(); var marke: CALayer?, markeT = "", schl = ""
    var x = Feder(0), y = Feder(0), s = Feder(0.6, 1), o = Feder(0), druck = Feder(1); var neu = true
    init(_ id: String, _ ordner: Bool) { self.id = id; self.ordner = ordner; bild.contentsGravity = .resizeAspect; bild.minificationFilter = .trilinear; bild.actions = ["contents": NSNull()]; text.alignmentMode = .center; text.truncationMode = .end; text.actions = ["contents": NSNull(), "hidden": NSNull()]; text.shadowColor = .black; text.shadowOpacity = 0.35; text.shadowRadius = 2; text.shadowOffset = CGSize(width: 0, height: -0.5) }
    var ruht: Bool { x.ruht && y.ruht && s.ruht && o.ruht && druck.ruht } }

@MainActor final class Feld: NSView, NSTextFieldDelegate, NSWindowDelegate {
    static let s = Feld()
    let panel = FeldPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false), z = Zustand(), suche = NSTextField()
    private let unscharf = NSVisualEffectView(), farbe = CAGradientLayer(), farbV = NSView(), ordnerV = NSView(), welt = Durch(), bahn = CALayer(), ring = CALayer()
    private var ordnerGlas = NSView(), pille = NSView(), unter: NSHostingView<Unter>!, punkte: NSHostingView<Punkte>!, ecke: NSHostingView<Ecke>!; let titel = NSTextField()
    private(set) var kacheln: [String: Kachel] = [:]; private(set) var seiten: [[Platz]] = [], offen: String?, treffer: [String]?, offenJetzt = false
    private(set) var seite = 0 { didSet { if z.seite != seite { z.seite = seite } } }
    private var scroll = Feder(0), auf = Feder(0), ordnerDa = Feder(0), ordnerVon = NSRect.zero, ordnerR = NSRect.zero, wahl: String?, ueber: String?, menue = false
    private var takt: CADisplayLink?, letzte: CFTimeInterval = 0, W: CGFloat = 1, H: CGFloat = 1, cw: CGFloat = 1, ch: CGFloat = 1, G: CGFloat = 80, links: CGFloat = 0, oben: CGFloat = 0
    var bildzeiten: [Double] = [], arbeit: [Double] = [], messen = false; var steht: Bool { takt?.isPaused ?? true }
    private var e: Einst { Lager.s.e }

    init() {
        super.init(frame: .zero); wantsLayer = true
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.hidesOnDeactivate = false; panel.isReleasedWhenClosed = false; panel.animationBehavior = .none; panel.acceptsMouseMovedEvents = true; panel.delegate = self
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 2); panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]; panel.contentView = self; panel.appearance = NSAppearance(named: .darkAqua)
        unscharf.material = .fullScreenUI; unscharf.blendingMode = .behindWindow; unscharf.state = .active; farbV.wantsLayer = true; farbV.layer?.addSublayer(farbe)
        welt.wantsLayer = true; ordnerV.wantsLayer = true; ordnerV.alphaValue = 0
        for v in [unscharf, farbV, ordnerV, welt] { addSubview(v) }; welt.layer?.addSublayer(bahn); bahn.anchorPoint = .zero; bahn.addSublayer(ring); ring.cornerCurve = .continuous; ring.backgroundColor = CGColor(gray: 1, alpha: 0.16); ring.opacity = 0
        ordnerGlas = glasAnsicht(38); ordnerV.addSubview(ordnerGlas)
        pille = glasAnsicht(21); addSubview(pille); for t in [suche, titel] { t.isBordered = false; t.drawsBackground = false; t.focusRingType = .none; t.textColor = .white; t.delegate = self; t.cell?.usesSingleLineMode = true; addSubview(t) }
        suche.font = .systemFont(ofSize: 16, weight: .medium); suche.placeholderAttributedString = NSAttributedString(string: "Suchen, rechnen oder fragen", attributes: [.foregroundColor: NSColor.white.withAlphaComponent(0.6), .font: NSFont.systemFont(ofSize: 16, weight: .regular)]); suche.setAccessibilityLabel("Suchen")
        titel.font = .systemFont(ofSize: 24, weight: .bold); titel.alignment = .center; titel.isHidden = true; titel.setAccessibilityLabel("Name des Ordners")
        unter = NSHostingView(rootView: Unter(z: z, tu: { [weak self] in self?.starte($0) }, web: { [weak self] in self?.frage(false) }, claude: { [weak self] in self?.frage(true) })); punkte = NSHostingView(rootView: Punkte(z: z) { [weak self] in self?.geh($0) }); ecke = NSHostingView(rootView: Ecke(ordnen: { [weak self] in self?.zu(); Fenster.s.zeigen(1) }, einst: { [weak self] in self?.zu(); Fenster.s.zeigen(0) }))
        for v in [unter!, punkte!, ecke!] as [NSView] { addSubview(v) }; unter.sizingOptions = []; punkte.sizingOptions = []; ecke.sizingOptions = []
        panel.taste = { [weak self] e in self?.kuerzel(e) ?? false }
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeAlways, .inVisibleRect], owner: self)); setAccessibilityElement(true); setAccessibilityRole(.group); setAccessibilityLabel("Kachelfeld")
    }
    required init?(coder: NSCoder) { fatalError() }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }

    // MARK: Auf und zu
    func umschalten() { offenJetzt ? zu() : zeige() }
    func zeige(seite n: Int = 0) {
        guard !offenJetzt else { return }; offenJetzt = true
        let p = NSEvent.mouseLocation, s = NSScreen.screens.first { $0.frame.contains(p) } ?? NSScreen.screens[0]
        suche.stringValue = ""; treffer = nil; offen = nil; wahl = nil; ueber = nil; zug = nil; z.antwort = nil; z.leer = nil; titel.isHidden = true; ordnerDa = Feder(0); ordnerV.alphaValue = 0
        panel.setFrame(s.frame, display: false); masse(); seiten = e.seiten; seite = min(n, max(0, seiten.count - 1)); scroll = Feder(CGFloat(seite)); aussehen(); aufbauen(); for k in kacheln.values { k.x.sofort(); k.y.sofort(); k.s.sofort(); k.o.sofort() }
        if takt == nil { takt = displayLink(target: self, selector: #selector(bild)); takt?.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120); takt?.add(to: .main, forMode: .common) }
        auf = Feder(ruhig ? 1 : 0, 1); panel.alphaValue = ruhig ? 1 : 0; panel.makeKeyAndOrderFront(nil); panel.makeFirstResponder(suche); wecken()
        Lager.einlesen { [weak self] in self?.neuLaden() }; zaehlerLesen()
    }
    func zu() { guard offenJetzt else { return }; if zug != nil { lass() }; titelFertig(); offenJetzt = false; auf.ziel = 0; if ruhig { auf.sofort() }; wecken() }
    func windowDidResignKey(_ n: Notification) { if !menue, offenJetzt, NSApp.modalWindow == nil { zu() } }
    func neuLaden() { guard offenJetzt, zug == nil else { return }; seiten = e.seiten; seite = min(seite, seiten.count - 1); scroll.ziel = CGFloat(seite); if let o = offen, platz(o) == nil { ordnerZu() }; if let t = treffer, !t.isEmpty { treffer = Lager.finde(suche.stringValue) }; aussehen(); masse(); aufbauen() }

    private func masse() {
        W = panel.frame.width; H = panel.frame.height; let b = NSRect(x: 0, y: 0, width: W, height: H); frame = b; for v in [unscharf, farbV, welt] as [NSView] { v.frame = b }; farbe.frame = b
        let kopf = H * 0.05 + 44 + 62, fuss: CGFloat = max(58, H * 0.075), e = e; let bw = min(W * 0.88, H * 1.72), bh = H - kopf - fuss
        cw = bw / CGFloat(e.spalten); ch = bh / CGFloat(e.zeilen); links = (W - bw) / 2; oben = H - kopf; G = floor(min(cw * 0.66, ch * (e.namen == 2 ? 0.76 : 0.66), 128))
        let sy = H - H * 0.05 - 42; pille.frame = NSRect(x: W / 2 - 220, y: sy, width: 440, height: 42); setzeEcke(pille, 21); suche.frame = NSRect(x: W / 2 - 198, y: sy + 10, width: 396, height: 22)
        unter.frame = NSRect(x: W / 2 - 340, y: sy - 58, width: 680, height: 50); punkte.frame = NSRect(x: W / 2 - 200, y: fuss / 2 - 15, width: 400, height: 30); ecke.frame = NSRect(x: W - 128, y: fuss / 2 - 20, width: 108, height: 40)
    }
    private func aussehen() {
        let e = e; if e.grund == 1 { let c = NSColor(hex: e.grundFarbe); farbe.colors = [c.cgColor, (c.blended(withFraction: 0.35, of: .black) ?? c).cgColor]; z.hell = c.usingColorSpace(.sRGB)!.brightnessComponent < 0.8 || c.saturationComponent > 0.4 } else { let a = CGFloat(e.dunkel); farbe.colors = [CGColor(gray: 0.02, alpha: a * 0.8), CGColor(gray: 0.02, alpha: min(1, a * 1.25))]; z.hell = true }
        farbe.startPoint = CGPoint(x: 0.5, y: 1); farbe.endPoint = CGPoint(x: 0.5, y: 0); unscharf.isHidden = e.grund == 1; z.seiten = max(1, seiten.count); z.zuletzt = e.zuletztAn ? Array(e.zuletzt.filter { Lager.bestand[$0] != nil && !e.versteckt.contains($0) }.prefix(7)) : []
        panel.appearance = NSAppearance(named: z.hell ? .darkAqua : .aqua); let f: NSColor = z.hell ? .white : NSColor(hex: 0x17191E); suche.textColor = f; titel.textColor = f; suche.placeholderAttributedString = NSAttributedString(string: "Suchen, rechnen oder fragen", attributes: [.foregroundColor: f.withAlphaComponent(0.6), .font: NSFont.systemFont(ofSize: 16, weight: .regular)]); ring.backgroundColor = f.withAlphaComponent(0.16).cgColor
        for p in z.zuletzt where z.bilder[p] == nil { Bilder.hole(p) { [weak self] b in self?.z.bilder[p] = b } }
    }
    func bilderNeu() { z.bilder = [:]; for k in kacheln.values { k.schl = "" }; if offenJetzt { aussehen(); aufbauen() } }

    // MARK: Anordnung
    private func platz(_ id: String) -> Platz? { for s in seiten { if let p = s.first(where: { $0.id == id }) { return p } }; return nil }
    private func ort(_ id: String) -> (Int, Int)? { for (a, s) in seiten.enumerated() { if let b = s.firstIndex(where: { $0.id == id }) { return (a, b) } }; return nil }
    private func slot(_ p: Int, _ i: Int) -> NSPoint { let n = e.spalten; return NSPoint(x: CGFloat(p) * W + links + (CGFloat(i % n) + 0.5) * cw, y: oben - (CGFloat(i / n) + 0.5) * ch + (e.namen == 2 ? 0 : 10)) }
    private struct OrdnerRaster { var n = 4, z = 1, w: CGFloat = 1, h: CGFloat = 1, r = NSRect.zero, f: CGFloat = 1 }
    private func raster(_ anzahl: Int) -> OrdnerRaster {
        var o = OrdnerRaster(); o.n = min(e.spalten, max(4, Int(ceil(sqrt(Double(anzahl) * 1.7))))); o.z = max(1, Int(ceil(Double(anzahl) / Double(o.n)))); let platzH = H * 0.66; o.w = cw * 0.98; o.h = ch; if CGFloat(o.z) * o.h > platzH { o.f = max(0.45, platzH / (CGFloat(o.z) * o.h)); o.h *= o.f; o.w *= max(0.75, o.f) }
        let b = CGFloat(o.n) * o.w + 56, h = CGFloat(o.z) * o.h + 52; o.r = NSRect(x: (W - b) / 2, y: (H - h) / 2 - H * 0.045, width: b, height: h); return o
    }
    private func inOrdner(_ i: Int, _ o: OrdnerRaster) -> NSPoint { NSPoint(x: CGFloat(seite) * W + o.r.minX + 28 + (CGFloat(i % o.n) + 0.5) * o.w, y: o.r.maxY - 26 - (CGFloat(i / o.n) + 0.5) * o.h + (e.namen == 2 ? 0 : 10 * o.f)) }
    private func kachel(_ id: String, _ ordner: Bool) -> Kachel { if let k = kacheln[id] { return k }; let k = Kachel(id, ordner); bahn.addSublayer(k.bild); bahn.addSublayer(k.text); kacheln[id] = k; return k }

    func aufbauen() {
        var da = Set<String>(); let trefferR = Dictionary((treffer ?? []).enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a }), sucht = treffer != nil
        func stell(_ k: Kachel, _ p: NSPoint, _ s: CGFloat, _ o: CGFloat) { if k.neu { k.neu = false; k.x = Feder(p.x); k.y = Feder(p.y); k.s = Feder(s); k.o = Feder(0, o) }; if k === zug { k.o.ziel = 1; k.s.ziel = 1; return }; k.x.ziel = p.x; k.y.ziel = p.y; k.s.ziel = s; k.o.ziel = o }
        func app(_ id: String, _ p: NSPoint, _ s: CGFloat, _ o: CGFloat) { let k = kachel(id, false); da.insert(id)
            if sucht { if let i = trefferR[id], i < e.fach { if k.o.x < 0.05 { k.x.x = slot(seite, i).x; k.y.x = slot(seite, i).y; k.s.x = 0.8 }; stell(k, slot(seite, i), 1, 1) } else { stell(k, NSPoint(x: k.x.x, y: k.y.x), 0.85, 0) } } else { stell(k, p, s, o) } }
        var rahmen = NSRect.zero; if let o = offen, let n = platz(o)?.apps?.count { rahmen = raster(n).r; rahmen.origin.x += CGFloat(seite) * W; ordnerR = raster(n).r }
        for (a, s) in seiten.enumerated() { for (b, p) in s.enumerated() { let q = slot(a, b), rest: CGFloat = offen == nil ? 1 : rahmen.insetBy(dx: -G * 0.4, dy: -G * 0.6).contains(q) ? 0 : 0.16
            if let apps = p.apps { let k = kachel(p.id, true); da.insert(p.id); stell(k, q, offen == p.id ? 1.3 : 1, sucht || offen == p.id ? 0 : rest); let r = raster(apps.count)
                for (i, x) in apps.enumerated() { if offen == p.id { app(x, inOrdner(i, r), max(0.62, r.f), 1) } else { app(x, q, 0.24, 0) } } } else { app(p.id, q, 1, rest) } } }
        for (id, k) in kacheln where !da.contains(id) { k.bild.removeFromSuperlayer(); k.text.removeFromSuperlayer(); k.marke?.removeFromSuperlayer(); kacheln[id] = nil }
        for k in kacheln.values { zeichne(k) }
        z.seiten = max(1, seiten.count); punkte.isHidden = sucht || offen != nil; unter.isHidden = offen != nil; if let w = wahl, !sichtbar().contains(w) { wahl = sucht ? treffer?.first : nil }
        setAccessibilityChildren([suche] + sichtbar().compactMap { kacheln[$0] }.map { k in let n = Knoten(); n.tu = { [weak self] in self?.starte(k.id) }; n.setAccessibilityRole(.button); n.setAccessibilityLabel(k.ordner ? "Ordner \(platz(k.id)?.name ?? "")" : Lager.name(k.id)); n.setAccessibilityParent(self); n.lage = { [weak self, weak k] in guard let self, let k else { return .zero }; return self.panel.convertToScreen(self.kasten(k)) }; return n })
        wecken()
    }
    private func zeichne(_ k: Kachel) {
        let e = e, dichte = panel.screen?.backingScaleFactor ?? 2
        let name = k.ordner ? (platz(k.id)?.name ?? "") : Lager.name(k.id); if k.text.string as? String != name { k.text.string = name }
        k.text.contentsScale = dichte; k.text.font = NSFont.systemFont(ofSize: 13, weight: .medium); k.text.fontSize = G > 90 ? 13.5 : 12.5; k.text.foregroundColor = (z.hell ? NSColor.white : NSColor(hex: 0x17191E)).cgColor; k.text.shadowOpacity = z.hell ? 0.35 : 0
        if k.ordner { let a = Array((platz(k.id)?.apps ?? []).prefix(9)), s = "\(a)\(e.symbole)\(e.symbolFarbe)\(z.hell)"; if s != k.schl { k.schl = s; var b: [String: CGImage] = [:]; for p in a { Bilder.hole(p) { [weak self, weak k] i in b[p] = i; if b.count == a.count, let k, k.schl == s { k.bild.contents = Bilder.ordner(a.compactMap { b[$0] }, self?.z.hell ?? true) } } } } }
        else { let s = "\(e.symbole)\(e.symbolFarbe)"; if s != k.schl { k.schl = s; Bilder.hole(k.id) { [weak k] i in if let k, k.schl == s { k.bild.contents = i } } } }
        let t = !e.zaehler ? "" : k.ordner ? { let n = (platz(k.id)?.apps ?? []).compactMap { zaehler[$0].flatMap { Int($0) } }.reduce(0, +); return n > 0 ? "\(n)" : "" }() : zaehler[k.id] ?? ""
        if t != k.markeT { k.markeT = t; k.marke?.removeFromSuperlayer(); k.marke = nil; if !t.isEmpty, let c = rendern(Text(t).font(.system(size: 14, weight: .bold)).foregroundStyle(.white).padding(.horizontal, 7).frame(minWidth: 25, minHeight: 25).background(Capsule().fill(Color(hex: 0xD93A2B))).fixedSize()) { let m = CALayer(); m.contents = c; m.bounds = CGRect(x: 0, y: 0, width: c.width / 3, height: c.height / 3); bahn.addSublayer(m); k.marke = m } }
    }
    private var zaehler: [String: String] = [:]
    private func zaehlerLesen() { guard e.zaehler else { zaehler = [:]; return }; DispatchQueue.global(qos: .utility).async { let r = dockZaehler(); DispatchQueue.main.async { MainActor.assumeIsolated { let k = Dictionary(r.map { (AppKennung.von($0.key), $0.value) }, uniquingKeysWith: { a, _ in a }); var n: [String: String] = [:]; for a in Lager.bestand.values { if let t = k[a.kennung] { n[a.pfad] = t } }; if n != self.zaehler { self.zaehler = n; if self.offenJetzt { self.aufbauen() } } } } } }

    // MARK: Ein Bild
    func wecken() { voll = true; if takt?.isPaused == true { takt?.isPaused = false; letzte = 0 } }
    private func kasten(_ k: Kachel) -> NSRect { let g = G * k.s.x; return NSRect(x: k.x.x - scroll.x * W - g / 2, y: k.y.x - g / 2, width: g, height: g) }
    @objc private func bild(_ link: CADisplayLink) {
        let t0 = CACurrentMediaTime(); defer { if messen { arbeit.append(CACurrentMediaTime() - t0) } }; if messen { bildzeiten.append(t0) }
        let jetzt = link.targetTimestamp, dt = CGFloat(letzte == 0 ? 1.0 / 120 : min(jetzt - letzte, 0.05)); letzte = jetzt; let schnell = ruhig; var ruht = true
        func f(_ x: inout Feder, _ d: CGFloat, _ b: CGFloat) { if x.ruht, x.x == x.ziel { return }; if schnell { x.sofort() } else { x.schritt(dt, dauer: d, federn: b) }; if !x.ruht { ruht = false } }
        f(&auf, auf.ziel > 0.5 ? 0.34 : 0.22, 0); f(&ordnerDa, 0.36, offen != nil ? 0.1 : 0); if !wischt { f(&scroll, 0.42, 0) } else { ruht = false }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        let m = auf.ziel > 0.5 ? 1.14 - 0.14 * auf.x : 1 + 0.07 * (1 - auf.x), mx = W / 2, my = H / 2
        panel.alphaValue = min(1, max(0, auf.x)); welt.layer?.sublayerTransform = CATransform3DTranslate(CATransform3DScale(CATransform3DMakeTranslation(mx, my, 0), m, m, 1), -mx, -my, 0)
        bahn.position = CGPoint(x: -scroll.x * W, y: 0)
        if zug != nil { zieheHin() }
        for k in kacheln.values {
            if k.ruht, k !== zug, !voll { continue }
            if k !== zug { f(&k.x, 0.4, 0.08); f(&k.y, 0.4, 0.08) }; f(&k.s, 0.34, 0.14); f(&k.o, 0.26, 0); f(&k.druck, 0.2, 0.2)
            let o = min(1, max(0, k.o.x)), g = G * 1.14 * k.s.x * k.druck.x * (merge?.id == k.id ? 1.14 : 1) * (k === zug ? 1.1 : 1), aus = o < 0.004; k.bild.isHidden = aus
            k.bild.bounds = CGRect(x: 0, y: 0, width: g, height: g); k.bild.position = CGPoint(x: k.x.x, y: k.y.x); k.bild.opacity = Float(o); k.bild.zPosition = k === zug ? 50 : 0
            let hell = e.namen == 0 || (e.namen == 1 && (ueber == k.id || wahl == k.id)); k.text.isHidden = aus || !hell || k === zug || k.s.x < 0.5; let tw = min(cw - 8, 190) * (k.s.ziel < 1 ? max(0.75, k.s.ziel) : 1); k.text.frame = CGRect(x: k.x.x - tw / 2, y: k.y.x - G * k.s.x * 0.5 - 24, width: tw, height: 18); k.text.opacity = Float(o)
            if let q = k.marke { q.position = CGPoint(x: k.x.x + G * k.s.x * 0.42, y: k.y.x + G * k.s.x * 0.42); q.opacity = Float(o); q.isHidden = aus; q.zPosition = k === zug ? 51 : 1 }
        }
        voll = false
        if let w = merge?.id ?? wahl, let k = kacheln[w] { let g = G * k.s.x * (merge != nil ? 1.5 : 1) + (merge != nil ? 0 : 22); ring.bounds = CGRect(x: 0, y: 0, width: g, height: g); ring.position = CGPoint(x: k.x.x, y: k.y.x); ring.cornerRadius = g * 0.25; ring.opacity = Float(k.o.x); ring.zPosition = -1; ring.isHidden = false } else { ring.isHidden = true }
        if ordnerDa.x > 0.002 || ordnerDa.ziel > 0 { let t = ordnerDa.x; func mi(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * t }; let r = NSRect(x: mi(ordnerVon.minX, ordnerR.minX), y: mi(ordnerVon.minY, ordnerR.minY), width: max(20, mi(ordnerVon.width, ordnerR.width)), height: max(20, mi(ordnerVon.height, ordnerR.height))); ordnerV.isHidden = false; ordnerV.frame = r; ordnerGlas.frame = ordnerV.bounds; setzeEcke(ordnerGlas, mi(22, 40)); ordnerV.alphaValue = min(1, max(0, t * 1.6)); titel.alphaValue = min(1, max(0, t * 2 - 1)); titel.frame = NSRect(x: W / 2 - 240, y: ordnerR.maxY + 10, width: 480, height: 32) } else { ordnerV.isHidden = true }
        CATransaction.commit()
        if !offenJetzt, auf.x < 0.01 { panel.orderOut(nil); takt?.isPaused = true; letzte = 0; return }
        if ruht, zug == nil { takt?.isPaused = true; letzte = 0 }
    }
    private var voll = true

    // MARK: Seiten
    func geh(_ n: Int) { let m = min(max(0, n), max(0, seiten.count - 1)); if m != seite { seite = m; wahl = nil }; scroll.ziel = CGFloat(m); wecken() }
    private var wischt = false, wischVon = 0, tempo: CGFloat = 0, wischZeit: TimeInterval = 0, radZeit: TimeInterval = 0
    override func scrollWheel(with e: NSEvent) {
        guard treffer == nil, offen == nil, zug == nil else { return }
        if !e.hasPreciseScrollingDeltas { let d = abs(e.scrollingDeltaX) > abs(e.scrollingDeltaY) ? e.scrollingDeltaX : e.scrollingDeltaY; if d != 0, e.timestamp - radZeit > 0.28 { radZeit = e.timestamp; geh(seite + (d < 0 ? 1 : -1)) }; return }
        if e.phase == .began { wischt = true; wischVon = seite; tempo = 0; wischZeit = e.timestamp; scroll.v = 0; wecken() }
        guard wischt, e.momentumPhase == [] else { return }
        if e.phase == .changed || e.phase == .began { var d = -e.scrollingDeltaX / W * 1.25; let rand = scroll.x < 0 && d < 0 || scroll.x > CGFloat(seiten.count - 1) && d > 0; if rand { d *= 0.3 }; scroll.x += d; scroll.ziel = scroll.x; let t = max(0.004, e.timestamp - wischZeit); wischZeit = e.timestamp; tempo = tempo * 0.6 + CGFloat(Double(d) / t) * 0.4 }
        if e.phase == .ended || e.phase == .cancelled { wischt = false; let n = Int((scroll.x + tempo * 0.16).rounded()); scroll.v = tempo; geh(min(max(n, wischVon - 1), wischVon + 1)) }
    }

    // MARK: Ordner
    func oeffneOrdner(_ id: String) { guard let p = platz(id), let k = kacheln[id] else { return }; ordnerVon = kasten(k); offen = id; titel.stringValue = p.name; titel.isHidden = false; wahl = nil; ordnerR = raster(p.apps?.count ?? 1).r; for a in p.apps ?? [] { if let c = kacheln[a] { c.x.x = k.x.x; c.y.x = k.y.x; c.s.x = 0.24 } }; ordnerDa.ziel = 1; aufbauen() }
    func ordnerZu() { guard let o = offen else { return }; titelFertig(); if let k = kacheln[o] { let g = G; ordnerVon = NSRect(x: k.x.x - scroll.x * W - g / 2, y: k.y.x - g / 2, width: g, height: g) }; offen = nil; titel.isHidden = true; ordnerDa.ziel = 0; if zug == nil { panel.makeFirstResponder(suche) }; aufbauen() }
    private func titelFertig() { guard let o = offen, let (a, b) = ort(o) else { return }; let t = titel.stringValue.trimmingCharacters(in: .whitespaces); if !t.isEmpty, t != seiten[a][b].name { seiten[a][b].name = t; if zug == nil { sichern() } } }
    private func sichern() {     // Ordner mit nur einer App lösen sich auf
        var s = seiten.map { $0.compactMap { p -> Platz? in guard let a = p.apps else { return p }; return a.isEmpty ? nil : a.count == 1 ? Platz(id: a[0]) : p } }; s = Lager.fuelle(s, e.fach); seiten = s; Lager.s.e.seiten = s; if seite >= s.count { geh(s.count - 1) }; if let o = offen, platz(o) == nil { ordnerZu() } }

    // MARK: Suche und Tasten
    func controlTextDidChange(_ n: Notification) {
        guard (n.object as? NSTextField) === suche else { return }; if offen != nil { ordnerZu() }; let t = suche.stringValue.trimmingCharacters(in: .whitespaces); z.kopiert = false
        if t.isEmpty { treffer = nil; z.antwort = nil; z.leer = nil; wahl = nil } else { treffer = Lager.finde(t); z.antwort = Rechner.rechne(t); z.leer = treffer!.isEmpty && z.antwort == nil ? t : nil; wahl = treffer!.first }
        aufbauen()
    }
    func controlTextDidEndEditing(_ n: Notification) { if (n.object as? NSTextField) === titel { titelFertig(); aufbauen() } }
    func control(_ c: NSControl, textView: NSTextView, doCommandBy s: Selector) -> Bool {
        if c === titel { if s == #selector(NSResponder.insertNewline(_:)) || s == #selector(NSResponder.cancelOperation(_:)) { panel.makeFirstResponder(suche); return true }; return false }
        switch s {
        case #selector(NSResponder.cancelOperation(_:)): if offen != nil { ordnerZu() } else if !suche.stringValue.isEmpty { suche.stringValue = ""; controlTextDidChange(Notification(name: .init("x"), object: suche)) } else { zu() }; return true
        case #selector(NSResponder.insertNewline(_:)): if let w = wahl { starte(w) } else if let a = z.antwort { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(a, forType: .string); z.kopiert = true; haptik() } else if z.leer != nil { frage(false) }; return true
        case #selector(NSResponder.moveDown(_:)): waehle(0, 1); return true
        case #selector(NSResponder.moveUp(_:)): waehle(0, -1); return true
        case #selector(NSResponder.moveRight(_:)) where suche.stringValue.isEmpty || wahl != nil: waehle(1, 0); return true
        case #selector(NSResponder.moveLeft(_:)) where suche.stringValue.isEmpty || wahl != nil: waehle(-1, 0); return true
        default: return false }
    }
    private func kuerzel(_ e: NSEvent) -> Bool { guard e.type == .keyDown, e.modifierFlags.contains(.command) else { return false }
        switch e.keyCode { case 123: geh(seite - 1); return true; case 124: geh(seite + 1); return true; case 36: if z.leer != nil || !suche.stringValue.isEmpty { frage(true); return true }; return false; case 43: zu(); Fenster.s.zeigen(0); return true; default: return false } }
    private func frage(_ claude: Bool) { let t = suche.stringValue.trimmingCharacters(in: .whitespaces); guard !t.isEmpty else { return }; var c = URLComponents(string: claude ? "https://claude.ai/new" : "https://duckduckgo.com/")!; c.queryItems = [URLQueryItem(name: "q", value: t)]; if let u = c.url { NSWorkspace.shared.open(u) }; zu() }
    private func sichtbar() -> [String] { if let t = treffer { return Array(t.prefix(e.fach)) }; if let o = offen { return platz(o)?.apps ?? [] }; return seiten.indices.contains(seite) ? seiten[seite].map(\.id) : [] }
    private func waehle(_ dx: Int, _ dy: Int) { let l = sichtbar(); guard !l.isEmpty else { return }; let n = offen.map { raster(platz($0)?.apps?.count ?? 1).n } ?? e.spalten
        guard let w = wahl, let i = l.firstIndex(of: w) else { wahl = l.first; wecken(); return }; let j = i + dx + dy * n
        if j >= 0, j < l.count { wahl = l[j] } else if dx != 0, treffer == nil, offen == nil, seiten.indices.contains(seite + dx) { geh(seite + dx); wahl = dx > 0 ? sichtbar().first : sichtbar().last } else if dy > 0, i / n < (l.count - 1) / n { wahl = l.last }; wecken() }
    func starte(_ id: String) { if platz(id)?.istOrdner == true { oeffneOrdner(id); return }; kacheln[id]?.druck.ziel = 1.25; Lager.benutzt(id); oeffne(id); zu() }

    // MARK: Maus
    private(set) var zug: Kachel?; private var unten: (k: Kachel?, p: NSPoint)?, griff = NSPoint.zero, zugP = NSPoint.zero, merge: Kachel?, wunsch = "", wunschP = NSPoint.zero, wunschT: DispatchWorkItem?
    private func treffe(_ p: NSPoint) -> Kachel? { sichtbar().compactMap { kacheln[$0] }.first { $0 !== zug && kasten($0).insetBy(dx: -8, dy: -8).contains(p) } }
    override func hitTest(_ p: NSPoint) -> NSView? { let v = super.hitTest(p); if v === unscharf || v === farbV || v === ordnerV || v === ordnerGlas || v?.isDescendant(of: ordnerV) == true { return self }; if v === pille || v?.isDescendant(of: pille) == true { return suche }
        if v === unter, z.zuletzt.isEmpty, z.antwort == nil, z.leer == nil { return self }; return v }
    private func ort(_ e: NSEvent) -> NSPoint { convert(e.locationInWindow, from: nil) }
    override func mouseMoved(with e: NSEvent) { let k = treffe(ort(e))?.id; if k != ueber { ueber = k; wecken() } }
    override func mouseDown(with e: NSEvent) { if e.modifierFlags.contains(.control) { rightMouseDown(with: e); return }; let p = ort(e), k = treffe(p); unten = (k, p); k?.druck.ziel = 0.9; if titel.currentEditor() != nil { panel.makeFirstResponder(suche) }; wecken() }
    override func mouseDragged(with e: NSEvent) { let p = ort(e)
        if zug == nil { guard let u = unten, let k = u.k, treffer == nil, hypot(p.x - u.p.x, p.y - u.p.y) > 6 else { return }; k.druck.ziel = 1; zug = k; griff = NSPoint(x: k.x.x - scroll.x * W - u.p.x, y: k.y.x - u.p.y); ueber = nil; wahl = nil; haptik(); aufbauen() }
        zugP = p; zieheHin(); planeZug(); wecken() }
    private func zieheHin() { guard let k = zug else { return }; k.x = Feder(zugP.x + griff.x + scroll.x * W); k.y = Feder(zugP.y + griff.y) }
    private func setzeMerge(_ k: Kachel?) { if merge !== k { merge = k; if k != nil { haptik(.levelChange) }; wecken() } }
    /// Was soll an dieser Stelle passieren? Erst nach kurzem Stillhalten wird es ausgeführt.
    private func planeZug() {
        guard let k = zug else { return }; let p = zugP; var art = "", dauer = 0.2, tu: () -> Void = {}
        if let o = offen, let (a, b) = ort(o) {
            if !ordnerR.insetBy(dx: -20, dy: -20).contains(p) { art = "raus"; dauer = 0.3; tu = { [weak self] in guard let self else { return }; self.seiten[a][b].apps?.removeAll { $0 == k.id }; self.seiten[self.seite].append(Platz(id: k.id)); self.ordnerZu() } }
            else { let r = raster(seiten[a][b].apps?.count ?? 1), c = Int((p.x - r.r.minX - 28) / r.w), z = Int((r.r.maxY - 26 - p.y) / r.h); if c >= 0, c < r.n, z >= 0 { let i = min(z * r.n + c, (seiten[a][b].apps?.count ?? 1) - 1); if seiten[a][b].apps?[i] != k.id { art = "in\(i)"; dauer = 0.12; tu = { [weak self] in self?.seiten[a][b].apps?.removeAll { $0 == k.id }; self?.seiten[a][b].apps?.insert(k.id, at: i); haptik(); self?.aufbauen() } } } }
        } else if p.x < 46 || p.x > W - 46 { let d = p.x < 46 ? -1 : 1; if seite + d >= 0, seite + d <= seiten.count { art = "seite\(seite + d)"; dauer = 0.55; tu = { [weak self] in guard let self, let (a, b) = self.ort(k.id) else { return }; let n = self.seite + d; if n == self.seiten.count { if self.seiten[self.seiten.count - 1].count < 2 { return }; self.seiten.append([]) }; let x = self.seiten[a].remove(at: b); self.seiten[n].insert(x, at: min(self.seiten[n].count, self.e.fach - 1)); self.geh(n); haptik(); self.aufbauen() } } }
        else { let n = e.spalten, c = Int((p.x - links) / cw), z = Int((oben - p.y) / ch); if p.x > links, c < n, z >= 0, z < e.zeilen { let i = z * n + c, l = seiten[seite]
            if i < l.count, l[i].id != k.id, let q = kacheln[l[i].id] { let m = slot(seite, i), d = hypot(p.x + griff.x * 0.4 + CGFloat(seite) * W - m.x, p.y + griff.y * 0.4 - m.y)
                if d < G * 0.42, !k.ordner { art = "m\(l[i].id)"; dauer = 0.18; tu = { [weak self] in self?.setzeMerge(q) } } else if d > G * 0.42 { art = "z\(i)"; dauer = 0.24; tu = { [weak self] in self?.versetze(k.id, i) } } }
            else if i >= l.count, l.last?.id != k.id { art = "ende"; tu = { [weak self] in self?.versetze(k.id, l.count) } } } }
        let eilt = hypot(p.x - wunschP.x, p.y - wunschP.y) > 5 && !art.hasPrefix("m") && !art.hasPrefix("seite") && art != "raus" && !art.isEmpty      // wer zügig vorbeizieht, schiebt nichts weg
        if art != wunsch || eilt { wunsch = art; wunschP = p; wunschT?.cancel(); wunschT = nil; if merge != nil, !art.hasPrefix("m") || art != "m" + (merge?.id ?? "") { setzeMerge(nil) }
            if !art.isEmpty { let w = DispatchWorkItem { MainActor.assumeIsolated { if self.zug === k { tu(); if art.hasPrefix("seite") { self.wunsch = "" } } } }; wunschT = w; DispatchQueue.main.asyncAfter(deadline: .now() + dauer, execute: w) } }
    }
    private func versetze(_ id: String, _ i: Int) { guard let (a, b) = ort(id) else { return }; let x = seiten[a].remove(at: b); seiten[seite].insert(x, at: min(i, seiten[seite].count)); haptik(); aufbauen() }
    override func mouseUp(with ev: NSEvent) { let u = unten; unten = nil; u?.k?.druck.ziel = 1; wecken()
        if zug != nil { lass(); return }; let p = ort(ev); if let k = u?.k { if treffe(p) === k { starte(k.id) }; return }
        if offen != nil { if !ordnerR.contains(p) { ordnerZu() }; return }; if let u, hypot(u.p.x - p.x, u.p.y - p.y) < 8 { zu() } }
    private func lass() { guard let k = zug else { return }; wunschT?.cancel(); wunsch = ""; var neu: String?
        if let m = merge, let (a, b) = ort(k.id) { merge = nil; seiten[a].remove(at: b); if let (c, d) = ort(m.id) { if m.ordner { seiten[c][d].apps?.append(k.id) } else { let n = Lager.bestand[m.id]?.art ?? "Ordner", o = Platz.ordner(n == "Weitere" ? "Neuer Ordner" : n, [m.id, k.id]); seiten[c][d] = o; neu = o.id } } }
        zug = nil; sichern(); aufbauen(); haptik(); if let n = neu { let p = panel; nach(0.25) { [weak self] in guard let self, self.offenJetzt, self.platz(n) != nil else { return }; self.oeffneOrdner(n); p.makeFirstResponder(self.titel) } } }
    override func rightMouseDown(with ev: NSEvent) {
        let m = NSMenu(), k = treffe(ort(ev))
        if let k, k.ordner { m.addItem(MenuPunkt("Öffnen", "folder") { [weak self] in self?.oeffneOrdner(k.id) }); m.addItem(MenuPunkt("Umbenennen", "pencil") { [weak self] in guard let self else { return }; self.oeffneOrdner(k.id); self.panel.makeFirstResponder(self.titel) }); m.addItem(MenuPunkt("Ordner auflösen", "square.grid.2x2") { [weak self] in guard let self, let (a, b) = self.ort(k.id) else { return }; let x = self.seiten[a][b].apps ?? []; self.seiten[a].replaceSubrange(b...b, with: x.map { Platz(id: $0) }); self.sichern(); self.aufbauen() }) }
        else if let k { m.addItem(MenuPunkt("Öffnen", "arrow.up.forward.app") { [weak self] in self?.starte(k.id) }); m.addItem(MenuPunkt("Im Finder zeigen", "folder") { [weak self] in NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: k.id)]); self?.zu() }); m.addItem(MenuPunkt("Aus Kachelfeld ausblenden", "eye.slash") { [weak self] in Lager.s.e.versteckt.append(k.id); Lager.abgleich(); self?.neuLaden() }) }
        else { m.addItem(MenuPunkt("Apps automatisch ordnen …", "sparkles") { [weak self] in self?.zu(); Fenster.s.zeigen(1) }); m.addItem(MenuPunkt("Nach Namen sortieren", "textformat.abc") { [weak self] in var e = Lager.s.e; e.seiten = Lager.fuelle([e.seiten.flatMap { $0 }.sorted { a, b in (a.istOrdner ? a.name : Lager.name(a.id)).localizedStandardCompare(b.istOrdner ? b.name : Lager.name(b.id)) == .orderedAscending }], e.fach); Lager.s.e = e; self?.neuLaden() }); m.addItem(.separator()); m.addItem(MenuPunkt("Einstellungen …", "gearshape") { [weak self] in self?.zu(); Fenster.s.zeigen(0) }) }
        menue = true; NSMenu.popUpContextMenu(m, with: ev, for: self); menue = false; if offenJetzt { panel.makeKey() }
    }
    func mitte(_ id: String) -> NSPoint? { kacheln[id].map { let r = panel.convertToScreen(kasten($0)); return NSPoint(x: r.midX, y: r.midY) } }
}
final class Durch: NSView { override func hitTest(_ p: NSPoint) -> NSView? { nil } }
final class Knoten: NSAccessibilityElement { var tu: () -> Void = {}, lage: () -> NSRect = { .zero }; override func accessibilityPerformPress() -> Bool { tu(); return true }; override func accessibilityFrame() -> NSRect { lage() } }

/// App-Symbole im gewählten Stil. Werden nebenher gezeichnet und behalten.
@MainActor enum Bilder {
    private static var merk: [String: CGImage] = [:]; private static let q = DispatchQueue(label: "bilder", qos: .userInitiated, attributes: .concurrent)
    static func hole(_ p: String, _ f: @escaping @MainActor (CGImage) -> Void) {
        let st = Lager.s.e.symbole, c = Lager.s.e.symbolFarbe, k = "\(p)|\(st)|\(st == 3 ? c : 0)", zeichen = Lager.bestand[p]?.zeichen
        if let b = merk[k] { f(b); return }
        q.async { let b = symbolBild(p).flatMap { Symbolstil.neu($0, st, c, zeichen) }; if let b { DispatchQueue.main.async { MainActor.assumeIsolated { if merk.count > 900 { merk = [:] }; merk[k] = b; f(b) } } } }
    }
    static func vorladen() { for p in Lager.bestand.keys { hole(p) { _ in } } }
    static func ordner(_ l: [CGImage], _ hell: Bool) -> CGImage? { let n = 256; guard let c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let r = CGRect(x: 25, y: 25, width: 206, height: 206), p = CGPath(roundedRect: r, cornerWidth: 48, cornerHeight: 48, transform: nil); c.addPath(p); c.setFillColor(CGColor(gray: hell ? 1 : 0, alpha: hell ? 0.2 : 0.1)); c.fillPath(); c.addPath(p); c.setStrokeColor(CGColor(gray: hell ? 1 : 0, alpha: 0.2)); c.setLineWidth(1.5); c.strokePath(); c.interpolationQuality = .high
        for (i, b) in l.prefix(9).enumerated() { c.draw(b, in: CGRect(x: 41 + CGFloat(i % 3) * 58 - 3, y: 157 - CGFloat(i / 3) * 58 - 3, width: 64, height: 64)) }; return c.makeImage() }
}
/// Zähler stehen nur in Apples Dock. Lesen geht mit der Freigabe „Bedienungshilfen“.
func dockZaehler() -> [String: String] {
    guard AXIsProcessTrusted(), let d = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else { return [:] }
    func hol(_ e: AXUIElement, _ a: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil }
    let w = AXUIElementCreateApplication(d.processIdentifier); AXUIElementSetMessagingTimeout(w, 0.3); var z: [String: String] = [:]
    for l in hol(w, kAXChildrenAttribute) as? [AXUIElement] ?? [] { for i in hol(l, kAXChildrenAttribute) as? [AXUIElement] ?? [] { if let s = hol(i, "AXStatusLabel") as? String, !s.isEmpty, let u = hol(i, kAXURLAttribute) as? URL { z[u.path] = s } } }; return z
}

// MARK: Schwebende Bedienelemente
struct Unter: View { @ObservedObject var z: Zustand; let tu: (String) -> Void, web: () -> Void, claude: () -> Void
    private var f: Color { z.hell ? .white : Color(hex: 0x17191E) }
    var body: some View { Group {
        if let a = z.antwort { HStack(spacing: 12) { Text("= " + a).font(.system(size: 21, weight: .semibold)).monospacedDigit(); Text(z.kopiert ? "Kopiert" : "↩ kopieren").font(.system(size: 12.5)).opacity(0.7) }.foregroundStyle(f).padding(.horizontal, 20).frame(height: 42).background(Capsule().fill(f.opacity(0.13))) }
        else if z.leer != nil { HStack(spacing: 10) { Text("Keine App gefunden.").font(.system(size: 13.5)).foregroundStyle(f.opacity(0.75)); knopf("Im Web suchen", "↩", web); knopf("Claude fragen", "⌘↩", claude) } }
        else if !z.zuletzt.isEmpty { HStack(spacing: 7) { ForEach(z.zuletzt, id: \.self) { p in Button { tu(p) } label: { Group { if let b = z.bilder[p] { Image(decorative: b, scale: 1).resizable().interpolation(.high) } else { Color.clear } }.frame(width: 32, height: 32).padding(2) }.buttonStyle(DruckStil()).help(Lager.name(p)).accessibilityLabel(Lager.name(p)) } }.padding(.horizontal, 9).frame(height: 44).background(Capsule().fill(f.opacity(0.11))) }
    }.frame(maxWidth: .infinity, maxHeight: .infinity) }
    private func knopf(_ t: String, _ k: String, _ f: @escaping () -> Void) -> some View { Button(action: f) { HStack(spacing: 7) { Text(t).fontWeight(.semibold); Text(k).opacity(0.6) }.font(.system(size: 13.5)).foregroundStyle(self.f).padding(.horizontal, 15).frame(height: 38).background(Capsule().fill(self.f.opacity(0.15))) }.buttonStyle(DruckStil()) } }
struct Punkte: View { @ObservedObject var z: Zustand; let geh: (Int) -> Void
    var body: some View { HStack(spacing: 2) { if z.seiten > 1 { ForEach(0..<z.seiten, id: \.self) { i in Button { geh(i) } label: { Capsule().fill((z.hell ? Color.white : .black).opacity(i == z.seite ? 0.95 : 0.35)).frame(width: i == z.seite ? 20 : 8, height: 8).padding(.horizontal, 5).frame(height: 30).contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityLabel("Seite \(i + 1)") } } }.animation(ruhig ? nil : .spring(duration: 0.32, bounce: 0.2), value: z.seite).frame(maxWidth: .infinity, maxHeight: .infinity) } }
struct Ecke: View { let ordnen: () -> Void, einst: () -> Void
    var body: some View { HStack(spacing: 8) { k("sparkles", "Apps automatisch ordnen", ordnen); k("gearshape.fill", "Einstellungen", einst) }.frame(maxWidth: .infinity, maxHeight: .infinity) }
    private func k(_ n: String, _ h: String, _ f: @escaping () -> Void) -> some View { Button(action: f) { Image(systemName: n).font(.system(size: 15, weight: .medium)).foregroundStyle(.primary.opacity(0.8)).frame(width: 40, height: 40).background(Circle().fill(.primary.opacity(0.1))) }.buttonStyle(DruckStil()).help(h).accessibilityLabel(h) } }
