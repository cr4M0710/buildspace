// Dockwerk – kleine Widgets oben in der Menüleiste. Jedes ist ein eigener Eintrag und lässt sich mit ⌘ verschieben.
import AppKit
import SwiftUI

/// Was oben Platz hat. Der zweite Wert sagt, was „Mit Text“ zusätzlich zeigt.
let OBEN: [Art] = [.wetter, .termine, .stunde, .fokus, .musik, .aufgaben, .cpu, .ram, .netz, .speicher, .akku, .datum, .countdown, .klang]

final class Durchlass: NSHostingView<AnyView> { override func hitTest(_ p: NSPoint) -> NSView? { nil } }      // Klicks gehen an den Knopf dahinter

@MainActor final class Oben: NSObject {
    static let s = Oben()
    private final class Platz { let item: NSStatusItem, sicht: Durchlass; var d: Ding; init(_ i: NSStatusItem, _ s: Durchlass, _ d: Ding) { item = i; sicht = s; self.d = d } }
    private var plaetze: [String: Platz] = [:]
    private(set) var blase: Blase?, offen: String?
    var anzahl: Int { plaetze.count }

    /// Gleicht die Menüleiste mit den Einstellungen ab.
    func abgleich() {
        let soll = Speicher.s.e.oben, ids = Set(soll.map(\.id))
        for (id, p) in plaetze where !ids.contains(id) { if offen == id { zu() }; NSStatusBar.system.removeStatusItem(p.item); plaetze[id] = nil }
        for d in soll.reversed() {          // neue Einträge setzt macOS links an
            if let p = plaetze[d.id] { if p.d != d { p.d = d; p.sicht.rootView = ansicht(d) }; continue }
            let i = NSStatusBar.system.statusItem(withLength: 30); i.autosaveName = "dockwerk-" + d.id
            guard let b = i.button else { continue }
            let v = Durchlass(rootView: ansicht(d)); v.sizingOptions = []; v.frame = b.bounds; v.autoresizingMask = [.height]; b.addSubview(v)
            b.identifier = .init(d.id); b.target = self; b.action = #selector(klick); b.sendAction(on: [.leftMouseDown, .rightMouseDown]); b.setAccessibilityLabel(d.art.titel); b.toolTip = d.art.titel
            plaetze[d.id] = Platz(i, v, d)
        }
    }
    private func ansicht(_ d: Ding) -> AnyView {
        AnyView(ObenW(d: d).padding(.horizontal, 5).fixedSize().background { GeometryReader { g in Color.clear.onChange(of: g.size.width, initial: true) { _, w in Oben.s.breite(d.id, w) } } }.frame(maxHeight: .infinity))
    }
    private func breite(_ id: String, _ w: CGFloat) { DispatchQueue.main.async { MainActor.assumeIsolated { guard let p = self.plaetze[id], w > 4, abs(p.item.length - ceil(w)) > 0.5 || p.sicht.frame.width != ceil(w) else { return }; p.item.length = ceil(w); p.sicht.frame = NSRect(x: 0, y: 0, width: ceil(w), height: p.item.button?.bounds.height ?? 24) } } }

    @objc private func klick(_ b: NSStatusBarButton) {
        guard let id = b.identifier?.rawValue, let p = plaetze[id] else { return }; let e = NSApp.currentEvent
        if e?.type == .rightMouseDown || e?.modifierFlags.contains(.control) == true { zu(); menue(p); return }
        if offen == id { zu() } else { zeige(id) }
    }
    func zeige(_ id: String) {
        zu(); guard let p = plaetze[id], let b = p.item.button, let w = b.window else { return }
        if p.d.art == .termine, !Kal.s.darfTermine { Kal.s.fragen(.event); return }; if p.d.art == .aufgaben, !Kal.s.darfAufgaben { Kal.s.fragen(.reminder); return }
        Zentrale.s.leisten.forEach { $0.blaseZu() }; offen = id
        let n = Blase(p.d, stufe: .popUpMenu, oben: true, ausnahme: w) { Oben.s.zu() }
        blase = n; n.folge(w.frame, kante: w.frame.minY, schirm: w.screen); n.zeigen(); DispatchQueue.main.async { b.highlight(true) }
    }
    func zu() { guard let b = blase else { return }; if let o = offen { plaetze[o]?.item.button?.highlight(false) }; blase = nil; offen = nil; b.zu() }
    private func menue(_ p: Platz) {
        let m = NSMenu(), d = p.d
        for (n, t) in [(1, "Kompakt"), (2, "Mit Text")] where ObenW.hatText(d.art) { let i = MenuPunkt(t) { Speicher.s.aendereDing(d.id) { $0.groesse = n } }; i.state = d.groesse == n ? .on : .off; m.addItem(i) }
        if !m.items.isEmpty { m.addItem(.separator()) }
        m.addItem(MenuPunkt("Aus der Menüleiste entfernen") { Speicher.s.entferne(d.id) }); m.addItem(MenuPunkt("Widgets oben einstellen …") { Fenster.s.zeigen(.oben) })
        if let b = p.item.button { m.popUp(positioning: nil, at: NSPoint(x: 0, y: -6), in: b) }
    }
    func rahmen(_ a: Art) -> NSRect? { plaetze.values.first { $0.d.art == a }?.item.button?.window?.frame }
}

struct ObenW: View {
    let d: Ding
    @ObservedObject private var t = Takt.s; @ObservedObject private var s = System.s; @ObservedObject private var w = Wetter.s; @ObservedObject private var k = Kal.s; @ObservedObject private var m = Musik.s; @ObservedObject private var f = Fokus.s; @ObservedObject private var kl = Klang.s; @ObservedObject private var sp = Speicher.s
    static func hatText(_ a: Art) -> Bool { [.wetter, .termine, .stunde, .fokus, .musik, .cpu, .ram, .countdown, .datum, .aufgaben].contains(a) }
    private var lang: Bool { d.groesse > 1 }
    var body: some View {
        HStack(spacing: 4) { inhalt }.font(.system(size: 12.5, weight: .medium)).monospacedDigit().lineLimit(1).frame(height: 22)
    }
    private func zeichen(_ n: String, _ c: Color? = nil) -> some View { Image(systemName: n).font(.system(size: 13, weight: .medium)).foregroundStyle(c.map { AnyShapeStyle($0) } ?? AnyShapeStyle(.primary)) }
    private func kurz(_ x: String, _ n: Int) -> String { x.count > n ? x.prefix(n - 1).trimmingCharacters(in: .whitespaces) + "…" : x }
    @ViewBuilder private var inhalt: some View {
        switch d.art {
        case .wetter:
            if let x = w.d { let h = himmel(x.current.weather_code, tag: x.current.is_day == 1); Wetterzeichen(n: h.symbol).font(.system(size: 13)); Text("\(Int(x.current.temperature_2m.rounded()))°" + (lang ? " \(h.text)" : "")) } else { zeichen("cloud.sun") }
        case .termine:
            if let e = k.naechste(t.jetzt, 1).first, k.darfTermine { RoundedRectangle(cornerRadius: 1.5).fill(Color(nsColor: e.farbe)).frame(width: 3, height: 13); Text((lang ? kurz(e.titel, 20) + " " : "") + (e.ganztags ? "heute" : e.von <= t.jetzt ? "bis " + e.bis.formatted(date: .omitted, time: .shortened) : inZeit(e.von, t.jetzt))) } else { zeichen("calendar") }
        case .stunde:
            let x = StundenLage(sp.e.stunden, t.jetzt); if let j = x.jetzt { Ring(wert: x.anteil, farbe: Color(hex: 0x4E8DF5), dicke: 2.6).frame(width: 14, height: 14); Text((lang ? j.name + " " : "") + "\(x.rest) Min") } else { zeichen("graduationcap.fill"); if lang, let n = x.naechste { Text(uhrzeit(n.von)) } }
        case .fokus:
            let c = f.pause ? Color(hex: 0x3FB968) : Color(hex: 0xF0803C); zeichen(f.pause ? "cup.and.saucer.fill" : "timer", f.laeuft ? c : nil); if f.laeuft || lang { Text(dauer(f.uebrig(t.jetzt))) }
        case .musik:
            if m.da { Cover(g: 17, e: 4); if lang { Text(kurz(m.titel, 18)) }; if !m.laeuft { Image(systemName: "pause.fill").font(.system(size: 8)) } } else { zeichen("music.note") }
        case .aufgaben: zeichen("checklist"); if k.darfAufgaben { let o = k.aufgaben.filter { !$0.fertig }; Text("\(o.count)" + (lang ? o.first.map { " " + kurz($0.titel, 20) } ?? "" : "")) }
        case .cpu: if lang { kurve(s.vCpu, systemFarbe(.cpu)) } else { zeichen("cpu") }; Text("\(Int((s.cpu * 100).rounded()))%").frame(minWidth: 29, alignment: .trailing)
        case .ram: if lang { kurve(s.vRam, systemFarbe(.ram)) } else { zeichen("memorychip") }; Text("\(Int((s.ram * 100).rounded()))%").frame(minWidth: 29, alignment: .trailing)
        case .netz: VStack(alignment: .trailing, spacing: -1) { Text(tempoKurz(s.raus) + " ↑"); Text(tempoKurz(s.rein) + " ↓") }.font(.system(size: 9.5, weight: .semibold)).monospacedDigit().frame(minWidth: 46, alignment: .trailing)
        case .speicher: zeichen("internaldrive"); Text(giga(s.frei))
        case .akku: zeichen(s.laedt ? "bolt.fill" : "battery.75percent", s.akku < 0.2 && !s.laedt ? Color(hex: 0xE4572E) : nil); Text("\(Int((s.akku * 100).rounded()))%")
        case .datum: zeichen("calendar"); Text(lang ? t.jetzt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) : t.jetzt.formatted(.dateTime.day()))
        case .countdown: zeichen("hourglass"); if d.datum != nil { let n = tageBis(d.datum, t.jetzt); Text((lang ? kurz(d.name ?? "", 16) + " " : "") + (n == 0 ? "heute" : n == 1 ? "1 Tag" : "\(n) Tage")) }
        case .klang: let x = KLAENGE[kl.art]; zeichen(x.symbol, kl.laeuft ? Color(hex: x.farbe) : nil)
        default: EmptyView()
        }
    }
    private func kurve(_ v: [Double], _ c: Color) -> some View { let w = Array(v.suffix(20)); return ZStack { Kurve(w: w, max: 1, zu: true).fill(c.opacity(0.3)); Kurve(w: w, max: 1, zu: false).stroke(c, lineWidth: 1.3) }.frame(width: 30, height: 14).clipShape(RoundedRectangle(cornerRadius: 3)).background(RoundedRectangle(cornerRadius: 3).fill(.primary.opacity(0.08))) }
}

struct ObenS: View { @ObservedObject var s = Speicher.s
    var body: some View {
        Text("Kleine Widgets oben in der Menüleiste. Ein Klick öffnet die Karte, ein Rechtsklick ändert sie. Mit gedrückter ⌘-Taste ziehst du sie an eine andere Stelle.").font(.system(size: 13)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        if !s.e.oben.isEmpty { Karte(t: "In deiner Menüleiste") { ForEach(s.e.oben) { d in HStack(spacing: 12) { Text(d.art.titel).font(.system(size: 13.5, weight: .medium)).frame(width: 120, alignment: .leading); ObenW(d: d); Spacer()
            if ObenW.hatText(d.art) { Picker("", selection: Binding(get: { d.groesse }, set: { n in s.aendereDing(d.id) { $0.groesse = n } })) { Text("Kompakt").tag(1); Text("Mit Text").tag(2) }.pickerStyle(.segmented).labelsHidden().fixedSize() }
            Button { withAnimation(.spring(duration: 0.3)) { s.entferne(d.id) } } label: { Image(systemName: "minus.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain).accessibilityLabel("\(d.art.titel) entfernen") }.frame(height: 30) } } }
        Karte(t: "Hinzufügen") { Fluss(abstand: 8) { ForEach(OBEN.filter { a in !s.e.oben.contains { $0.art == a } || a == .countdown }, id: \.self) { a in ObenKnopf(a: a) } } }
        Text("Auf MacBooks mit Kameraaussparung ist oben wenig Platz. Passt nicht alles hin, blendet macOS die linken Einträge aus. Dann hilft „Kompakt“.").font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
}
struct ObenKnopf: View { let a: Art; @State private var drauf = false; private var muster: Ding { Ding(art: a, name: a == .countdown ? "Ferien" : nil, datum: a == .countdown ? Date().addingTimeInterval(86400 * 42) : nil) }
    var body: some View { Button { withAnimation(.spring(duration: 0.3, bounce: 0.2)) { Speicher.s.obenDazu(Ding(art: a)) }; haptik() } label: { HStack(spacing: 9) { ObenW(d: muster); Text(a.titel).font(.system(size: 12.5)).foregroundStyle(.secondary); Image(systemName: "plus").font(.system(size: 10, weight: .heavy)).foregroundStyle(AKZENT) }.padding(.horizontal, 12).frame(height: 36).background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(.primary.opacity(drauf ? 0.11 : 0.055))) }.buttonStyle(DruckStil()).onHover { drauf = $0 }.animation(.spring(duration: 0.2), value: drauf).accessibilityLabel("\(a.titel) oben hinzufügen") } }
