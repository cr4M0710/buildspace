// Randnotiz – Reiter am Bildschirmrand: Geometrie, Mausverfolgung, Fenster.
import AppKit
import SwiftUI
import Combine

/// Alle Maße der Reiter. Eine Quelle für Zeichnung und Mausprüfung. Rechtecke lokal, Ursprung oben links.
struct Geo {
    var seite: Seite, sicht: NSRect, anzahl: Int, pos: Double, pille: CGFloat      // anzahl ohne Plus
    var n: Int { anzahl + 1 }
    let luft: CGFloat = 30
    var lang: CGFloat { let platz = (seite.hochkant ? sicht.height : sicht.width) - 90; return max(10, min(seite.hochkant ? 32 : 44, platz / CGFloat(n) - luecke)) }
    var luecke: CGFloat { n > 14 ? 5 : 11 }
    var summe: CGFloat { CGFloat(n) * lang + CGFloat(n - 1) * luecke }
    let pH: CGFloat = 32, pG: CGFloat = 7
    var spalte: CGFloat { CGFloat(n) * pH + CGFloat(n - 1) * pG }
    var groesse: NSSize { seite.hochkant ? NSSize(width: pille + luft + 10, height: summe + 2 * luft) : NSSize(width: max(summe, pille) + 2 * luft, height: spalte + 14 + luft) }
    var fenster: NSRect {
        let g = groesse
        if seite.hochkant {
            let y = min(max(sicht.maxY - CGFloat(pos) * sicht.height - g.height / 2, sicht.minY - luft + 6), sicht.maxY - g.height + luft - 6)
            return NSRect(x: seite == .rechts ? sicht.maxX - g.width : sicht.minX, y: y.rounded(), width: g.width, height: g.height)
        }
        let x = min(max(sicht.minX + CGFloat(pos) * sicht.width - g.width / 2, sicht.minX - luft + 6), sicht.maxX - g.width + luft - 6)
        return NSRect(x: x.rounded(), y: seite == .oben ? sicht.maxY - g.height : sicht.minY, width: g.width, height: g.height)
    }
    func klein(_ i: Int, dick d: CGFloat = 5) -> CGRect {
        let a = luft + CGFloat(i) * (lang + luecke), g = groesse
        switch seite {
        case .rechts: return CGRect(x: g.width - d, y: a, width: d, height: lang)
        case .links: return CGRect(x: 0, y: a, width: d, height: lang)
        case .oben, .unten:
            let x = (g.width - summe) / 2 + CGFloat(i) * (lang + luecke)
            return CGRect(x: x, y: seite == .oben ? 0 : g.height - d, width: lang, height: d)
        }
    }
    func gross(_ i: Int) -> CGRect {
        let g = groesse
        switch seite {
        case .rechts: return CGRect(x: g.width - pille, y: klein(i).minY, width: pille, height: lang)
        case .links: return CGRect(x: 0, y: klein(i).minY, width: pille, height: lang)
        case .oben: return CGRect(x: (g.width - pille) / 2, y: 12 + CGFloat(i) * (pH + pG), width: pille, height: pH)
        case .unten: return CGRect(x: (g.width - pille) / 2, y: g.height - 12 - spalte + CGFloat(i) * (pH + pG), width: pille, height: pH)
        }
    }
    func global(_ r: CGRect) -> NSRect { let f = fenster; return NSRect(x: f.minX + r.minX, y: f.maxY - r.maxY, width: r.width, height: r.height) }
    var kleinZone: NSRect { (0..<n).map { global(klein($0)) }.reduce(NSRect.null) { $0.union($1) } }
    var grossZone: NSRect { (0..<n).map { global(gross($0)) }.reduce(kleinZone) { $0.union($1) } }
    /// Welcher Eintrag liegt unter der Maus? Lücken zählen zum nächsten Eintrag.
    func index(_ p: NSPoint, gross g: Bool) -> Int? {
        let halb = (g && !seite.hochkant ? pG : luecke) / 2
        return (0..<n).first { i in
            let r = global(g ? gross(i) : klein(i))
            return seite.hochkant || g ? (p.y >= r.minY - halb && p.y < r.maxY + halb) : (p.x >= r.minX - halb && p.x < r.maxX + halb)
        }
    }
    static func naechste(_ p: NSPoint, _ f: NSRect) -> (Seite, Double) {
        let d: [(Seite, CGFloat)] = [(.rechts, f.maxX - p.x), (.links, p.x - f.minX), (.oben, f.maxY - p.y), (.unten, p.y - f.minY)]
        let s = d.min { $0.1 < $1.1 }!.0
        let q = s.hochkant ? (f.maxY - p.y) / f.height : (p.x - f.minX) / f.width
        return (s, Double(min(max(q, 0.02), 0.98)))
    }
}

final class Tafel: NSPanel {
    var schluessel = false
    init(schluessel: Bool) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        self.schluessel = schluessel
        isOpaque = false; backgroundColor = .clear; hasShadow = false; hidesOnDeactivate = false; isReleasedWhenClosed = false
        level = .statusBar; collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        acceptsMouseMovedEvents = true; animationBehavior = .none
    }
    override var canBecomeKey: Bool { schluessel }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ r: NSRect, to s: NSScreen?) -> NSRect { r }
}
final class Wirt<V: View>: NSHostingView<V> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var safeAreaInsets: NSEdgeInsets { NSEdgeInsets() }
}

@MainActor final class Rand: ObservableObject {
    static var s: Rand!
    let ablage: Ablage
    @Published var offen: String?               // Notiz, deren Karte sichtbar ist
    @Published var da = false                   // Karte eingefahren (für die Animation)
    @Published var namen = false
    @Published var zeigt: Int?                  // Eintrag unter der Maus
    @Published var weg = false { didSet { zeichneNeu() } }
    @Published var beamer = false { didSet { if beamer != oldValue { zeichneNeu() } } }
    @Published var angeheftet = false
    @Published var klappe: String?              // offenes Aufklappfeld in der Karte
    @Published var faellig = Set<String>()
    @Published var geo = Geo(seite: .rechts, sicht: .zero, anzahl: 0, pos: 0.4, pille: 124)
    @Published var ziehtReiter = false
    weak var editor: NotizText?
    var letzte: String?
    let reiter = Tafel(schluessel: false), karte = Tafel(schluessel: true)
    static let saum: CGFloat = 64               // Platz für Schatten und Leuchten
    private var betreten = false, trotzdem = false
    private var seitWann = Date(), kandidat: Int?, raus: Date?
    private var takt: Timer?, uhr: Timer?, abos = Set<AnyCancellable>(), zugStart: NSPoint?, zugNr = 0
    private var schliessLauf = 0
    var bewegt: Bool { !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    init(_ a: Ablage) {
        ablage = a
        reiter.contentView = Wirt(rootView: ReiterAnsicht(rand: self, ablage: a))
        karte.contentView = Wirt(rootView: KartenAnsicht(rand: self, ablage: a))
        karte.setAccessibilityLabel("Notiz")
    }
    func los() {
        a_abos()
        NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { [weak self] _ in self?.maus() }
        NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { [weak self] e in self?.maus(); return e }
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in self?.klickDaneben() }
        ziehWache()
        uhr = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.sekunde() } }
        uhr?.tolerance = 0.2
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.anordnen() } }
        anordnen(); sekunde()
    }
    private func a_abos() {
        ablage.$notizen.map { $0.filter(\.aktiv).map { "\($0.id)\($0.name)" } }.removeDuplicates().sink { [weak self] _ in DispatchQueue.main.async { MainActor.assumeIsolated { self?.anordnen() } } }.store(in: &abos)
        ablage.$e.removeDuplicates().sink { [weak self] _ in DispatchQueue.main.async { MainActor.assumeIsolated { self?.anordnen() } } }.store(in: &abos)
    }

    var schirm: NSScreen {
        NSScreen.screens.first { ablage.e.schirm != 0 && Self.nummer($0) == ablage.e.schirm } ?? NSScreen.screens.first ?? NSScreen.main!
    }
    static func nummer(_ s: NSScreen) -> UInt32 { (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0 }

    // MARK: Anordnen
    func anordnen() {
        guard !ziehtReiter else { return }
        let a = ablage.aktive, f = NSFont.systemFont(ofSize: 13, weight: .semibold)
        let b = (a.map(\.name) + ["Neue Notiz"]).map { ($0 as NSString).size(withAttributes: [.font: f]).width }.max() ?? 80
        // visibleFrame: Reiter stehen neben dem Dock und unter der Menüleiste, nie darunter.
        geo = Geo(seite: ablage.e.seite, sicht: schirm.visibleFrame, anzahl: a.count, pos: ablage.e.pos, pille: min(max(b + 78, 132), 240).rounded())
        beamer = ablage.e.beamerSchutz && NSScreen.screens.contains { CGDisplayIsInMirrorSet(Self.nummer($0)) != 0 }
        if !beamer { trotzdem = false }
        for p in [reiter, karte] {
            p.sharingType = ablage.e.verstecktBeiAufnahme ? .none : .readOnly
            p.appearance = [nil, NSAppearance(named: .aqua), NSAppearance(named: .darkAqua)][min(max(ablage.e.thema, 0), 2)]
        }
        reiter.setFrame(geo.fenster, display: true)
        if let o = offen { if ablage[o]?.aktiv == true { karte.setFrame(kartenRahmen(o), display: true) } else { schliessen(sofort: true) } }
        zeichneNeu()
    }
    var versteckt: Bool { weg || (beamer && !trotzdem) }
    private func zeichneNeu() {
        if versteckt { namen = false; if offen != nil { schliessen(sofort: true) }; reiter.orderOut(nil) }
        else if !reiter.isVisible { reiter.orderFrontRegardless() }
        maus()
    }
    func allesUmschalten() {
        if versteckt { weg = false; trotzdem = beamer } else { trotzdem = false; weg = !beamer; if beamer { zeichneNeu(); return } }
        anordnen()
    }
    func kartenInhalt(_ id: String) -> NSRect {
        let v = geo.sicht, w = min(CGFloat(ablage.e.breite), v.width - 60), h = min(CGFloat(ablage.e.hoehe), v.height - 40), z = geo.kleinZone
        var r = NSRect(x: 0, y: 0, width: w, height: h)
        switch geo.seite {
        case .rechts: r.origin = NSPoint(x: v.maxX - 22 - w, y: z.midY - h / 2)
        case .links: r.origin = NSPoint(x: v.minX + 22, y: z.midY - h / 2)
        case .oben: r.origin = NSPoint(x: z.midX - w / 2, y: v.maxY - 22 - h)
        case .unten: r.origin = NSPoint(x: z.midX - w / 2, y: v.minY + 22)
        }
        r.origin.x = min(max(r.minX, v.minX + 8), v.maxX - w - 8).rounded(); r.origin.y = min(max(r.minY, v.minY + 8), v.maxY - h - 8).rounded()
        return r
    }
    private func kartenRahmen(_ id: String) -> NSRect { kartenInhalt(id).insetBy(dx: -Self.saum, dy: -Self.saum) }

    // MARK: Öffnen und Schließen
    func oeffnen(_ id: String, tasten: Bool, vonMaus: Bool = false) {
        guard ablage[id]?.aktiv == true else { return }
        if versteckt { guard !vonMaus else { return }; weg = false; trotzdem = beamer; reiter.orderFrontRegardless() }
        schliessLauf += 1
        if offen != id { Diktat.s.stopp(); klappe = nil }
        if ablage[id]?.timerFertig == true, !vonMaus { ablage.aendere(id, zeit: false) { $0.timerFertig = nil } }
        namen = false; offen = id; letzte = id; raus = nil; betreten = vonMaus
        karte.setFrame(kartenRahmen(id), display: true)
        karte.level = .statusBar; karte.order(.below, relativeTo: reiter.windowNumber)
        karte.orderFrontRegardless(); reiter.orderFrontRegardless()
        // Wer gerade woanders tippt, dem nimmt eine zufällig berührte Notiz nicht die Tastatur weg.
        let tipptGerade = vonMaus && !karte.isKeyWindow && CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown) < 1.2
        if tasten && !tipptGerade { schreibbereit() }
        if bewegt { withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) { da = true } } else { da = true }
        taktAn()
    }
    func schreibbereit() {
        karte.makeKey()
        DispatchQueue.main.async { MainActor.assumeIsolated {
            guard let e = self.editor, self.offen != nil else { return }
            self.karte.makeFirstResponder(e)
            if e.selectedRange().location == 0 { e.setSelectedRange(NSRange(location: (e.string as NSString).length, length: 0)) }
        } }
    }
    func schliessen(sofort: Bool = false) {
        guard offen != nil else { return }
        Diktat.s.stopp(); klappe = nil; angeheftet = false; schliessLauf += 1
        let lauf = schliessLauf
        ablage.sichern()
        let ende = { [self] in guard lauf == schliessLauf else { return }; offen = nil; karte.orderOut(nil) }
        if sofort || !bewegt { da = false; ende(); return }
        withAnimation(.easeIn(duration: 0.17)) { da = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { MainActor.assumeIsolated { ende() } }
    }
    func neueNotiz(text: String = "", name: String? = nil) {
        let n = ablage.neu(name: name, text: text); anordnen(); oeffnen(n.id, tasten: true)
    }
    func schnell() { if offen != nil, karte.isKeyWindow { schliessen(); return }
        if let id = letzte.flatMap({ ablage[$0]?.aktiv == true ? $0 : nil }) ?? ablage.aktive.first?.id { oeffnen(id, tasten: true) } else { neueNotiz() } }
    /// Legt den Text der Zwischenablage in der zuletzt benutzten Notiz ab.
    func ausZwischenablage() {
        guard let t = NSPasteboard.general.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { NSSound.beep(); return }
        if offen == nil { schnell() }
        guard let id = offen else { return }
        ablage.aendere(id) { n in var z = n.zeilen; if z.count == 1, z[0].art == .text, z[0].inhalt.isEmpty { z = [] }
            z += t.components(separatedBy: .newlines).map { Zeile(art: artVon($0), inhalt: artVon($0) == .text ? $0 : String($0.dropFirst(2))) }; n.setze(z) }
    }
    private func klickDaneben() {
        klappe = nil
        guard offen != nil, !angeheftet, let o = offen, !kartenInhalt(o).contains(NSEvent.mouseLocation), !geo.kleinZone.insetBy(dx: -14, dy: -8).contains(NSEvent.mouseLocation) else { return }
        if fremdesFenster(NSEvent.mouseLocation) { return }
        schliessen()
    }
    /// Aufklappfelder und die Zeichenübersicht gehören zur Karte.
    private func fremdesFenster(_ p: NSPoint) -> Bool {
        NSApp.windows.contains { $0.isVisible && $0 !== reiter && $0 !== karte && $0.level != .normal && $0.className != "NSStatusBarWindow" && $0.frame.contains(p) }
    }

    // MARK: Maus
    private func taktAn() {
        guard takt == nil else { return }
        let t = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.maus() } }
        RunLoop.main.add(t, forMode: .common); takt = t
    }
    func maus() {
        guard !versteckt, !ziehtReiter else { reiter.ignoresMouseEvents = !ziehtReiter; return }
        let p = NSEvent.mouseLocation, jetzt = Date()
        if let o = offen {
            let k = kartenInhalt(o), leiste = geo.kleinZone.insetBy(dx: geo.seite.hochkant ? -16 : -4, dy: geo.seite.hochkant ? -4 : -16)
            let inLeiste = leiste.contains(p)
            reiter.ignoresMouseEvents = !inLeiste || k.contains(p)
            karte.ignoresMouseEvents = !k.insetBy(dx: -4, dy: -4).contains(p)
            let i = inLeiste && !k.contains(p) ? geo.index(p, gross: false) : nil
            if zeigt != i { zeigt = i }
            if i != kandidat { kandidat = i; seitWann = jetzt }
            if let i, i < geo.anzahl, !angeheftet, klappe == nil, jetzt.timeIntervalSince(seitWann) > max(0.14, ablage.e.warten), NSEvent.pressedMouseButtons == 0 {
                let a = ablage.aktive
                if i < a.count, a[i].id != o { oeffnen(a[i].id, tasten: true, vonMaus: true) }
            }
            let drin = k.insetBy(dx: -22, dy: -22).contains(p) || leiste.insetBy(dx: -6, dy: -6).contains(p) || fremdesFenster(p)
            if drin { betreten = true; raus = nil }
            else if betreten, !angeheftet, klappe == nil, !Diktat.s.laeuft, NSEvent.pressedMouseButtons == 0, da {
                if raus == nil { raus = jetzt } else if jetzt.timeIntervalSince(raus!) > 0.4 { schliessen() }
            }
            return
        }
        karte.ignoresMouseEvents = true
        if namen {
            let z = geo.grossZone.insetBy(dx: -8, dy: -8)
            reiter.ignoresMouseEvents = !z.contains(p)
            if z.contains(p) {
                raus = nil
                let i = geo.index(p, gross: true)
                if zeigt != i { zeigt = i }
                if i != kandidat { kandidat = i; seitWann = jetzt }
                if let i, i < geo.anzahl, NSEvent.pressedMouseButtons == 0, jetzt.timeIntervalSince(seitWann) > ablage.e.warten + 0.12 {
                    let a = ablage.aktive; if i < a.count { oeffnen(a[i].id, tasten: true, vonMaus: true) }
                }
            } else if raus == nil { raus = jetzt } else if jetzt.timeIntervalSince(raus!) > 0.22 {
                raus = nil; zeigt = nil; kandidat = nil
                withAnimation(bewegt ? .easeOut(duration: 0.18) : nil) { namen = false }
            }
            return
        }
        if takt != nil { takt?.invalidate(); takt = nil }
        if zeigt != nil { zeigt = nil }
        let z = geo.kleinZone.insetBy(dx: geo.seite.hochkant ? -2 : 0, dy: geo.seite.hochkant ? 0 : -2)
        let nah = z.contains(p)
        reiter.ignoresMouseEvents = !nah
        if nah, NSEvent.pressedMouseButtons == 0 {
            kandidat = nil; raus = nil; zeigt = geo.index(p, gross: false)
            withAnimation(bewegt ? .spring(response: 0.28, dampingFraction: 0.84) : nil) { namen = true }
            taktAn()
        }
    }

    // MARK: Reiter an eine andere Seite ziehen
    /// Klicken und Ziehen laufen über einen eigenen Beobachter, weil die gegriffene Pille beim Ziehen verschwindet.
    private func ziehWache() {
        NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { [weak self] e in
            guard let self else { return e }
            if e.type == .leftMouseDown {
                guard e.window === self.reiter, !e.modifierFlags.contains(.control), let i = self.geo.index(NSEvent.mouseLocation, gross: self.namen) ?? self.geo.index(NSEvent.mouseLocation, gross: false) else { return e }
                self.zugStart = NSEvent.mouseLocation; self.zugNr = i; return nil
            }
            guard self.zugStart != nil else { return e }
            if e.type == .leftMouseUp { self.ziehEnde(self.zugNr) } else { self.zieh() }
            return nil
        }
    }
    private func zieh() {
        let p = NSEvent.mouseLocation
        if !ziehtReiter, hypot(p.x - zugStart!.x, p.y - zugStart!.y) < 8 { return }
        if !ziehtReiter { ziehtReiter = true; schliessen(sofort: true); namen = false }
        let s = NSScreen.screens.first { $0.frame.contains(p) } ?? schirm, (seite, pos) = Geo.naechste(p, s.visibleFrame)
        geo = Geo(seite: seite, sicht: s.visibleFrame, anzahl: geo.anzahl, pos: pos, pille: geo.pille)
        reiter.setFrame(geo.fenster, display: true)
    }
    private func ziehEnde(_ i: Int) {
        zugStart = nil
        if !ziehtReiter { klick(i); return }
        ziehtReiter = false
        let s = NSScreen.screens.first { $0.visibleFrame == geo.sicht } ?? schirm
        var e = ablage.e; e.seite = geo.seite; e.pos = geo.pos; e.schirm = s == NSScreen.screens.first ? 0 : Self.nummer(s); ablage.e = e
        anordnen()
    }
    func klick(_ i: Int) {
        let a = ablage.aktive
        if i < a.count { if offen == a[i].id { schliessen() } else { oeffnen(a[i].id, tasten: true, vonMaus: true) } } else { neueNotiz() }
    }

    // MARK: Fälliges
    private func sekunde() {
        let jetzt = Date()
        for n in ablage.aktive { if let t = n.timerEnde, t <= jetzt { ablage.aendere(n.id, zeit: false, still: true) { $0.timerEnde = nil; $0.timerFertig = true } } }
        let f = Set(ablage.aktive.filter { $0.faellig(jetzt) }.map(\.id))
        if f != faellig {
            if ablage.e.ton, !f.subtracting(faellig).isEmpty { NSSound(named: "Glass")?.play() }
            faellig = f; editor?.needsDisplay = true
        }
    }
}

// MARK: Ansicht der Reiter

extension Color { init(_ i: Int) { self.init(nsColor: farbton(i)) } }

struct Leuchten: ViewModifier {
    var an: Bool, farbe: Color, radius: CGFloat
    @State private var puls = false
    func body(content: Content) -> some View {
        content.shadow(color: an ? farbe.opacity(puls ? 0.95 : 0.35) : .clear, radius: an ? (puls ? radius : radius * 0.4) : 0)
            .animation(an && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? .easeInOut(duration: 1).repeatForever(autoreverses: true) : .default, value: puls)
            .onAppear { puls = an }.onChange(of: an) { _, x in puls = x }
    }
}

struct ReiterAnsicht: View {
    @ObservedObject var rand: Rand
    @ObservedObject var ablage: Ablage
    @Environment(\.colorScheme) var schema
    var body: some View {
        let g = rand.geo, a = ablage.aktive
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(Array(a.enumerated()), id: \.element.id) { i, n in
                if i < g.anzahl {
                    streifen(g, i, n)
                    if rand.namen { pille(g, i, n).transition(uebergang(g)) }
                }
            }
            if rand.namen { plusPille(g).transition(uebergang(g)) }
            else if rand.offen != nil {
                let r = g.klein(g.anzahl, dick: 14)
                Image(systemName: "plus").font(.system(size: 11, weight: .bold)).foregroundStyle(rand.zeigt == g.anzahl ? Color.white : Color.white.opacity(0.75)).shadow(color: .black.opacity(0.7), radius: 2)
                    .frame(width: r.width, height: r.height).contentShape(Rectangle()).offset(x: r.minX, y: r.minY)
                    .accessibilityAction { rand.neueNotiz() }.accessibilityLabel("Neue Notiz").accessibilityAddTraits(.isButton)
            }
        }
        .frame(width: g.groesse.width, height: g.groesse.height, alignment: .topLeading)
        .ignoresSafeArea()
    }
    private func uebergang(_ g: Geo) -> AnyTransition {
        let d: CGFloat = 26, o: CGSize = switch g.seite { case .rechts: CGSize(width: d, height: 0); case .links: CGSize(width: -d, height: 0); case .oben: CGSize(width: 0, height: -d); case .unten: CGSize(width: 0, height: d) }
        return .offset(o).combined(with: .opacity)
    }
    @ViewBuilder private func streifen(_ g: Geo, _ i: Int, _ n: Notiz) -> some View {
        let offen = rand.offen == n.id, faellig = rand.faellig.contains(n.id)
        let r = g.klein(i, dick: offen ? 11 : rand.offen != nil && rand.zeigt == i ? 9 : 5)
        let sichtbar = !ablage.e.unsichtbar || rand.namen || rand.offen != nil || rand.ziehtReiter || faellig
        let eck: CGFloat = 3
        let form = UnevenRoundedRectangle(topLeadingRadius: [.rechts, .unten].contains(g.seite) ? eck : 0, bottomLeadingRadius: [.rechts, .oben].contains(g.seite) ? eck : 0,
                                          bottomTrailingRadius: [.links, .oben].contains(g.seite) ? eck : 0, topTrailingRadius: [.links, .unten].contains(g.seite) ? eck : 0)
        form.fill(Color(n.farbe)).opacity(!sichtbar ? 0 : rand.offen == nil || offen || faellig ? 1 : 0.45)
            .modifier(Leuchten(an: faellig, farbe: Color(n.farbe), radius: 14))
            .frame(width: r.width, height: r.height)
            .contentShape(Rectangle().inset(by: -8)).offset(x: r.minX, y: r.minY)
            .accessibilityAction { rand.klick(i) }.accessibilityLabel(n.name + (faellig ? ", fällig" : "")).accessibilityAddTraits(.isButton)
            .animation(rand.bewegt ? .spring(response: 0.25, dampingFraction: 0.8) : nil, value: r)
        if let t = n.timerEnde, !rand.namen, rand.offen == nil {
            let k = g.klein(i)
            TimerSchild(ende: t, farbe: Color(n.farbe)).fixedSize()
                .frame(width: 66, height: 22, alignment: g.seite == .rechts ? .trailing : g.seite == .links ? .leading : .center)
                .offset(x: g.seite == .rechts ? k.minX - 72 : g.seite == .links ? k.maxX + 6 : k.midX - 33, y: g.seite == .oben ? k.maxY + 5 : g.seite == .unten ? k.minY - 27 : k.midY - 11)
                .allowsHitTesting(false)
        }
    }
    @ViewBuilder private func pille(_ g: Geo, _ i: Int, _ n: Notiz) -> some View {
        let r = g.gross(i), hier = rand.zeigt == i, c = Color(n.farbe)
        huelle(g, r, hier: hier, c) {
            Circle().fill(c).frame(width: 8, height: 8)
            Text(n.name).lineLimit(1)
            Spacer(minLength: 0)
            if rand.faellig.contains(n.id) { Image(systemName: "bell.fill").font(.system(size: 9)).foregroundStyle(c) }
            else if n.offeneAufgaben > 0 { Text("\(n.offeneAufgaben)").font(.system(size: 11, weight: .medium)).monospacedDigit().foregroundStyle(.secondary) }
        }
        .accessibilityAction { rand.klick(i) }.accessibilityLabel(n.name).accessibilityAddTraits(.isButton)
        .contextMenu {
            Button("Archivieren") { ablage.aendere(n.id) { $0.archiviert = true } }
            Button("In den Papierkorb") { ablage.aendere(n.id) { $0.geloescht = Date() } }
        }
    }
    @ViewBuilder private func plusPille(_ g: Geo) -> some View {
        huelle(g, g.gross(g.anzahl), hier: rand.zeigt == g.anzahl, .gray) {
            Image(systemName: "plus").font(.system(size: 10, weight: .bold)).frame(width: 8); Text("Neue Notiz").lineLimit(1); Spacer(minLength: 0)
        }
        .accessibilityAction { rand.klick(g.anzahl) }.accessibilityLabel("Neue Notiz").accessibilityAddTraits(.isButton)
    }
    private func huelle<C: View>(_ g: Geo, _ r: CGRect, hier: Bool, _ c: Color, @ViewBuilder _ inhalt: () -> C) -> some View {
        let innen: CGFloat = 9, form = UnevenRoundedRectangle(topLeadingRadius: g.seite == .links ? 0 : innen, bottomLeadingRadius: g.seite == .links ? 0 : innen, bottomTrailingRadius: g.seite == .rechts ? 0 : innen, topTrailingRadius: g.seite == .rechts ? 0 : innen)
        return HStack(spacing: 9) { inhalt() }
            .font(.system(size: 13, weight: .semibold)).foregroundStyle(schema == .dark ? Color.white : Color(white: 0.12)).padding(.horizontal, 13)
            .frame(width: r.width, height: r.height)
            .background(form.fill(schema == .dark ? Color(red: 0.075, green: 0.08, blue: 0.095) : Color.white))
            .overlay(form.strokeBorder(hier ? c : (schema == .dark ? Color.white.opacity(0.16) : Color.black.opacity(0.14)), lineWidth: hier ? 1.6 : 1))
            .shadow(color: hier ? c.opacity(0.5) : .black.opacity(0.28), radius: hier ? 9 : 5)
            .contentShape(Rectangle()).offset(x: r.minX, y: r.minY)
    }
}

func restzeit(_ s: TimeInterval) -> String { let n = max(0, Int(s.rounded(.up))); return n >= 3600 ? String(format: "%d:%02d:%02d", n / 3600, n / 60 % 60, n % 60) : String(format: "%d:%02d", n / 60, n % 60) }
struct TimerSchild: View {
    var ende: Date, farbe: Color
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { x in
            Text(restzeit(ende.timeIntervalSince(x.date))).font(.system(size: 12, weight: .bold)).monospacedDigit().foregroundStyle(.white)
                .padding(.horizontal, 8).padding(.vertical, 3).background(Capsule().fill(Color(red: 0.075, green: 0.08, blue: 0.095))).overlay(Capsule().strokeBorder(farbe.opacity(0.8)))
        }
    }
}
