// Dockwerk – die Leiste selbst: Fenster, Lupe, Ziehen, Klicks. Ein Bild pro Bildschirmtakt, danach Stillstand.
import AppKit
import SwiftUI
import QuartzCore
import UniformTypeIdentifiers

final class LeistenPanel: NSPanel { override var canBecomeKey: Bool { false }; override var canBecomeMain: Bool { false } }

/// Glas ab macOS 26, sonst der bewährte Weichzeichner.
func glasAnsicht(_ ecke: CGFloat, klar: Bool = false) -> NSView {
    if #available(macOS 26.0, *) { let g = NSGlassEffectView(); g.cornerRadius = ecke; g.style = klar ? .clear : .regular; return g }
    let v = NSVisualEffectView(); v.material = klar ? .underWindowBackground : .popover; v.blendingMode = .behindWindow; v.state = .active; v.wantsLayer = true; v.layer?.cornerRadius = ecke; v.layer?.cornerCurve = .continuous; v.layer?.masksToBounds = true; return v
}
func glasEcke(_ v: NSView, _ e: CGFloat) { if #available(macOS 26.0, *), let g = v as? NSGlassEffectView { g.cornerRadius = e } else { v.layer?.cornerRadius = e } }

@MainActor final class Element {
    var ding: Ding, da = Feder(0, 1), dx = Feder(0), dy = Feder(0), druck = Feder(1), geht = false
    var ebene: CALayer?, punkt: CALayer?, zahl: CALayer?, minus = CALayer(), sicht: NSHostingView<AnyView>?, look: Look?
    var r = NSRect.zero, huepft: CFTimeInterval?, bildSchluessel = "", zahlText = ""
    init(_ d: Ding) { ding = d }
}

@MainActor final class Leiste: NSObject {
    let schirm: String, panel = LeistenPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    private let buehne = Buehne(), symbole = NSView(), schild = NSHostingView(rootView: Schild(text: "", weg: false))
    private var grundAnsicht = NSView(), farbEbene = CAGradientLayer(), kante = CAShapeLayer(), grundArt = -1
    private(set) var elemente: [Element] = []
    private var lupe = Feder(0), mausX: CGFloat = 0, mausZiel: CGFloat = 0, versatz = Feder(1, 0), schildDa = Feder(0), schildX: CGFloat = 0
    private var takt: CADisplayLink?, letzte: CFTimeInterval = 0
    private(set) var T: CGFloat = 54, leisteR = NSRect.zero, versteckt = false
    private var rand: CGFloat = 8, drin = false, randSeit: Date?, wartetWeg: DispatchWorkItem?, verdeckt = false, menueOffen = false
    var blase: Blase?; var blaseOffen: Bool { blase != nil }
    private var gedrueckt: (e: Element, zone: String?, p: NSPoint)?, zieht: Element?, ziehP = NSPoint.zero, griff = NSPoint.zero, draussen = false
    private var fremd = false, abwurf: Element?, wischen: CGFloat = 0, gewischt = false
    var arbeit: [Double] = [], bildzeiten: [Double] = [], messen = false
    var raum: Raum { Speicher.s.raum(schirm) }
    var taktSteht: Bool { takt?.isPaused ?? true }

    init(_ s: NSScreen) {
        schirm = schluessel(s); super.init()
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.isMovable = false; panel.hidesOnDeactivate = false; panel.ignoresMouseEvents = true; panel.isReleasedWhenClosed = false
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + 1); panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]; panel.animationBehavior = .none
        buehne.l = self; buehne.wantsLayer = true; panel.contentView = buehne; symbole.wantsLayer = true
        buehne.addSubview(symbole); buehne.addSubview(schild); schild.alphaValue = 0
        buehne.registerForDraggedTypes([.fileURL, .URL, .string])
        stelle(s); panel.orderFrontRegardless()
        takt = buehne.displayLink(target: self, selector: #selector(bild)); takt?.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120); takt?.add(to: .main, forMode: .common)
        aufbauen()
    }
    func weg() { takt?.invalidate(); takt = nil; blaseZu(); panel.orderOut(nil) }
    func wecken() { if takt?.isPaused == true { takt?.isPaused = false; letzte = 0 } }

    // MARK: Lage
    func stelle(_ s: NSScreen) {
        let e = Speicher.s.e, unten = e.ersetzen ? 0 : max(0, s.visibleFrame.minY - s.frame.minY); rand = unten + e.rand
        let f = NSRect(x: s.frame.minX, y: s.frame.minY, width: s.frame.width, height: min(s.frame.height, rand + e.groesse * (e.lupe + 1.9) + 80))
        if panel.frame != f { panel.setFrame(f, display: false) }
        symbole.frame = buehne.bounds; wecken()
    }

    // MARK: Inhalt
    private func liste() -> [Ding] {
        let r = raum, s = Speicher.s!; var z: [Ding] = []
        if s.e.raumwahl, s.e.raeume.count > 1 { z.append(Ding(id: "raumwahl", art: .raumwahl)) }
        let fest = Set(r.dinge.filter { $0.art == .app }.compactMap { $0.pfad.map(AppKennung.von) })
        for d in r.dinge {
            if d.art == .aktive, d.stil == 0 { z += laufende().filter { !fest.contains(AppKennung.von($0)) }.map { Ding(id: "lauf:" + $0, art: .app, pfad: $0) } } else { z.append(d) }
        }
        // Minimierte Fenster stehen wie bei Apple rechts, direkt vor dem Papierkorb
        let m = Minis.s.liste.map { Ding(id: $0.id, art: .minimiert, pfad: $0.pfad, name: $0.titel) }; if !m.isEmpty { z.insert(contentsOf: m, at: z.last?.art == .papierkorb ? z.count - 1 : z.count) }
        return z
    }
    func laufende() -> [String] { NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && $0.processIdentifier != getpid() }.sorted { ($0.launchDate ?? .distantPast) < ($1.launchDate ?? .distantPast) }.compactMap { $0.bundleURL?.path }.reduce(into: [String]()) { x, p in if !x.contains(where: { AppKennung.von($0) == AppKennung.von(p) }) { x.append(p) } } }
    private func laeuft(_ p: String) -> NSRunningApplication? { let k = AppKennung.von(p); return NSWorkspace.shared.runningApplications.first { $0.bundleIdentifier == k || $0.bundleURL?.path == p } }

    func aufbauen() {
        if zieht != nil { return }          // während des Ziehens bleibt die Reihenfolge in der Hand
        let neu = liste(), r = raum, nach = Dictionary(elemente.map { ($0.ding.id, $0) }, uniquingKeysWith: { a, _ in a })
        let vorX = Dictionary(zip(elemente.map(\.ding.id), ruhe().x).map { ($0, $1) }, uniquingKeysWith: { a, _ in a })
        var fertig: [Element] = []
        for d in neu { if let e = nach[d.id] { if e.geht { e.geht = false; e.da.ziel = 1 }; e.ding = d; fertig.append(e) } else { fertig.append(Element(d)) } }
        let ids = Set(neu.map(\.id))
        for (i, e) in elemente.enumerated() where !ids.contains(e.ding.id) { e.geht = true; e.da.ziel = 0; fertig.insert(e, at: min(i, fertig.count)) }
        let umsortiert = elemente.filter { !$0.geht }.map(\.ding.id) != fertig.filter { e in !e.geht && nach[e.ding.id] != nil }.map(\.ding.id)
        elemente = fertig
        let es = Speicher.s.e, n = neu.reduce(CGFloat(0)) { $0 + $1.breite }
        T = floor(Anordnung.passend(es.groesse, einheiten: n, anzahl: neu.count, platz: panel.frame.width - 24, faktor: es.lupe))
        if let s = NSScreen.screens.first(where: { schluessel($0) == schirm }) { stelle(s) }
        if umsortiert { let x = ruhe().x; for (i, e) in elemente.enumerated() { if let v = vorX[e.ding.id] { e.dx.x += v - x[i] } } }
        if ruhig { for e in elemente { e.da.sofort(); e.dx.sofort() } }
        grund(r); let look = Look(T: T, kachel: r.kachel, farbe: r.farbe, grund: r.grund)
        for e in elemente where !e.geht { zeichne(e, look, r) }
        elemente.removeAll { e in e.geht && e.da.x < 0.01 && { entsorge(e); return true }() }
        buehne.setAccessibilityChildren(elemente.filter { $0.ding.art != .trenner }.map { e in let a = Knoten(); a.tu = { [weak self, weak e] in if let e { self?.klick(e, nil) } }; a.setAccessibilityRole(.button); a.setAccessibilityLabel(e.ding.anzeige); a.setAccessibilityParent(buehne); a.lage = { [weak self, weak e] in guard let self, let e else { return .zero }; return self.panel.convertToScreen(e.r) }; return a })
        wecken(); Zentrale.s.sammeln()
    }
    private func ruhe() -> (x: [CGFloat], w: Anordnung) { let a = ordne(0, 0); return (a.ruheX, a) }
    private func ordne(_ m: CGFloat, _ st: CGFloat) -> Anordnung {
        Anordnung(elemente.map { .init(breite: $0.ding.breite, da: max(0, $0.da.x), lupe: $0.ding.art.istSymbol && $0 !== zieht) }, kachel: T, luecke: T * 0.13, mitte: panel.frame.width / 2, maus: m, staerke: st, faktor: Speicher.s.e.lupe)
    }
    private func entsorge(_ e: Element) { e.ebene?.removeFromSuperlayer(); e.punkt?.removeFromSuperlayer(); e.zahl?.removeFromSuperlayer(); e.minus.removeFromSuperlayer(); e.sicht?.removeFromSuperview() }

    private func grund(_ r: Raum) {
        if grundArt != r.grund {
            grundAnsicht.removeFromSuperview(); grundArt = r.grund
            let ecke = T * 0.41; let v = NSView(); v.wantsLayer = true
            if r.grund != 3 { let g = glasAnsicht(ecke, klar: r.grund < 2); g.autoresizingMask = [.width, .height]; g.frame = v.bounds; v.addSubview(g) }
            let o = NSView(); o.wantsLayer = true; o.autoresizingMask = [.width, .height]; o.frame = v.bounds; farbEbene = CAGradientLayer(); kante = CAShapeLayer(); o.layer?.addSublayer(farbEbene); o.layer?.addSublayer(kante); v.addSubview(o)
            farbEbene.cornerCurve = .continuous; farbEbene.masksToBounds = true; kante.fillColor = nil; kante.lineWidth = 0.75
            grundAnsicht = v; buehne.addSubview(v, positioned: .below, relativeTo: buehne.subviews.first)
        }
        let p = PALETTE[min(max(r.farbe, 0), PALETTE.count - 1)], c: [NSColor]
        switch r.grund { case 2: c = [NSColor(hex: 0x1C1F26, 0.86), NSColor(hex: 0x0D0F13, 0.9)]; case 3: c = [NSColor(hex: 0xFCFCFA), NSColor(hex: 0xEFEFEB)]; case 4: c = [NSColor(hex: p.a, 0.9), NSColor(hex: p.b, 0.94)]; case 0: let d = buehne.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua; c = d ? [NSColor(hex: 0x16181D, 0.42), NSColor(hex: 0x16181D, 0.5)] : [NSColor(white: 1, alpha: 0.46), NSColor(white: 1, alpha: 0.38)]; default: c = [.clear, .clear] }
        farbEbene.colors = c.map(\.cgColor); farbEbene.startPoint = CGPoint(x: 0, y: 1); farbEbene.endPoint = CGPoint(x: r.grund == 4 ? 1 : 0, y: 0)
        kante.strokeColor = (r.grund == 3 ? NSColor.black.withAlphaComponent(0.1) : NSColor.white.withAlphaComponent(r.grund < 2 ? 0.3 : 0.2)).cgColor
    }
    private func bildEbene(_ e: Element) -> CALayer { if let b = e.ebene { return b }; let b = CALayer(); b.contentsGravity = .resizeAspect; b.minificationFilter = .trilinear; b.magnificationFilter = .linear; b.actions = ["contents": NSNull()]; symbole.layer?.addSublayer(b); e.ebene = b; return b }
    private func zeichne(_ e: Element, _ l: Look, _ r: Raum) {
        let d = e.ding
        if d.art.istSymbol {
            let b = bildEbene(e); var k = "\(d.art.rawValue)|\(d.pfad ?? "")|\(d.eigenesBild ?? "")|\(d.symbol ?? "")|\(d.farbe ?? r.farbe)"
            if d.pfad == Self.kalender { k += Date().formatted(.iso8601.year().month().day()) }
            if d.art == .papierkorb { k += "|\(Papierkorb.voll)" }; if d.art == .aktive { k += laufende().joined() }
            if d.art == .ordner { k += "|\(Speicher.s.e.ordnerFrei.contains(d.pfad ?? ""))|\((try? FileManager.default.attributesOfItem(atPath: d.pfad ?? "")[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0)" }
            if k != e.bildSchluessel { e.bildSchluessel = k; b.contents = symbolBild(d, r) }
            if d.art == .app, let p = d.pfad { let an = laeuft(p) != nil
                if an, e.punkt == nil { let q = CALayer(); symbole.layer?.addSublayer(q); e.punkt = q } else if !an { e.punkt?.removeFromSuperlayer(); e.punkt = nil }
                let dunkel = buehne.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua; e.punkt?.backgroundColor = (dunkel ? NSColor.white : .black).withAlphaComponent(0.7).cgColor
                if [2, 4].contains(r.grund) { e.punkt?.backgroundColor = NSColor.white.withAlphaComponent(0.85).cgColor } else if r.grund == 3 { e.punkt?.backgroundColor = NSColor.black.withAlphaComponent(0.6).cgColor }
            }
        } else {
            let w = AnyView(WidgetSicht(d: d, l: l).environment(\.raumId, r.id))
            if let s = e.sicht { if e.look != l || s.identifier?.rawValue != "\(d)\(r.id)" { s.rootView = w } } else { let s = NSHostingView(rootView: w); s.sizingOptions = []; s.alphaValue = 0; buehne.addSubview(s, positioned: .above, relativeTo: grundAnsicht); e.sicht = s }
            e.sicht?.identifier = .init("\(d)\(r.id)"); e.look = l
            let g = NSSize(width: d.breite * T, height: T); if e.sicht?.frame.size != g { e.sicht?.setFrameSize(g) }
        }
        if e.minus.superlayer == nil { e.minus.contents = Self.minusBild; e.minus.opacity = 0; e.minus.zPosition = 20 }
    }
    private static let kalender = "/System/Applications/Calendar.app"
    private static let minusBild = rendern(MinusBild(), 4)
    static func rendern<V: View>(_ v: V, _ f: CGFloat) -> CGImage? { let r = ImageRenderer(content: v); r.scale = f; return r.cgImage }
    private func symbolBild(_ d: Ding, _ r: Raum) -> CGImage? {
        let p = PALETTE[min(max(d.farbe ?? (d.art == .ordner ? 0 : r.farbe), 0), PALETTE.count - 1)], a = Color(hex: p.a), b = Color(hex: p.b)
        if let e = d.eigenesBild, let i = NSImage(contentsOfFile: e) { var f = CGRect(x: 0, y: 0, width: 384, height: 384); return i.cgImage(forProposedRect: &f, context: nil, hints: nil) }
        if d.art == .app, d.pfad == Self.kalender { return Self.rendern(KalenderBild(), 6) }
        switch d.art {
        case .minimiert: return Self.rendern(FensterBild(app: NSWorkspace.shared.icon(forFile: echterPfad(d.pfad ?? "/"))), 6)
        case .papierkorb: return Self.rendern(PapierkorbBild(voll: Papierkorb.voll), 6)
        case .paket: return Self.rendern(PaketBild(symbol: d.symbol ?? "bolt.fill", a: a, b: b), 6)
        case .ordner: let q = d.pfad ?? "", frei = Speicher.s.e.ordnerFrei.contains(q), o = NSHomeDirectory()
            return Self.rendern(OrdnerBild(vorschau: frei ? Ordner.neueste(q, 3).map { NSWorkspace.shared.icon(forFile: $0.path) } : [], symbol: q == o + "/Downloads" ? "arrow.down" : q == o + "/Documents" ? "doc.fill" : q == o + "/Desktop" ? "menubar.dock.rectangle" : q == o + "/Pictures" ? "photo.fill" : "folder.fill", a: a, b: b), 6)
        case .aktive: let l = laufende(); return Self.rendern(GruppeBild(bilder: l.suffix(4).map { NSWorkspace.shared.icon(forFile: echterPfad($0)) }, mehr: 0), 6)
        default: let i = NSWorkspace.shared.icon(forFile: echterPfad(d.pfad ?? "/")); i.size = NSSize(width: 256, height: 256); var f = CGRect(x: 0, y: 0, width: 384, height: 384); return i.cgImage(forProposedRect: &f, context: nil, hints: nil)
        }
    }
    func symboleNeu(_ a: Art) { for e in elemente where e.ding.art == a { e.bildSchluessel = "" }; aufbauen() }

    // MARK: Ein Bild
    @objc private func bild(_ link: CADisplayLink) {
        let anfang = CACurrentMediaTime(); defer { if messen { arbeit.append(CACurrentMediaTime() - anfang) } }; let jetzt = link.targetTimestamp; let dt = CGFloat(letzte == 0 ? link.duration : min(jetzt - letzte, 0.05)); if messen { bildzeiten.append(CACurrentMediaTime()) }; letzte = jetzt
        let schnell = ruhig; var ruht = true
        func f(_ x: inout Feder, _ d: CGFloat, _ b: CGFloat = 0.12) { if schnell { x.sofort() } else { x.schritt(dt, dauer: d, federn: b) }; if !x.ruht { ruht = false } }
        f(&lupe, lupe.ziel > lupe.x ? 0.24 : 0.34, 0); f(&versatz, versteckt ? 0.34 : 0.42, versteckt ? 0 : 0.18); f(&schildDa, 0.22, 0)
        if schnell { mausX = mausZiel } else { mausX += (mausZiel - mausX) * (1 - exp(-dt * 42)) }; if abs(mausX - mausZiel) > 0.05, lupe.x > 0.001 { ruht = false }
        for e in elemente { f(&e.da, 0.36, e.geht ? 0 : 0.2); f(&e.dx, 0.34, 0.1); f(&e.dy, 0.34, 0.15); f(&e.druck, 0.2, 0.25) }
        let fertig = elemente.filter { $0.geht && $0.da.x < 0.012 }
        if !fertig.isEmpty { fertig.forEach(entsorge); elemente.removeAll { $0.geht && $0.da.x < 0.012 }; ruht = false }

        CATransaction.begin(); CATransaction.setDisableActions(true)
        let P = T * 0.16, a = ordne(mausX, lupe.x), y0 = rand + P, hoehe = T + 2 * P, runter = versatz.x * (rand + hoehe + 12)
        leisteR = NSRect(x: a.links - P, y: rand - runter, width: a.rechts - a.links + 2 * P, height: hoehe)
        panel.alphaValue = versteckt && versatz.x > 0.99 ? 0 : 1
        if elemente.isEmpty { leisteR = .zero }
        grundAnsicht.frame = leisteR; if let g = grundAnsicht.subviews.first, raum.grund != 3 { glasEcke(g, T * 0.41) }
        farbEbene.frame = NSRect(origin: .zero, size: leisteR.size); farbEbene.cornerRadius = T * 0.41
        kante.path = CGPath(roundedRect: NSRect(origin: .zero, size: leisteR.size).insetBy(dx: 0.4, dy: 0.4), cornerWidth: min(T * 0.41, max(0, leisteR.width / 2 - 1)), cornerHeight: T * 0.41, transform: nil)
        for (i, e) in elemente.enumerated() {
            var w = a.b[i], x = a.x[i] + e.dx.x, y = y0 - runter + e.dy.x
            if e.ding.art.istSymbol { w = max(0, w) }
            if let h = e.huepft { let z = CACurrentMediaTime() - h, an = e.ding.pfad.flatMap { laeuft($0) }?.isFinishedLaunching == true
                if schnell || z > 9 || (an && z > 0.56 && z.truncatingRemainder(dividingBy: 0.56) < Double(dt) * 1.5) { e.huepft = nil; aufbauenSpaeter() } else { y += abs(sin(.pi * z / 0.56)) * T * 0.42; ruht = false } }
            if e === zieht { x = ziehP.x - griff.x * (e.ding.art.istSymbol ? w : e.ding.breite * T); y = ziehP.y - griff.y * T; if e.ding.art.istSymbol { w = T } }
            let art = e.ding.art, da = min(1, max(0, e === zieht ? 1 : e.da.x))
            if art.istSymbol, let b = e.ebene {
                let g = w, opt: CGFloat = e.ding.eigenesBild != nil || art == .ordner || art == .papierkorb ? 1 : art == .app ? 1.13 : 1.07, k = g * opt * (e === zieht ? 1.06 : e.druck.x); e.r = NSRect(x: x, y: y, width: g, height: g)
                b.frame = NSRect(x: x + (g - k) / 2, y: y + (g - k) / 2, width: k, height: k); b.opacity = Float(da * (e === zieht && draussen ? 0.55 : 1)); b.zPosition = e === zieht ? 10 : 0
                if let q = e.punkt { let d = max(3, T * 0.072); q.frame = NSRect(x: x + g / 2 - d / 2, y: rand - runter + P * 0.32, width: d, height: d); q.cornerRadius = d / 2; q.opacity = e === zieht ? 0 : Float(da) }
                let z = (art == .app ? e.ding.pfad : nil).flatMap { Zentrale.s.zaehler[AppKennung.von($0)] } ?? ""
                if z != e.zahlText { e.zahlText = z; e.zahl?.removeFromSuperlayer(); e.zahl = nil; if !z.isEmpty, let c = Self.rendern(ZaehlerBild(text: z), 4) { let q = CALayer(); q.contents = c; q.minificationFilter = .trilinear; q.zPosition = 5; symbole.layer?.addSublayer(q); e.zahl = q } }
                if let q = e.zahl, let c = q.contents { let i = c as! CGImage, h = g * 0.36; q.frame = NSRect(x: x + g - h * 0.82 - h * (CGFloat(i.width) / CGFloat(i.height) - 1) / 2, y: y + g - h * 0.9, width: h * CGFloat(i.width) / CGFloat(i.height), height: h); q.opacity = Float(da) }
            } else if let s = e.sicht {
                e.r = NSRect(x: x, y: y, width: max(1, e.ding.breite * T), height: T); s.setFrameOrigin(NSPoint(x: x - (e.ding.breite * T - (e === zieht ? e.ding.breite * T : w)) / 2, y: y)); s.alphaValue = e.geht ? da * da : da * (e === zieht && draussen ? 0.55 : 1)
            }
            let m = Zentrale.s.bearbeiten && ![.raumwahl, .minimiert].contains(art) && !e.ding.id.hasPrefix("lauf:") && e !== zieht
            if m, e.minus.superlayer == nil { deckel.addSublayer(e.minus) }
            if e.minus.superlayer != nil { let g = max(16, T * 0.34); e.minus.frame = NSRect(x: e.r.minX - g * 0.3, y: e.r.maxY - g * 0.72, width: g, height: g); e.minus.opacity = m ? Float(da) : 0 }
        }
        // Namensschild
        if let e = zieht { schildX = e.r.midX; schild.setFrameOrigin(NSPoint(x: schildX - schild.frame.width / 2, y: e.r.maxY + 8)) }
        else if let e = unter { schildX = e.r.midX; schild.setFrameOrigin(NSPoint(x: min(max(8, schildX - schild.frame.width / 2), panel.frame.width - schild.frame.width - 8), y: e.r.maxY + 10)) }
        schild.alphaValue = schildDa.x
        CATransaction.commit()
        if blase != nil, let e = blase?.element { blase?.folge(panel.convertToScreen(e.r), kante: panel.frame.minY + rand + hoehe, schirm: panel.screen) }
        if ruht, zieht == nil { takt?.isPaused = true; letzte = 0 }
    }
    private lazy var deckel: CALayer = { let v = NSView(frame: buehne.bounds); v.wantsLayer = true; v.autoresizingMask = [.width, .height]; buehne.addSubview(v, positioned: .above, relativeTo: symbole); return v.layer! }()
    private func aufbauenSpaeter() { DispatchQueue.main.async { MainActor.assumeIsolated { self.aufbauen() } } }

    // MARK: Maus
    private weak var unter: Element?
    private func element(_ p: NSPoint) -> Element? { elemente.first { !$0.geht && $0.ding.art != .trenner && p.x >= $0.r.minX - T * 0.065 && p.x < $0.r.maxX + T * 0.065 && p.y >= rand - 4 && p.y <= $0.r.maxY + 4 } }
    private func zone(_ e: Element, _ p: NSPoint) -> String? { let q = CGPoint(x: (p.x - e.r.minX) / T, y: 1 - (p.y - e.r.minY) / T); return zonen(e.ding).first { $0.r.insetBy(dx: -0.05, dy: -0.12).contains(q) }?.id }
    private func imBereich(_ p: NSPoint) -> Bool { !versteckt && (leisteR.insetBy(dx: -2, dy: 0).union(NSRect(x: leisteR.minX, y: 0, width: leisteR.width, height: 1)).contains(p) || (drin && elemente.contains { $0.ding.art.istSymbol && $0.r.insetBy(dx: -2, dy: -2).contains(p) }) || (Zentrale.s.bearbeiten && elemente.contains { $0.minus.frame.contains(p) })) }

    func maus(_ s: NSPoint) {
        let p = NSPoint(x: s.x - panel.frame.minX, y: s.y - panel.frame.minY), hier = p.x >= 0 && p.x < panel.frame.width
        // Am unteren Rand warten holt die versteckte Leiste hervor
        if versteckt, hier, p.y >= -1, p.y <= 2, NSEvent.pressedMouseButtons == 0 || p.y <= 1 { if randSeit == nil { randSeit = Date(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) { MainActor.assumeIsolated { if self.randSeit != nil, NSEvent.mouseLocation.y - self.panel.frame.minY <= 3 { self.zeigen(true) }; self.randSeit = nil } } } } else if p.y > 2 { randSeit = nil }
        if zieht != nil { return }
        let j = hier && imBereich(p); if panel.ignoresMouseEvents == j { panel.ignoresMouseEvents = !j }
        if j { mausZiel = p.x; if !drin { drin = true; if lupe.x < 0.02 { mausX = p.x } }; wartetWeg?.cancel(); wecken() }
        else if drin { drin = false; wecken(); setzeUnter(nil); if Zeiger.s.ueber != nil { Zeiger.s.ueber = nil } }
        lupe.ziel = j && !menueOffen && Speicher.s.e.lupe > 1.01 && !fremd ? 1 : 0
        if j { let e = element(p); setzeUnter(e); let z = e.flatMap { e in zone(e, p).map { e.ding.id + "/" + $0 } }; if Zeiger.s.ueber != z { Zeiger.s.ueber = z } }
        else if !versteckt, sollWeg, p.y > leisteR.maxY + 6 || !hier { spaeterWeg() }
    }
    private func setzeUnter(_ e: Element?) {
        let zeig = e.map { $0.ding.art.istSymbol && blase == nil && !menueOffen } ?? false
        if zeig, let e, unter !== e || schildDa.ziel == 0 { schildText(e.ding.anzeige, false) }
        if zeig { unter = e }; schildDa.ziel = zeig ? 1 : 0
    }
    private func schildText(_ t: String, _ weg: Bool) { schild.rootView = Schild(text: t.replacingOccurrences(of: ".app", with: ""), weg: weg); schild.setFrameSize(schild.fittingSize) }

    // Sichtbarkeit
    private var sollWeg: Bool { let v = Speicher.s.e.verhalten; return !Zentrale.s.bearbeiten && blase == nil && !menueOffen && zieht == nil && !fremd && (vollbild || (v == 1 && verdeckt) || v == 2) }
    private var vollbild = false, vonHandWeg = false
    func fenster(_ f: [NSRect]) {
        let s = NSScreen.screens.first { schluessel($0) == schirm }?.frame ?? panel.frame, l = panel.convertToScreen(NSRect(x: leisteR.minX, y: rand, width: leisteR.width, height: T * 1.32))
        vollbild = f.contains { $0.width >= s.width - 1 && $0.height >= s.height - 1 && $0.intersects(s) }; verdeckt = f.contains { $0.intersects(l.insetBy(dx: 2, dy: 3)) }
        if sollWeg { if !versteckt, !drin { spaeterWeg() } } else if versteckt, !vonHandWeg { zeigen(false) }
    }
    private func spaeterWeg() { if wartetWeg?.isCancelled == false { return }; let w = DispatchWorkItem { MainActor.assumeIsolated { self.wartetWeg = nil; if self.sollWeg, !self.drin { self.verstecken() } } }; wartetWeg = w; DispatchQueue.main.asyncAfter(deadline: .now() + 0.28, execute: w) }
    func zeigen(_ vonMaus: Bool) { guard versteckt else { return }; versteckt = false; vonHandWeg = false; versatz.ziel = 0; aufbauen(); if vonMaus { DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { MainActor.assumeIsolated { self.maus(NSEvent.mouseLocation) } } } }
    func verstecken() { guard !versteckt else { return }; versteckt = true; drin = false; panel.ignoresMouseEvents = true; lupe.ziel = 0; schildDa.ziel = 0; versatz.ziel = 1; wecken(); Zentrale.s.sammeln() }
    func umschalten() { if versteckt { zeigen(false) } else { vonHandWeg = true; blaseZu(); verstecken() } }

    // MARK: Klicken und Ziehen
    func runter(_ p: NSPoint) {
        if Zentrale.s.bearbeiten, let e = elemente.first(where: { $0.minus.superlayer != nil && $0.minus.opacity > 0.5 && $0.minus.frame.insetBy(dx: -4, dy: -4).contains(p) }) { haptik(); Speicher.s.entferne(e.ding.id); return }
        guard let e = element(p) else { return }
        let z = zone(e, p); gedrueckt = (e, z, p); if z == nil { e.druck.ziel = 0.9 } else { Zeiger.s.gedrueckt = e.ding.id + "/" + z! }; wecken()
    }
    func ziehe(_ p: NSPoint) {
        if let g = gedrueckt, zieht == nil, hypot(p.x - g.p.x, p.y - g.p.y) > 5, g.zone == nil, ![.raumwahl, .minimiert].contains(g.e.ding.art) {
            blaseZu(); zieht = g.e; g.e.druck.ziel = 1; lupe.ziel = 0; griff = NSPoint(x: min(1, max(0, (g.p.x - g.e.r.minX) / g.e.r.width)), y: min(1, max(0, (g.p.y - g.e.r.minY) / g.e.r.height))); schildDa.ziel = 0; haptik(); if let s = panel.screen { panel.setFrame(NSRect(x: panel.frame.minX, y: panel.frame.minY, width: panel.frame.width, height: s.frame.height), display: false); symbole.frame = buehne.bounds }; g.e.sicht.map { buehne.addSubview($0, positioned: .above, relativeTo: symbole) }
        }
        guard let e = zieht else { return }
        ziehP = p; let raus = p.y > rand + T * 2.1; if raus != draussen { draussen = raus; haptik(); e.da.ziel = raus ? 0 : 1; if raus { schildText("Entfernen", true) }; schildDa.ziel = raus ? 1 : 0 }
        if !raus { platziere(e, p.x + (0.5 - griff.x) * e.ding.breite * T) }
        wecken()
    }
    /// Schiebt e an die Stelle, die der Maus entspricht. Die Nachbarn gleiten zur Seite.
    private func platziere(_ e: Element, _ x: CGFloat) {
        guard let i = elemente.firstIndex(where: { $0 === e }) else { return }
        let a = ordne(0, 0); var ziel = i
        while ziel + 1 < elemente.count, x > a.ruheX[ziel + 1] + elemente[ziel + 1].ding.breite * T * 0.5 { ziel += 1 }
        while ziel > 0, elemente[ziel - 1].ding.art != .raumwahl, x < a.ruheX[ziel - 1] + elemente[ziel - 1].ding.breite * T * 0.5 { ziel -= 1 }
        if ziel != i { let v = Dictionary(uniqueKeysWithValues: zip(elemente.map { ObjectIdentifier($0) }, a.ruheX).map { ($0, $1) }); elemente.remove(at: i); elemente.insert(e, at: ziel); let n = ordne(0, 0).ruheX; for (j, x) in elemente.enumerated() where x !== e { x.dx.x += (v[ObjectIdentifier(x)] ?? n[j]) - n[j] }; haptik() }
    }
    func hoch(_ p: NSPoint) {
        Zeiger.s.gedrueckt = nil; let g = gedrueckt; gedrueckt = nil; g?.e.druck.ziel = 1; wecken()
        if let e = zieht {
            let a = ordne(0, 0); zieht = nil; schildDa.ziel = 0
            if draussen { draussen = false; e.geht = true; e.da = Feder(0.6, 0); if !e.ding.id.hasPrefix("lauf:") { Speicher.s.entferne(e.ding.id) } else { e.geht = false; e.da = Feder(0, 1) } }
            else { if let i = elemente.firstIndex(where: { $0 === e }) { e.dx.x = e.r.minX - a.ruheX[i]; e.dy.x = e.r.minY - (rand + T * 0.16) }; reihenfolge(e) }
            haptik(); aufbauen(); Zentrale.s.maus(); return
        }
        guard let g, element(p) === g.e, zone(g.e, p) == g.zone else { return }
        klick(g.e, g.zone)
    }
    /// Übernimmt die Reihenfolge der Leiste. Eine laufende App, die nach vorn gezogen wird, bleibt dauerhaft.
    private func reihenfolge(_ e: Element) {
        let r = raum; var z: [Ding] = [], platz = false; let sammel = r.dinge.first { $0.art == .aktive && $0.stil == 0 }
        let vorher = liste().map(\.id); guard elemente.filter({ !$0.geht }).map(\.ding.id) != vorher else { return }
        for x in elemente where !x.geht && ![.raumwahl, .minimiert].contains(x.ding.art) {
            if x.ding.id.hasPrefix("lauf:") {
                if x === e { let i = elemente.firstIndex { $0 === e }!, nachbarn = [i - 1, i + 1].filter { elemente.indices.contains($0) }.map { elemente[$0].ding.id.hasPrefix("lauf:") }
                    if !nachbarn.contains(true) || nachbarn.first == false { var d = x.ding; d.id = UUID().uuidString; x.ding = d; z.append(d); continue } }
                if !platz, let s = sammel { platz = true; z.append(s) }
            } else { z.append(x.ding) }
        }
        if !platz, let s = sammel { let i = r.dinge.firstIndex(of: s)!; let vor = r.dinge[..<i].last { $0.id != e.ding.id }; z.insert(s, at: vor.flatMap { v in z.firstIndex { $0.id == v.id } }.map { $0 + 1 } ?? min(i, z.count)) }
        Speicher.s.merken(); Speicher.s.aendere(r.id) { $0.dinge = z }
    }

    func klick(_ e: Element, _ zone: String?) {
        let d = e.ding
        switch (d.art, zone) {
        case (.musik, "spiel"): Musik.s.spiel(); case (.musik, "weiter"): Musik.s.weiter(); case (.musik, "zurueck"): Musik.s.zurueck()
        case (.fokus, "spiel"): Fokus.s.umschalten(); case (.klang, "spiel"): Klang.s.umschalten()
        case (.raumwahl, _): Zentrale.s.wechsel(schirm, um: 1)
        case (.minimiert, _): Minis.s.hole(d.id)
        case (.app, _): appKlick(e)
        case (.paket, _): e.huepft = CACurrentMediaTime(); wecken(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.56) { MainActor.assumeIsolated { e.huepft = nil } }; if (d.ziele ?? []).isEmpty { Fenster.s.paket(d.id) } else { for z in d.ziele! { Self.oeffne(z) } }
        case (.papierkorb, _): NSWorkspace.shared.open(URL(fileURLWithPath: NSHomeDirectory() + "/.Trash"))
        case (.termine, _) where !Kal.s.darfTermine: Kal.s.fragen(.event)
        case (.aufgaben, _) where !Kal.s.darfAufgaben: Kal.s.fragen(.reminder)
        case (.bild, _): if d.pfad == nil { bildWaehlen(d) }
        default: if blase?.element === e { blaseZu() } else { zeigeBlase(e) }
        }
    }
    static func oeffne(_ z: String) { if z.contains("://"), let u = URL(string: z), ["http", "https", "shortcuts", "mailto"].contains(u.scheme?.lowercased() ?? "") { NSWorkspace.shared.open(u) } else { let u = URL(fileURLWithPath: z); if z.hasSuffix(".app") { NSWorkspace.shared.openApplication(at: u, configuration: NSWorkspace.OpenConfiguration()) } else { NSWorkspace.shared.open(u) } } }
    private func appKlick(_ e: Element) {
        guard let p = e.ding.pfad else { return }
        guard p.hasSuffix(".app") else { Self.oeffne(p); return }
        if !FileManager.default.fileExists(atPath: p) { schildText("App nicht gefunden", true); return }
        if let a = laeuft(p) { if a.isActive, a.bundleIdentifier != "com.apple.finder" { a.hide(); return } } else { e.huepft = CACurrentMediaTime(); wecken() }
        NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: p), configuration: NSWorkspace.OpenConfiguration())      // öffnet auch minimierte Fenster wieder
    }
    func zeigeBlase(_ e: Element) { blaseZu(); Oben.s.zu(); setzeUnter(nil); schildDa.ziel = 0; blase = Blase(e, self); wecken(); Zentrale.s.sammeln() }
    func blaseZu() { guard let b = blase else { return }; blase = nil; b.zu(); Zentrale.s.sammeln(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { MainActor.assumeIsolated { Zentrale.s.maus() } } }
    func zeige(art: Art) { guard let e = elemente.first(where: { $0.ding.art == art && !$0.geht }) else { return }; if versteckt { zeigen(false) }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { MainActor.assumeIsolated { self.zeigeBlase(e) } } }

    // Räume wechseln: zwei Finger waagerecht
    func wische(_ e: NSEvent) { if e.phase == .began { wischen = 0; gewischt = false }; guard e.momentumPhase == [], !gewischt, abs(e.scrollingDeltaX) >= abs(e.scrollingDeltaY) else { return }; wischen += e.scrollingDeltaX; if abs(wischen) > 45 { gewischt = true; Zentrale.s.wechsel(schirm, um: wischen < 0 ? 1 : -1) } }

    // MARK: Menü
    func menue(_ p: NSPoint) {
        blaseZu(); let e = element(p), m = NSMenu(), s = Speicher.s!
        func i(_ t: String, _ b: String? = nil, an: Bool = false, _ f: @escaping () -> Void) -> NSMenuItem { let x = MenuPunkt(t, f); if let b { x.image = NSImage(systemSymbolName: b, accessibilityDescription: nil) }; x.state = an ? .on : .off; return x }
        func unterM(_ t: String, _ b: String, _ l: [NSMenuItem]) -> NSMenuItem { let x = NSMenuItem(title: t, action: nil, keyEquivalent: ""), n = NSMenu(); x.image = NSImage(systemSymbolName: b, accessibilityDescription: nil); l.forEach(n.addItem); x.submenu = n; return x }
        if let e, e.ding.art == .minimiert { let id = e.ding.id, q = e.ding.pfad ?? ""
            m.addItem(i("Fenster zurückholen", "arrow.up.left.and.arrow.down.right") { Minis.s.hole(id) }); m.addItem(i("Fenster schließen", "xmark") { Minis.s.schliesse(id) })
            if let a = laeuft(q) { m.addItem(i("\(a.localizedName ?? "App") beenden", "xmark.circle") { a.terminate() }) }
            m.addItem(.separator())
        } else if let e { let d = e.ding, fest = !d.id.hasPrefix("lauf:")
            if d.art == .app, let q = d.pfad {
                let a = laeuft(q)
                if a == nil { m.addItem(i("Öffnen", "arrow.up.forward.app") { self.appKlick(e) }) } else { m.addItem(i(a!.isHidden ? "Einblenden" : "Ausblenden", a!.isHidden ? "eye" : "eye.slash") { if a!.isHidden { a!.unhide() } else { a!.hide() } }); if a!.bundleIdentifier != "com.apple.finder" { m.addItem(i("Beenden", "xmark.circle") { a!.terminate() }) } }
                m.addItem(i("Im Finder zeigen", "folder") { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: q)]) })
                if fest { m.addItem(i("Symbol ändern …", "paintbrush") { self.symbolWaehlen(d) }); if d.eigenesBild != nil { m.addItem(i("Ursprüngliches Symbol", "arrow.uturn.backward") { s.aendereDing(d.id) { $0.eigenesBild = nil } }) } }
                else { m.addItem(i("In der Leiste behalten", "pin") { s.dazu(Ding(art: .app, pfad: q), raum: self.raum.id) }) }
            }
            if d.art.groessen.count > 1 { m.addItem(unterM("Größe", "arrow.left.and.right", d.art.groessen.map { g in i(["", "Klein", "Mittel", "Groß"][g], an: d.groesse == g) { s.aendereDing(d.id) { $0.groesse = g } } })) }
            if d.art.stile.count > 1 { m.addItem(unterM("Aussehen", "paintpalette", d.art.stile.enumerated().map { n, t in i(t, an: d.stil == n) { s.aendereDing(d.id) { $0.stil = n } } })) }
            if d.art == .paket { m.addItem(i("Startpaket bearbeiten …", "pencil") { Fenster.s.paket(d.id) }) }
            if d.art == .ordner || d.art == .paket { m.addItem(unterM("Farbe", "paintpalette", PALETTE.enumerated().map { n, t in i(t.name, an: (d.farbe ?? 0) == n) { s.aendereDing(d.id) { $0.farbe = n } } })) }
            if d.art == .ordner, let q = d.pfad { m.addItem(i("Im Finder öffnen", "folder") { NSWorkspace.shared.open(URL(fileURLWithPath: q)) }) }
            if d.art == .bild { m.addItem(i("Bild wählen …", "photo") { self.bildWaehlen(d) }) }
            if d.art == .wetter { m.addItem(i("Ort ändern …", "mappin.and.ellipse") { Fenster.s.zeigen(.inhalte) }) }
            if d.art == .stunde { m.addItem(i("Stundenzeiten …", "clock") { Fenster.s.zeigen(.inhalte) }) }
            if d.art == .papierkorb { m.addItem(i("Papierkorb leeren …", "trash.slash") { Papierkorb.leeren() }) }
            if OBEN.contains(d.art), !s.e.oben.contains(where: { $0.art == d.art }) { m.addItem(i("Auch oben in der Menüleiste", "menubar.arrow.up.rectangle") { s.obenDazu(d) }) }
            if d.art == .raumwahl { for r in s.e.raeume { m.addItem(i(r.name, r.symbol, an: r.id == raum.id) { Zentrale.s.wechsel(self.schirm, zu: r.id) }) } }
            else if fest { m.addItem(i("Entfernen", "minus.circle") { s.entferne(d.id) }) }
            m.addItem(.separator())
        }
        m.addItem(i("Widgets hinzufügen …", "plus.square.on.square") { Fenster.s.zeigen(.widgets, raum: self.raum.id) })
        if s.kannZurueck { m.addItem(i("Letzte Änderung zurücknehmen", "arrow.uturn.backward") { s.zurueck() }) }
        if e?.ding.art != .raumwahl, s.e.raeume.count > 1 { m.addItem(unterM("Raum", "square.stack", s.e.raeume.map { r in i(r.name, r.symbol, an: r.id == raum.id) { Zentrale.s.wechsel(self.schirm, zu: r.id) } })) }
        m.addItem(i("Einstellungen …", "gearshape") { Fenster.s.zeigen(.aussehen, raum: self.raum.id) })
        menueOffen = true; lupe.ziel = 0; setzeUnter(nil); wecken()
        m.popUp(positioning: nil, at: NSPoint(x: e?.r.minX ?? p.x, y: rand + T * 1.42 + m.size.height), in: buehne)
        menueOffen = false; Zentrale.s.maus(); Zentrale.s.ausweichen()
    }
    private func symbolWaehlen(_ d: Ding) { if let u = dateiWaehlen([.png, .jpeg, .icns, .heic, .tiff], "Symbol wählen") { Speicher.s.aendereDing(d.id) { $0.eigenesBild = kopie(u) } } }
    private func bildWaehlen(_ d: Ding) { if let u = dateiWaehlen([.image, .gif], "Bild wählen") { Speicher.s.aendereDing(d.id) { $0.pfad = kopie(u) } } }

    // MARK: Ablegen aus dem Finder und aus der Galerie
    func dateien(_ i: NSDraggingInfo) -> [URL] { i.draggingPasteboard.readObjects(forClasses: [NSURL.self]) as? [URL] ?? [] }
    private func ding(_ i: NSDraggingInfo) -> Ding? {
        if let u = dateien(i).first { if !u.isFileURL { return Ding(art: .paket, name: u.host ?? "Webseite", ziele: [u.absoluteString], symbol: "globe") }
            var o: ObjCBool = false; FileManager.default.fileExists(atPath: u.path, isDirectory: &o); return Ding(art: o.boolValue && !u.path.hasSuffix(".app") && !NSWorkspace.shared.isFilePackage(atPath: u.path) ? .ordner : .app, pfad: u.path) }
        let t = (i.draggingPasteboard.string(forType: .string) ?? "").split(separator: ":"); if t.count == 4, t[0] == "dockwerk", let a = Art(rawValue: String(t[1])) { return Ding(art: a, groesse: Int(t[2]) ?? 1, stil: Int(t[3]) ?? 0) }
        return nil
    }
    private func ziel(_ i: NSDraggingInfo, _ p: NSPoint) -> Element? {      // auf ein vorhandenes Symbol statt daneben
        let d = dateien(i).filter(\.isFileURL); guard !d.isEmpty, abwurf == nil || element(p) !== abwurf, let e = element(p), abs(p.x - e.r.midX) < e.r.width * 0.33 else { return nil }
        if e.ding.art == .papierkorb || e.ding.art == .ordner { return e }
        if e.ding.art == .app, !d.contains(where: { $0.path.hasSuffix(".app") }), e.ding.pfad?.hasSuffix(".app") == true { return e }
        return nil
    }
    func drueber(_ i: NSDraggingInfo) -> NSDragOperation {
        let p = i.draggingLocation; fremd = true; lupe.ziel = 0; schildDa.ziel = 0
        if let z = ziel(i, p) { elemente.forEach { $0.druck.ziel = $0 === z ? 1.14 : 1 }; if let a = abwurf { a.geht = true; a.da.ziel = 0; abwurf = nil }; wecken(); return .generic }
        elemente.forEach { $0.druck.ziel = 1 }
        guard p.y < rand + T * 1.8, let d = ding(i) else { raus(); fremd = true; return [] }
        if abwurf == nil { let e = Element(d); let a = ordne(0, 0), n = a.ruheX.indices.first { p.x < a.ruheX[$0] + elemente[$0].ding.breite * T / 2 } ?? elemente.count; elemente.insert(e, at: max(n, elemente.first?.ding.art == .raumwahl ? 1 : 0)); let r = raum; zeichne(e, Look(T: T, kachel: r.kachel, farbe: r.farbe, grund: r.grund), r); abwurf = e; haptik() } else { platziere(abwurf!, p.x) }
        wecken(); return .copy
    }
    func raus() { fremd = false; elemente.forEach { $0.druck.ziel = 1 }; if let a = abwurf { a.geht = true; a.da.ziel = 0; abwurf = nil }; wecken() }
    func fallen(_ i: NSDraggingInfo) -> Bool {
        let d = dateien(i).filter(\.isFileURL); fremd = false; elemente.forEach { $0.druck.ziel = 1 }
        if let z = ziel(i, i.draggingLocation) {
            switch z.ding.art {
            case .papierkorb: NSWorkspace.shared.recycle(d) { _, _ in DispatchQueue.main.async { MainActor.assumeIsolated { Papierkorb.voll = true; self.symboleNeu(.papierkorb) } } }
            case .ordner: Ordner.bewege(d, nach: z.ding.pfad ?? ""); symboleNeu(.ordner)
            default: if let q = z.ding.pfad { NSWorkspace.shared.open(d, withApplicationAt: URL(fileURLWithPath: q), configuration: NSWorkspace.OpenConfiguration()) } }
            haptik(); return true
        }
        guard let a = abwurf, let n = elemente.firstIndex(where: { $0 === a }) else { return false }
        let nach = elemente[(n + 1)...].first { e in !e.geht && raum.dinge.contains { $0.id == e.ding.id } }?.ding.id; abwurf = nil
        Speicher.s.dazu(a.ding, raum: raum.id, bei: nach.flatMap { x in raum.dinge.firstIndex { $0.id == x } } ?? raum.dinge.count); haptik(); return true
    }
    // Für den Probelauf
    func mitte(_ a: Art) -> NSPoint? { elemente.first { $0.ding.art == a && !$0.geht }.map { let r = panel.convertToScreen($0.r); return NSPoint(x: r.midX, y: r.midY) } }
}
@MainActor func dateiWaehlen(_ t: [UTType], _ titel: String, mehrere: Bool = false) -> URL? { let o = NSOpenPanel(); o.allowedContentTypes = t; o.message = titel; NSApp.activate(ignoringOtherApps: true); return o.runModal() == .OK ? o.url : nil }
/// Eigene Bilder werden kopiert, damit sie auch nach dem Aufräumen des Originals da sind.
@MainActor func kopie(_ u: URL) -> String { let o = Speicher.s.ordner.appendingPathComponent("bilder"); try? FileManager.default.createDirectory(at: o, withIntermediateDirectories: true); let z = o.appendingPathComponent(UUID().uuidString + "." + u.pathExtension); return (try? FileManager.default.copyItem(at: u, to: z)) != nil ? z.path : u.path }

final class Knoten: NSAccessibilityElement { var tu: () -> Void = {}, lage: () -> NSRect = { .zero }; override func accessibilityPerformPress() -> Bool { tu(); return true }; override func accessibilityFrame() -> NSRect { lage() } }

struct Schild: View { let text: String, weg: Bool
    var body: some View { Text(text).font(.system(size: 12.5, weight: .medium)).lineLimit(1).foregroundStyle(.white).padding(.horizontal, 11).padding(.vertical, 5).background(Capsule().fill(weg ? Color(hex: 0xC2412D) : Color(hex: 0x1D2027, 0.92))).overlay(Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 0.6)).fixedSize() } }

/// Nimmt alle Mausereignisse selbst an, die Widgets zeichnen nur.
final class Buehne: NSView {
    weak var l: Leiste?
    override func hitTest(_ p: NSPoint) -> NSView? { self }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func updateTrackingAreas() { trackingAreas.forEach(removeTrackingArea); addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self)) }
    override func mouseMoved(with e: NSEvent) { l?.maus(NSEvent.mouseLocation) }
    override func mouseExited(with e: NSEvent) { l?.maus(NSEvent.mouseLocation) }
    override func mouseDown(with e: NSEvent) { if e.modifierFlags.contains(.control) { l?.menue(e.locationInWindow) } else { l?.runter(e.locationInWindow) } }
    override func mouseDragged(with e: NSEvent) { l?.ziehe(e.locationInWindow) }
    override func mouseUp(with e: NSEvent) { l?.hoch(e.locationInWindow) }
    override func rightMouseDown(with e: NSEvent) { l?.menue(e.locationInWindow) }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); DispatchQueue.main.async { MainActor.assumeIsolated { self.l?.aufbauen() } } }
    override func scrollWheel(with e: NSEvent) { l?.wische(e) }
    override func draggingEntered(_ i: NSDraggingInfo) -> NSDragOperation { l?.drueber(i) ?? [] }
    override func draggingUpdated(_ i: NSDraggingInfo) -> NSDragOperation { l?.drueber(i) ?? [] }
    override func draggingExited(_ i: NSDraggingInfo?) { l?.raus() }
    override func performDragOperation(_ i: NSDraggingInfo) -> Bool { l?.fallen(i) ?? false }
}

enum Ordner {
    static func neueste(_ p: String, _ n: Int) -> [URL] {
        let k: Set<URLResourceKey> = [.addedToDirectoryDateKey, .contentModificationDateKey]
        return ((try? FileManager.default.contentsOfDirectory(at: URL(fileURLWithPath: p), includingPropertiesForKeys: Array(k), options: .skipsHiddenFiles)) ?? []).map { u -> (URL, Date) in let v = try? u.resourceValues(forKeys: k); return (u, v?.addedToDirectoryDate ?? v?.contentModificationDate ?? .distantPast) }.sorted { $0.1 > $1.1 }.prefix(n).map(\.0)
    }
    /// Bewegt Dateien, ohne Vorhandenes zu überschreiben.
    static func bewege(_ d: [URL], nach p: String) {
        for u in d where u.deletingLastPathComponent().path != p { var z = URL(fileURLWithPath: p).appendingPathComponent(u.lastPathComponent), n = 2; while FileManager.default.fileExists(atPath: z.path) { let e = u.pathExtension; z = URL(fileURLWithPath: p).appendingPathComponent(u.deletingPathExtension().lastPathComponent + " \(n)" + (e.isEmpty ? "" : "." + e)); n += 1 }; try? FileManager.default.moveItem(at: u, to: z) }
    }
}
@MainActor enum Papierkorb {
    static var voll = (try? FileManager.default.contentsOfDirectory(atPath: NSHomeDirectory() + "/.Trash"))?.contains { $0 != ".DS_Store" } ?? true
    static func leeren() {
        let a = NSAlert(); a.messageText = "Papierkorb leeren?"; a.informativeText = "Alles im Papierkorb wird endgültig gelöscht. Das lässt sich nicht zurücknehmen."; a.addButton(withTitle: "Leeren").hasDestructiveAction = true; a.addButton(withTitle: "Abbrechen"); NSApp.activate(ignoringOtherApps: true)
        guard a.runModal() == .alertFirstButtonReturn else { return }
        Task { if await skript("tell application \"Finder\"\nset w to warns before emptying of trash\nset warns before emptying of trash to false\nempty trash\nset warns before emptying of trash to w\nend tell\nreturn \"ok\"") != nil { voll = false } else if let n = await skript("tell application \"Finder\" to return (count of items of trash) as text") { voll = n != "0" }; Zentrale.s.leisten.forEach { $0.symboleNeu(.papierkorb) } }
    }
}
final class MenuPunkt: NSMenuItem {
    private let tu: () -> Void
    init(_ t: String, _ f: @escaping () -> Void) { tu = f; super.init(title: t, action: #selector(los), keyEquivalent: ""); target = self }
    required init(coder: NSCoder) { fatalError() }
    @objc func los() { tu() }
}
