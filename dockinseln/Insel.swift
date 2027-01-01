// Dockinseln – eine Insel auf einem Bildschirm: Zeichnen, Lupe, Ziehen, Klicks. Steht still, wenn nichts passiert.
import AppKit
import SwiftUI
import QuartzCore

final class Panel: NSPanel { override var canBecomeKey: Bool { false }; override var canBecomeMain: Bool { false } }

@MainActor final class Element {
    var ding: Ding; let bild = CALayer(); var punkt: CALayer?
    var da = Feder(0, 1), du = Feder(0), druck = Feder(1), geht = false, r = NSRect.zero, schl = "", huepft: CFTimeInterval?
    init(_ d: Ding) { ding = d; bild.contentsGravity = .resizeAspect; bild.minificationFilter = .trilinear; bild.actions = ["contents": NSNull()] }
}
struct Schild: View { let t: String; var weg = false
    var body: some View { Text(t).font(.system(size: 12.5, weight: .semibold)).lineLimit(1).foregroundStyle(.white).padding(.horizontal, 10).frame(height: 25).background(Capsule().fill(weg ? Color(hex: 0xB43A26) : Color(hex: 0x15171B, 0.92))).overlay(Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 0.7)).frame(maxWidth: 210).fixedSize() } }

@MainActor final class InselSicht: NSObject {
    let id: String, schirm: String
    private(set) var i: Insel
    let panel = Panel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    private let buehne = Buehne(), grund = NSView(), fx = NSView(), symbole = NSView(), schild = NSHostingView(rootView: Schild(t: ""))
    private var glas: NSView?, glasArt = -1, ton = CALayer(), kante = CAShapeLayer(), effekte = Effekte()
    private(set) var elemente: [Element] = []
    private var lupe = Feder(0), mausU: CGFloat = 0, mausZiel: CGFloat = 0, klapp = Feder(0), weg = Feder(0), schildDa = Feder(0)
    private var takt: CADisplayLink?, letzte: CFTimeInterval = 0
    private(set) var T: CGFloat = 46, leiste = NSRect.zero, versteckt = false
    private var drin = false, menue = false, L: CGFloat = 0, H: CGFloat = 0, unter: Element?, raus: DispatchWorkItem?
    private var druck: (e: Element?, p: NSPoint, g: NSPoint)?, zieht: Element?, ziehP = NSPoint.zero, griffP = NSPoint.zero, draussen = false, bewegt = false, start = NSPoint.zero
    private var fremd = false
    var bildzeiten: [Double] = [], arbeit: [Double] = [], messen = false
    var steht: Bool { takt?.isPaused ?? true }

    init(_ insel: Insel, _ s: NSScreen) {
        i = insel; id = insel.id; schirm = schluessel(s); super.init()
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.hidesOnDeactivate = false; panel.ignoresMouseEvents = true; panel.isReleasedWhenClosed = false; panel.animationBehavior = .none; panel.acceptsMouseMovedEvents = true
        buehne.l = self; buehne.wantsLayer = true; panel.contentView = buehne
        for v in [grund, fx, symbole] { v.wantsLayer = true; buehne.addSubview(v) }; buehne.addSubview(schild); schild.alphaValue = 0
        fx.layer?.masksToBounds = true; fx.layer?.cornerCurve = .continuous; fx.layer?.addSublayer(ton); fx.layer?.addSublayer(effekte.ebene); symbole.layer?.addSublayer(kante); kante.fillColor = nil
        buehne.registerForDraggedTypes([.fileURL, .URL])
        takt = buehne.displayLink(target: self, selector: #selector(bild)); takt?.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120); takt?.add(to: .main, forMode: .common)
        setze(insel, neu: true); panel.orderFrontRegardless()
    }
    func schliessen() { takt?.invalidate(); takt = nil; panel.orderOut(nil) }
    func wecken() { if takt?.isPaused == true { takt?.isPaused = false; letzte = 0 } }
    private var bs: NSScreen { NSScreen.screens.first { schluessel($0) == schirm } ?? NSScreen.screens[0] }

    // MARK: Richtung. u läuft entlang der Insel: waagerecht nach rechts, senkrecht nach unten.
    private var quer: Bool { !i.senkrecht }
    private var nachOben: Bool { i.y < 0.5 }
    private var nachLinks: Bool { i.x > 0.5 }
    private func u(_ p: NSPoint) -> CGFloat { quer ? p.x : H - p.y }
    private func kasten(_ a: CGFloat, _ w: CGFloat) -> NSRect {
        let P = T * 0.16
        if quer { return NSRect(x: a, y: nachOben ? leiste.minY + P : leiste.maxY - P - w, width: w, height: w) }
        return NSRect(x: nachLinks ? leiste.maxX - P - w : leiste.minX + P, y: H - a - w, width: w, height: w)
    }

    // MARK: Inhalt
    private func liste() -> [Ding] {
        var l: [Ding] = []; if i.klappbar { l.append(Ding(id: "pfeil", art: .pfeil)) }
        if !(i.zu && i.klappbar) { l += i.dinge; if i.griff && !i.fest { l.append(Ding(id: "griff", art: .griff)) } }
        return l.isEmpty ? [Ding(id: "griff", art: .griff)] : l
    }
    func setze(_ neu: Insel, neu erst: Bool = false) {
        let alt = i; i = neu
        if zieht != nil { return }
        panel.level = neu.ebene == 1 ? NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1) : NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.floatingWindow)) + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        if alt.ebene == 2, neu.ebene != 2 { zeigen() }
        // Elemente abgleichen, Verschwundenes läuft weich hinaus
        let l = liste(), da = Dictionary(elemente.map { ($0.ding.id, $0) }, uniquingKeysWith: { a, _ in a }), vor = Dictionary(zip(elemente, ordne(0, 0).ruheX).map { ($0.ding.id, $1) }, uniquingKeysWith: { a, _ in a })
        let ids = Set(l.map(\.id)), reihe = elemente.filter { ids.contains($0.ding.id) }.map(\.ding.id)
        var f: [Element] = l.map { d in if let e = da[d.id] { e.ding = d; e.geht = false; e.da.ziel = 1; return e }; return Element(d) }
        for (n, e) in elemente.enumerated() where !ids.contains(e.ding.id) { e.geht = true; e.da.ziel = 0; f.insert(e, at: min(n, f.count)) }
        elemente = f
        for e in f where e.bild.superlayer == nil { symbole.layer?.addSublayer(e.bild) }
        // Größe passend zum Bildschirm
        let n = (i.dinge.reduce(CGFloat(0)) { $0 + $1.art.breite }) + 1, platz = quer ? bs.frame.width : bs.visibleFrame.height
        T = floor(max(22, min(CGFloat(i.groesse), (platz - 40) / (n + CGFloat(i.dinge.count + 1) * 0.13 + 0.4))))
        let voll = laenge(i.dinge.map(\.art) + (i.klappbar ? [.pfeil] : []) + (i.griff && !i.fest ? [.griff] : [])), jetzt = laenge(l.map(\.art))
        klapp.ziel = (jetzt - voll) / 2; if erst { klapp.sofort() }
        ruheLaenge = voll; rahmen(0)
        if !erst, reihe == f.filter({ !$0.geht && vor[$0.ding.id] != nil }).map(\.ding.id) {} else if !erst { let x = ordne(0, 0).ruheX; for (k, e) in f.enumerated() { if let v = vor[e.ding.id] { e.du.x += v - x[k] } } }
        if erst || ruhig { for e in elemente { e.da.sofort() } }
        aussehen(); for e in elemente where !e.geht { zeichne(e) }
        effekte.setze(i); effekte.an = i.effekte && !ruhig
        buehne.setAccessibilityElement(true); buehne.setAccessibilityRole(.group); buehne.setAccessibilityLabel("Insel \(i.name)")
        buehne.setAccessibilityChildren(elemente.filter { !$0.geht && $0.ding.art != .trenner }.map { e in let k = Knoten(); k.tu = { [weak self, weak e] in if let e { self?.klick(e) } }; k.setAccessibilityRole(.button); k.setAccessibilityLabel(e.ding.art == .pfeil ? (i.zu ? "Ausklappen" : "Einklappen") : e.ding.art == .griff ? "Menü" : e.ding.anzeige); k.setAccessibilityParent(buehne); k.lage = { [weak self, weak e] in guard let self, let e else { return .zero }; return self.panel.convertToScreen(e.r) }; return k })
        wecken()
    }
    private var ruheLaenge: CGFloat = 0
    /// Das Fenster ist größer als die Insel, damit Lupe und Namen Platz haben. Beim Ziehen bekommt es rundum mehr Raum.
    private func rahmen(_ mehr: CGFloat) {
        L = ruheLaenge + 2 * (T * 2.8 * max(0, CGFloat(i.lupe) - 1) + 40 + mehr); let dick = T * 1.32, seite = mehr + (quer ? T * CGFloat(i.lupe) + 50 : max(T * CGFloat(i.lupe) + 30, 250))
        let g = quer ? NSSize(width: L, height: dick + 2 * seite) : NSSize(width: dick + 2 * seite, height: L), m = mitte(); H = g.height
        let r = NSRect(x: m.x - g.width / 2, y: m.y - g.height / 2, width: g.width, height: g.height); if panel.frame != r { panel.setFrame(r, display: false) }; symbole.frame = buehne.bounds
    }
    private func laenge(_ a: [Art]) -> CGFloat { a.reduce(CGFloat(0)) { $0 + $1.breite * T } + CGFloat(max(0, a.count - 1)) * T * 0.13 + 2 * T * 0.16 }
    /// Mitte der Insel auf dem Bildschirm, immer ganz im Bild.
    private func mitte() -> NSPoint {
        let s = bs.frame, v = bs.visibleFrame, dick = T * 1.32, b = quer ? ruheLaenge : dick, h = quer ? dick : ruheLaenge, r: CGFloat = 8
        let x = s.minX + CGFloat(i.x) * s.width, y = s.minY + CGFloat(i.y) * s.height
        return NSPoint(x: min(max(x, v.minX + b / 2 + r), max(v.minX + b / 2 + r, v.maxX - b / 2 - r)), y: min(max(y, v.minY + h / 2 + r), max(v.minY + h / 2 + r, v.maxY - h / 2 - r)))
    }
    private func ordne(_ m: CGFloat, _ st: CGFloat) -> Anordnung {
        Anordnung(elemente.map { .init(breite: $0.ding.art.breite, da: max(0, $0.da.x), lupe: $0.ding.art.gross && $0 !== zieht) }, kachel: T, luecke: T * 0.13, mitte: L / 2 + klapp.x, maus: m, staerke: st, faktor: CGFloat(i.lupe))
    }
    private func aussehen() {
        let ecke = T * 0.41
        if glasArt != i.stil { glasArt = i.stil; glas?.removeFromSuperview(); glas = i.stil == 0 ? glasAnsicht(ecke, klar: true) : i.stil == 1 ? unschaerfe(ecke) : nil; if let g = glas { grund.addSubview(g) } }
        grund.appearance = NSAppearance(named: i.dunkel ? .darkAqua : .aqua)
        let basis: NSColor = switch i.stil { case 2: i.tonAn ? NSColor(hex: i.ton) : NSColor(hex: i.dunkel ? 0x17191E : 0xF4F5F2); case 3: .clear; default: i.tonAn ? NSColor(hex: i.ton, CGFloat(i.tonStaerke)) : i.dunkel ? NSColor(hex: 0x0E1014, i.stil == 0 ? 0.34 : 0.2) : NSColor(white: 1, alpha: i.stil == 0 ? 0.24 : 0.15) }
        ton.backgroundColor = basis.cgColor
        kante.strokeColor = i.rand && i.stil != 3 ? NSColor(hex: i.randFarbe, CGFloat(i.randDeckung)).cgColor : nil; kante.lineWidth = [0.6, 1.2, 2.2, 3.5][min(max(i.randBreite, 0), 3)]
    }
    private var hellesZeichen: Bool { i.stil == 2 && i.tonAn ? NSColor(hex: i.ton).usingColorSpace(.sRGB)!.brightnessComponent < 0.75 : i.dunkel }
    private static var merk: [String: CGImage] = [:]
    private func zeichne(_ e: Element) {
        let d = e.ding, z = hellesZeichen; var k = "\(d.art)|\(d.pfad)|\(i.symbole)|\(i.symbolFarbe)|"
        switch d.art {
        case .pfeil: k += "\(i.zu)\(quer)\(z)"; case .griff, .trenner: k += "\(quer)\(z)"
        case .uhr: let t = Calendar.current.dateComponents([.hour, .minute], from: Date()); k += "\(t.hour ?? 0):\(t.minute ?? 0)"
        case .datei: k += "\((try? FileManager.default.attributesOfItem(atPath: d.pfad)[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0)"
        default: break }
        if k != e.schl { e.schl = k
            if let m = Self.merk[k] { e.bild.contents = m } else if let b = male(d, z) { if d.art == .app || d.art == .web { Self.merk[k] = b }; e.bild.contents = b }
        }
        let an = d.art == .app && i.punkte && NSWorkspace.shared.runningApplications.contains { $0.activationPolicy == .regular && $0.bundleIdentifier == AppKennung.von(d.pfad) }
        if an, e.punkt == nil { let p = CALayer(); symbole.layer?.addSublayer(p); e.punkt = p } else if !an { e.punkt?.removeFromSuperlayer(); e.punkt = nil }
        e.punkt?.backgroundColor = (z ? NSColor.white : .black).withAlphaComponent(0.8).cgColor
    }
    private func male(_ d: Ding, _ hell: Bool) -> CGImage? {
        let f = hell ? Color.white : .black
        switch d.art {
        case .app, .datei: guard let b = symbolBild(d.pfad) else { return nil }; return Symbolstil.neu(b, d.art == .app ? i.symbole : 0, i.symbolFarbe, d.art == .app ? Symbolstil.zeichen[AppKennung.von(d.pfad)] : nil)
        case .web: let n = d.anzeige, h = FARBEN[1 + Int(n.unicodeScalars.reduce(0) { $0 &+ $1.value } % 7)].hex
            guard let b = rendern(ZStack { RoundedRectangle(cornerRadius: 23, style: .continuous).fill(LinearGradient(colors: [Color(hex: h), Color(hex: h).opacity(0.72)], startPoint: .top, endPoint: .bottom)).background(RoundedRectangle(cornerRadius: 23, style: .continuous).fill(.black)).padding(12.5); Text(n.prefix(1).uppercased()).font(.system(size: 54, weight: .bold, design: .rounded)).foregroundStyle(.white) }.frame(width: 128, height: 128), 2) else { return nil }
            return i.symbole == 0 ? b : Symbolstil.neu(b, i.symbole, i.symbolFarbe, nil)
        case .uhr: let t = Calendar.current.dateComponents([.hour, .minute], from: Date()), m = Double(t.minute ?? 0), s = Double(t.hour ?? 0) + m / 60
            return rendern(ZStack { RoundedRectangle(cornerRadius: 23, style: .continuous).fill(Color(hex: 0x17191E)).padding(12.5); Circle().fill(.white).frame(width: 82, height: 82)
                ForEach(0..<12, id: \.self) { n in Capsule().fill(.black.opacity(n % 3 == 0 ? 0.8 : 0.3)).frame(width: 2.4, height: n % 3 == 0 ? 8 : 5).offset(y: -34).rotationEffect(.degrees(Double(n) * 30)) }
                Capsule().fill(.black).frame(width: 5, height: 23).offset(y: -10).rotationEffect(.degrees(s * 30)); Capsule().fill(.black).frame(width: 3.6, height: 33).offset(y: -15).rotationEffect(.degrees(m * 6)); Circle().fill(Color(hex: 0xC44E33)).frame(width: 7, height: 7) }.frame(width: 128, height: 128))
        case .pfeil: return rendern(Image(systemName: quer ? (i.zu ? "chevron.right" : "chevron.left") : (i.zu ? "chevron.down" : "chevron.up")).font(.system(size: 40, weight: .bold)).foregroundStyle(f.opacity(0.85)).frame(width: 64, height: 64))
        case .griff: return rendern(VStack(spacing: 9) { ForEach(0..<3, id: \.self) { _ in Capsule().fill(f.opacity(0.75)).frame(width: 42, height: 5.5) } }.frame(width: 64, height: 64))
        case .trenner: return rendern(Capsule().fill(f.opacity(0.3)).frame(width: quer ? 3 : 44, height: quer ? 44 : 3).frame(width: 64, height: 64))
        }
    }
    func uhrNeu() { for e in elemente where e.ding.art == .uhr && !e.geht { zeichne(e) } }
    func punkteNeu() { for e in elemente where e.ding.art == .app && !e.geht { zeichne(e) }; wecken() }

    // MARK: Ein Bild
    @objc private func bild(_ link: CADisplayLink) {
        let t0 = CACurrentMediaTime(); defer { if messen { arbeit.append(CACurrentMediaTime() - t0) } }; if messen { bildzeiten.append(t0) }
        let jetzt = link.targetTimestamp, dt = CGFloat(letzte == 0 ? 1.0 / 120 : min(jetzt - letzte, 0.05)); letzte = jetzt
        let schnell = ruhig; var ruht = true
        func f(_ x: inout Feder, _ d: CGFloat, _ b: CGFloat = 0.12) { if schnell { x.sofort() } else { x.schritt(dt, dauer: d, federn: b) }; if !x.ruht { ruht = false } }
        f(&lupe, lupe.ziel > lupe.x ? 0.24 : 0.34, 0); f(&schildDa, 0.2, 0); f(&klapp, 0.38, 0); f(&weg, 0.36, 0)
        if schnell { mausU = mausZiel } else { mausU += (mausZiel - mausU) * (1 - exp(-dt * 42)) }; if abs(mausU - mausZiel) > 0.05, lupe.x > 0.001 { ruht = false }
        for e in elemente { f(&e.da, 0.38, e.geht ? 0 : 0.15); f(&e.du, 0.34, 0.1); f(&e.druck, 0.2, 0.25) }
        let fertig = elemente.filter { $0.geht && $0.da.x < 0.012 }; if !fertig.isEmpty { for e in fertig { e.bild.removeFromSuperlayer(); e.punkt?.removeFromSuperlayer() }; elemente.removeAll { $0.geht && $0.da.x < 0.012 }; ruht = false }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        let P = T * 0.16, dick = T + 2 * P, a = ordne(mausU, lupe.x), g = buehne.bounds.size, sch = weg.x * (dick + 14)
        if quer { leiste = NSRect(x: a.links - P, y: (g.height - dick) / 2 + (nachOben ? -sch : sch), width: a.rechts - a.links + 2 * P, height: dick) }
        else { leiste = NSRect(x: (g.width - dick) / 2 + (nachLinks ? sch : -sch), y: H - a.rechts - P, width: dick, height: a.rechts - a.links + 2 * P) }
        let ecke = min(T * 0.41, leiste.width / 2, leiste.height / 2)
        grund.frame = leiste; glas?.frame = grund.bounds; if let v = glas { setzeEcke(v, ecke) }
        fx.frame = leiste; fx.layer?.cornerRadius = ecke; ton.frame = fx.bounds; effekte.lege(fx.bounds, quer: quer)
        let b = kante.lineWidth / 2; kante.path = CGPath(roundedRect: leiste.insetBy(dx: b, dy: b), cornerWidth: max(1, ecke - b), cornerHeight: max(1, ecke - b), transform: nil)
        panel.alphaValue = versteckt ? max(0, 1 - weg.x * 1.1) : 1
        for (k, e) in elemente.enumerated() {
            let da = min(1, max(0, e.da.x)); var w = max(0.01, a.b[k]), r = NSRect.zero
            if e === zieht { w = T; r = NSRect(x: ziehP.x - griffP.x * w, y: ziehP.y - griffP.y * w, width: w, height: w) }
            else if e.ding.art.gross { r = kasten(a.x[k] + e.du.x, w) }
            else { let m = a.x[k] + w / 2 + e.du.x; r = quer ? NSRect(x: m - w / 2, y: leiste.midY - T / 2, width: w, height: T) : NSRect(x: leiste.midX - T / 2, y: H - m - w / 2, width: T, height: w) }
            if let h = e.huepft { let z = jetzt - h; if schnell || z > 1.68 { e.huepft = nil } else { let v = abs(sin(.pi * z / 0.56)) * T * 0.34; r.origin.x += quer ? 0 : (nachLinks ? -v : v); r.origin.y += quer ? (nachOben ? v : -v) : 0; ruht = false } }
            e.r = r; let opt: CGFloat = e.ding.art.gross ? 1.14 : 1, q = (e.ding.art.gross ? w : T * 0.56) * opt * (e === zieht ? 1.08 : e.druck.x) * (e.ding.art.gross ? 1 : 0.4 + 0.6 * da)
            e.bild.bounds = CGRect(x: 0, y: 0, width: q, height: q); e.bild.position = CGPoint(x: r.midX, y: r.midY); e.bild.opacity = Float(e === zieht ? (draussen ? 0.6 : 1) : da); e.bild.zPosition = e === zieht ? 9 : 0
            if let p = e.punkt { let d = max(3, T * 0.075); p.cornerRadius = d / 2; p.opacity = e === zieht ? 0 : Float(da)
                p.frame = quer ? NSRect(x: r.midX - d / 2, y: nachOben ? leiste.minY + P * 0.28 : leiste.maxY - P * 0.28 - d, width: d, height: d) : NSRect(x: nachLinks ? leiste.maxX - P * 0.28 - d : leiste.minX + P * 0.28, y: r.midY - d / 2, width: d, height: d) }
        }
        if let e = zieht ?? unter { let s = schild.frame.size, r = e.r
            schild.setFrameOrigin(quer ? NSPoint(x: r.midX - s.width / 2, y: nachOben ? r.maxY + 9 : r.minY - 9 - s.height) : NSPoint(x: nachLinks ? r.minX - 10 - s.width : r.maxX + 10, y: r.midY - s.height / 2)) }
        schild.alphaValue = schildDa.x
        CATransaction.commit()
        if ruht, zieht == nil { takt?.isPaused = true; letzte = 0 }
    }

    // MARK: Maus
    private func element(_ p: NSPoint) -> Element? { elemente.first { !$0.geht && $0.ding.art != .trenner && $0.r.insetBy(dx: quer ? -T * 0.065 : -T * 0.16, dy: quer ? -T * 0.16 : -T * 0.065).contains(p) } }
    private func imBereich(_ p: NSPoint) -> Bool { !versteckt && (leiste.insetBy(dx: -1, dy: -1).contains(p) || (drin && elemente.contains { $0.ding.art.gross && $0.r.contains(p) })) }
    private var amRand: Bool { let m = mitte(), s = bs.frame, d = T * 0.66 + 30; return quer ? min(m.y - s.minY, s.maxY - m.y) < d + (nachOben ? bs.visibleFrame.minY - s.minY : 30) : min(m.x - s.minX, s.maxX - m.x) < d }
    /// Zwischen Insel und Bildschirmkante zählt noch als „auf der Insel“.
    private func nahe(_ s: NSPoint) -> Bool { let r = panel.convertToScreen(leiste).insetBy(dx: -12, dy: -12), f = bs.frame
        let kante = quer ? NSRect(x: r.minX, y: nachOben ? f.minY - 1 : r.midY, width: r.width, height: nachOben ? r.midY - f.minY + 1 : f.maxY - r.midY + 1) : NSRect(x: nachLinks ? r.midX : f.minX - 1, y: r.minY, width: nachLinks ? f.maxX - r.midX + 1 : r.midX - f.minX + 1, height: r.height)
        return r.union(kante).contains(s) }
    func maus(_ s: NSPoint) {
        if zieht != nil || bewegt { return }
        let p = panel.convertPoint(fromScreen: s), j = imBereich(p)
        if panel.ignoresMouseEvents == j { panel.ignoresMouseEvents = !j }
        if versteckt { let f = bs.frame, r = panel.convertToScreen(NSRect(x: quer ? leiste.minX : 0, y: quer ? 0 : leiste.minY, width: quer ? leiste.width : 1, height: quer ? 1 : leiste.height))
            let am = quer ? (s.x >= r.minX && s.x <= r.maxX && (nachOben ? s.y <= f.minY + 2 : s.y >= f.maxY - 2)) : (s.y >= r.minY && s.y <= r.maxY && (nachLinks ? s.x >= f.maxX - 2 : s.x <= f.minX + 2)); if am { zeigen() }; return }
        if j { raus?.cancel(); raus = nil; mausZiel = u(p); if !drin { drin = true; if lupe.x < 0.02 { mausU = mausZiel } }; setzeUnter(element(p)); wecken() }
        else { if drin { drin = false; setzeUnter(nil); wecken() }; if i.ebene == 2, nahe(s) { raus?.cancel(); raus = nil } else if i.ebene == 2, raus == nil, amRand { let w = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { guard let self else { return }; self.raus = nil; if !self.drin, !self.menue, self.i.ebene == 2, self.zieht == nil { self.verstecken() } } }; raus = w; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: w) } }
        let z: CGFloat = j && !menue && !fremd && i.lupe > 1.01 ? 1 : 0; if lupe.ziel != z { lupe.ziel = z; wecken() }
    }
    func verstecken() { guard !versteckt else { return }; versteckt = true; panel.ignoresMouseEvents = true; weg.ziel = 1; lupe.ziel = 0; schildDa.ziel = 0; wecken() }
    func zeigen() { raus?.cancel(); raus = nil; guard versteckt else { return }; versteckt = false; weg.ziel = 0; wecken(); nach(0.35) { [weak self] in self?.maus(NSEvent.mouseLocation) } }
    private func setzeUnter(_ e: Element?) {
        let zeig = i.namen && !menue && !fremd && (e?.ding.art.gross ?? false)
        if zeig, let e, e !== unter || schildDa.ziel == 0 { text(e.ding.anzeige) }
        unter = zeig ? e : unter; let z: CGFloat = zeig ? 1 : 0; if schildDa.ziel != z { schildDa.ziel = z; wecken() }
    }
    private func text(_ t: String, weg: Bool = false) { schild.rootView = Schild(t: t, weg: weg); schild.setFrameSize(schild.fittingSize) }
    func runter(_ p: NSPoint) { let e = element(p); druck = (e, p, NSEvent.mouseLocation); start = mitte(); if let e { e.druck.ziel = 0.9; wecken() } }
    func ziehe(_ p: NSPoint) {
        guard let d = druck else { return }; let m = NSEvent.mouseLocation
        if !bewegt, zieht == nil { guard hypot(m.x - d.g.x, m.y - d.g.y) > 5 else { return }
            lupe.ziel = 0; schildDa.ziel = 0; d.e?.druck.ziel = 1
            if let e = d.e, e.ding.art.gross { if i.fest { druck = nil; return }; zieht = e; griffP = NSPoint(x: min(1, max(0, (d.p.x - e.r.minX) / e.r.width)), y: min(1, max(0, (d.p.y - e.r.minY) / e.r.height))); haptik(); rahmen(700); ziehP = panel.convertPoint(fromScreen: m); wecken(); return }
            else if !i.fest { bewegt = true } else { druck = nil; return } }
        if bewegt { schiebe(NSPoint(x: start.x + m.x - d.g.x, y: start.y + m.y - d.g.y), m); return }
        guard let e = zieht else { return }; ziehP = p
        let ab = quer ? max(p.y - leiste.maxY, leiste.minY - p.y) : max(p.x - leiste.maxX, leiste.minX - p.x), fort = ab > T * 0.75
        if fort != draussen { draussen = fort; haptik(); e.da.ziel = fort ? 0 : 1; if fort { text("Entfernen", weg: true) }; schildDa.ziel = fort ? 1 : 0 }
        if !fort { let x = u(p), k = elemente.firstIndex { $0 === e }!, r = ordne(0, 0); var z = k
            func fest(_ n: Int) -> Bool { [.pfeil, .griff].contains(elemente[n].ding.art) }
            while z + 1 < elemente.count, !fest(z + 1), x > r.ruheX[z + 1] + elemente[z + 1].ding.art.breite * T * 0.5 { z += 1 }
            while z > 0, !fest(z - 1), x < r.ruheX[z - 1] + elemente[z - 1].ding.art.breite * T * 0.5 { z -= 1 }
            if z != k { let v = Dictionary(uniqueKeysWithValues: zip(elemente.map { ObjectIdentifier($0) }, r.ruheX)); elemente.remove(at: k); elemente.insert(e, at: z); let n = ordne(0, 0).ruheX; for (j, x) in elemente.enumerated() where x !== e { x.du.x += (v[ObjectIdentifier(x)] ?? n[j]) - n[j] }; haptik() } }
        wecken()
    }
    private var rastX = false, rastY = false
    private func schiebe(_ z: NSPoint, _ m: NSPoint) {
        let s = NSScreen.screens.first { $0.frame.contains(m) } ?? bs, f = s.frame, v = s.visibleFrame, dick = T * 1.32, b = quer ? ruheLaenge : dick, h = quer ? dick : ruheLaenge; var x = z.x, y = z.y
        let rx = [f.midX, v.minX + b / 2 + 8, v.maxX - b / 2 - 8].first { abs($0 - x) < 11 }, ry = [f.midY, v.minY + h / 2 + 8, v.maxY - h / 2 - 8].first { abs($0 - y) < 11 }
        if let rx { x = rx }; if let ry { y = ry }; if (rx != nil) != rastX || (ry != nil) != rastY { rastX = rx != nil; rastY = ry != nil; if rastX || rastY { haptik() } }
        let g = panel.frame.size; panel.setFrameOrigin(NSPoint(x: x - g.width / 2, y: y - g.height / 2)); ziel = (s, x, y)
    }
    private var ziel: (NSScreen, CGFloat, CGFloat)?
    func hoch(_ p: NSPoint) {
        let d = druck; druck = nil; d?.e?.druck.ziel = 1; wecken()
        if bewegt { bewegt = false; if let z = ziel { let f = z.0.frame, n = schluessel(z.0); ziel = nil; Lager.merken(); Lager.aendere(id) { i in i.x = Double((z.1 - f.minX) / f.width); i.y = Double((z.2 - f.minY) / f.height); if n != schirm, !i.schirme.contains("*") { i.schirme = (i.schirme.filter { $0 != schirm } + [n]).reduce(into: []) { if !$0.contains($1) { $0.append($1) } } } } }; setze(Lager.insel(id) ?? i); return }
        if let e = zieht { zieht = nil; schildDa.ziel = 0
            if draussen { draussen = false; Lager.merken(); e.da = Feder(0.5, 0); Lager.aendere(id) { $0.dinge.removeAll { $0.id == e.ding.id } } }
            else { let r = ordne(0, 0); if let k = elemente.firstIndex(where: { $0 === e }) { e.du.x = (quer ? e.r.minX : H - e.r.maxY) - r.ruheX[k] }
                let neu = elemente.filter { !$0.geht && ![.pfeil, .griff].contains($0.ding.art) }.map(\.ding); if neu != i.dinge { Lager.merken(); Lager.aendere(id) { $0.dinge = neu } } }
            if let n = Lager.insel(id) { setze(n) }; haptik(); maus(NSEvent.mouseLocation); return }
        if let e = d?.e, element(p) === e { klick(e) }
    }
    func klick(_ e: Element) {
        switch e.ding.art {
        case .pfeil: Lager.aendere(id) { $0.zu.toggle() }; haptik()
        case .griff: zeigeMenue(e.r)
        case .uhr: NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app"))
        case .web: oeffne(e.ding.pfad); e.huepft = CACurrentMediaTime()
        case .app, .datei:
            guard FileManager.default.fileExists(atPath: e.ding.pfad) else { text("Nicht mehr vorhanden", weg: true); schildDa.ziel = 1; unter = e; wecken(); return }
            let k = AppKennung.von(e.ding.pfad), a = NSWorkspace.shared.runningApplications.first { $0.bundleIdentifier == k }
            if let a, a.isActive, k != "com.apple.finder" { a.hide(); return }
            if a == nil, e.ding.art == .app { e.huepft = CACurrentMediaTime() }; oeffne(e.ding.pfad)
        case .trenner: break }
        wecken()
    }
    // MARK: Menü
    private func zeigeMenue(_ r: NSRect) { let m = menueFuer(nil); menue = true; setzeUnter(nil); lupe.ziel = 0; m.popUp(positioning: nil, at: NSPoint(x: r.minX, y: nachOben && quer ? r.maxY + CGFloat(m.items.count) * 22 + 14 : r.minY - 6), in: buehne); menue = false; maus(NSEvent.mouseLocation) }
    func rechts(_ e: NSEvent) { let p = buehne.convert(e.locationInWindow, from: nil), x = element(p); menue = true; setzeUnter(nil); lupe.ziel = 0; wecken(); NSMenu.popUpContextMenu(menueFuer(x?.ding.art.gross == true ? x : nil), with: e, for: buehne); menue = false; maus(NSEvent.mouseLocation) }
    func menueFuer(_ e: Element?) -> NSMenu {
        let m = NSMenu(), id = id
        if let d = e?.ding { m.addItem(MenuPunkt("Öffnen", "arrow.up.forward.app") { [weak self] in if let e { self?.klick(e) } })
            if d.art == .app || d.art == .datei { m.addItem(MenuPunkt("Im Finder zeigen", "folder") { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: d.pfad)]) }) }
            if d.art == .app, let a = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == AppKennung.von(d.pfad) }), a.bundleIdentifier != "com.apple.finder" { m.addItem(MenuPunkt("App beenden", "xmark.circle") { a.terminate() }) }
            m.addItem(MenuPunkt("Aus der Insel entfernen", "minus.circle") { Lager.merken(); Lager.aendere(id) { $0.dinge.removeAll { $0.id == d.id } } }); m.addItem(.separator()) }
        m.addItem(MenuPunkt("„\(i.name)“ einstellen …", "slider.horizontal.3") { Fenster.s.zeigen(id) })
        m.addItem(MenuPunkt("App oder Datei hinzufügen …", "plus") { waehle(id) })
        m.addItem(MenuPunkt(i.senkrecht ? "Waagerecht legen" : "Senkrecht stellen", i.senkrecht ? "rectangle" : "rectangle.portrait") { Lager.merken(); Lager.aendere(id) { $0.senkrecht.toggle() } })
        m.addItem(MenuPunkt("Position sperren", "lock", an: i.fest) { Lager.aendere(id) { $0.fest.toggle() } })
        if Lager.kannZurueck { m.addItem(MenuPunkt("Letzte Änderung zurücknehmen", "arrow.uturn.backward") { Lager.zurueck() }) }
        m.addItem(.separator()); m.addItem(MenuPunkt("Duplizieren", "plus.square.on.square") { Lager.neue(wie: Lager.insel(id)) }); m.addItem(MenuPunkt("Ausblenden", "eye.slash") { Lager.aendere(id) { $0.sichtbar = false } }); m.addItem(MenuPunkt("Neue Insel", "plus.rectangle") { Fenster.s.zeigen(Lager.neue()) })
        return m
    }
    // MARK: Ablegen aus dem Finder
    private func stelle(_ p: NSPoint) -> Int { let x = u(p), r = ordne(0, 0).ruheX; return elemente.enumerated().filter { ![.pfeil, .griff].contains($1.ding.art) && !$1.geht && r[$0] + $1.ding.art.breite * T / 2 < x }.count }
    private func zielApp(_ p: NSPoint, _ u: [URL]) -> Element? { guard !u.isEmpty, u.allSatisfy({ $0.isFileURL && $0.pathExtension != "app" }), let e = element(p), e.ding.art == .app, e.r.insetBy(dx: T * 0.18, dy: T * 0.1).contains(p) else { return nil }; return e }
    private func urls(_ s: NSDraggingInfo) -> [URL] { s.draggingPasteboard.readObjects(forClasses: [NSURL.self]) as? [URL] ?? [] }
    func ueber(_ s: NSDraggingInfo) -> NSDragOperation { let p = s.draggingLocation, l = urls(s); fremd = true; lupe.ziel = 0; if let e = zielApp(p, l) { text("Mit \(e.ding.anzeige) öffnen"); unter = e; schildDa.ziel = 1 } else if let e = element(p) ?? elemente.last { text("Hier ablegen"); unter = e; schildDa.ziel = 1 }; wecken(); return .copy }
    func weg(_ s: NSDraggingInfo?) { fremd = false; schildDa.ziel = 0; wecken() }
    func ablegen(_ s: NSDraggingInfo) -> Bool { let p = s.draggingLocation, l = urls(s); defer { weg(nil) }; guard !l.isEmpty else { return false }
        if let e = zielApp(p, l) { NSWorkspace.shared.open(l, withApplicationAt: URL(fileURLWithPath: e.ding.pfad), configuration: NSWorkspace.OpenConfiguration()); return true }
        Lager.dazu(l.map(Ding.aus), id, bei: stelle(p)); haptik(); return true }
}
final class Knoten: NSAccessibilityElement { var tu: () -> Void = {}, lage: () -> NSRect = { .zero }; override func accessibilityPerformPress() -> Bool { tu(); return true }; override func accessibilityFrame() -> NSRect { lage() } }
final class Buehne: NSView { weak var l: InselSicht?
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }; override func hitTest(_ p: NSPoint) -> NSView? { self }; override var mouseDownCanMoveWindow: Bool { false }
    private func p(_ e: NSEvent) -> NSPoint { convert(e.locationInWindow, from: nil) }
    override func mouseDown(with e: NSEvent) { if e.modifierFlags.contains(.control) { l?.rechts(e) } else { l?.runter(p(e)) } }; override func mouseDragged(with e: NSEvent) { l?.ziehe(p(e)) }; override func mouseUp(with e: NSEvent) { l?.hoch(p(e)) }; override func rightMouseDown(with e: NSEvent) { l?.rechts(e) }
    override func draggingEntered(_ s: NSDraggingInfo) -> NSDragOperation { l?.ueber(s) ?? [] }; override func draggingUpdated(_ s: NSDraggingInfo) -> NSDragOperation { l?.ueber(s) ?? [] }; override func draggingExited(_ s: NSDraggingInfo?) { l?.weg(s) }; override func performDragOperation(_ s: NSDraggingInfo) -> Bool { l?.ablegen(s) ?? false } }
@MainActor func waehle(_ id: String) { let o = NSOpenPanel(); o.allowsMultipleSelection = true; o.canChooseDirectories = true; o.directoryURL = URL(fileURLWithPath: "/Applications"); o.prompt = "Hinzufügen"; NSApp.activate(ignoringOtherApps: true); if o.runModal() == .OK { Lager.dazu(o.urls.map(Ding.aus), id) } }

// MARK: Effekte. Laufen auf der Grafikkarte, das Programm selbst rechnet dabei nichts.
@MainActor final class Effekte {
    let ebene = CALayer(); private var schnee: CALayer?, flocken: [(CALayer, CGFloat)] = [], hoehe: CGFloat = 0, dichte = 1.0, mass: CGFloat = 1, feuer: CAEmitterLayer?, strahl: CAGradientLayer?, kennung = "", quer = true
    var an = true { didSet { ebene.isHidden = !an } }
    private static func punkt(_ r: CGFloat) -> CGImage? { let n = 32, c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; let g = CGGradient(colorsSpace: nil, colors: [CGColor(gray: 1, alpha: 1), CGColor(gray: 1, alpha: 0.9), CGColor(gray: 1, alpha: 0)] as CFArray, locations: [0, r, 1])!; c.drawRadialGradient(g, startCenter: CGPoint(x: 16, y: 16), startRadius: 0, endCenter: CGPoint(x: 16, y: 16), endRadius: 16, options: []); return c.makeImage() }
    func setze(_ i: Insel) {
        let k = "\(i.schnee)\(i.strahlen)\(i.feuerwerk)\(i.effekt)\(i.senkrecht)\(i.groesse)"; guard k != kennung else { return }; kennung = k; quer = !i.senkrecht
        let st = [Float(0.5), 1, 1.9][min(max(i.effekt, 0), 2)], m = CGFloat(i.groesse / 46)
        ebene.sublayers?.forEach { $0.removeFromSuperlayer() }; schnee = nil; flocken = []; feuer = nil; strahl = nil
        if i.strahlen { let g = CAGradientLayer(); g.type = .conic; g.startPoint = CGPoint(x: 0.5, y: 0.5); g.endPoint = CGPoint(x: 0.5, y: 1); var c: [CGColor] = [], o: [NSNumber] = []; let n = 9
            for j in 0..<n { let b = Double(j) / Double(n), v = 1 / Double(n); for (d, a) in [(0.0, 0.0), (0.32, 0.0), (0.5, 0.26 * Double(st)), (0.68, 0.0)] { o.append(NSNumber(value: b + d * v)); c.append(CGColor(srgbRed: 1, green: 0.95, blue: 0.8, alpha: min(0.6, a))) } }; c.append(c[0]); o.append(1)
            g.colors = c; g.locations = o; let a = CABasicAnimation(keyPath: "transform.rotation.z"); a.fromValue = 0; a.toValue = -2 * Double.pi; a.duration = 38; a.repeatCount = .infinity; a.isRemovedOnCompletion = false; g.add(a, forKey: "dreh"); ebene.addSublayer(g); strahl = g }
        if i.schnee { let v = CALayer(); ebene.addSublayer(v); schnee = v; dichte = Double(st); mass = m; hoehe = 0 }
        if i.feuerwerk { let e = CAEmitterLayer(); e.emitterShape = .line; e.renderMode = .unordered
            let r = CAEmitterCell(); r.birthRate = 2 * st; r.lifetime = 0.9; r.velocity = 14 * m; r.velocityRange = 8 * m; r.emissionLongitude = .pi / 2; r.emissionRange = 0.5; r.color = CGColor(srgbRed: 0.9, green: 0.65, blue: 0.6, alpha: 1); r.redRange = 0.3; r.greenRange = 0.7; r.blueRange = 0.8
            let b = CAEmitterCell(); b.birthRate = 1000; b.beginTime = 0.84; b.duration = 0.05; b.lifetime = 0.95; b.lifetimeRange = 0.3; b.velocity = 38 * m; b.velocityRange = 10 * m; b.emissionRange = 2 * .pi; b.yAcceleration = -14; b.scale = 0.17 * m; b.scaleSpeed = -0.07 * m; b.alphaSpeed = -0.7; b.contents = Self.punkt(0.3); b.color = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
            r.emitterCells = [b]; e.emitterCells = [r]; ebene.addSublayer(e); feuer = e }
    }
    /// Jede Flocke fällt in einer endlosen Schleife mit eigenem Tempo und Startpunkt.
    private func flockenNeu(_ s: CALayer, _ r: CGRect) {
        flocken.forEach { $0.0.removeFromSuperlayer() }; flocken = []; hoehe = quer ? r.height : r.height + 90; let bild = Self.punkt(0.4), n = Int(min(70, max(8, (r.width * hoehe / 620) * dichte))); var z = SystemRandomNumberGenerator()
        for _ in 0..<n { let g = CGFloat.random(in: 1.8...4.4, using: &z) * mass, f = CALayer(); f.contents = bild; f.frame = CGRect(x: 0, y: 0, width: g, height: g); f.opacity = Float.random(in: 0.55...1, using: &z); f.anchorPoint = .zero
            let d = Double(hoehe + 10) / (Double(g / mass) * Double.random(in: 4.2...6.5, using: &z)), fall = CABasicAnimation(keyPath: "position.y"); fall.fromValue = r.height + g; fall.toValue = r.height + g - hoehe - 10; fall.duration = d; fall.repeatCount = .infinity; fall.timeOffset = Double.random(in: 0..<d, using: &z); fall.isRemovedOnCompletion = false
            let weh = CABasicAnimation(keyPath: "transform.translation.x"); weh.fromValue = -3.5 * mass; weh.toValue = 3.5 * mass; weh.duration = Double.random(in: 1.6...3.2, using: &z); weh.autoreverses = true; weh.repeatCount = .infinity; weh.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut); weh.timeOffset = Double.random(in: 0..<3, using: &z); weh.isRemovedOnCompletion = false
            f.add(fall, forKey: "fall"); f.add(weh, forKey: "weh"); s.addSublayer(f); flocken.append((f, CGFloat.random(in: 0...1, using: &z))) }
    }
    func lege(_ r: CGRect, quer: Bool) {
        ebene.frame = r
        if let s = schnee { s.frame = r; if r.height > hoehe || hoehe > r.height + 220 { flockenNeu(s, r) }; CATransaction.begin(); CATransaction.setDisableActions(true); for (f, x) in flocken { f.frame.origin.x = x * r.width }; CATransaction.commit() }
        if let s = strahl { let g = hypot(r.width, r.height) * 1.1; s.bounds = CGRect(x: 0, y: 0, width: g, height: g); s.position = CGPoint(x: r.midX, y: quer ? r.maxY + 4 : r.midY) }
        // Die Funken zünden verteilt über die ganze Insel
        if let f = feuer { f.frame = r; f.emitterShape = .rectangle; f.emitterPosition = CGPoint(x: r.midX, y: r.midY + (quer ? 0 : -r.width * 0.2)); f.emitterSize = CGSize(width: r.width * (quer ? 0.94 : 0.6), height: max(1, quer ? r.height * 0.5 : r.height * 0.88)) }
    }
}
