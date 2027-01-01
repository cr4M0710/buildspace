// Kachelfeld – Einstellungen und automatisches Ordnen.
import AppKit
import SwiftUI

@MainActor final class Fenster: ObservableObject { static let s = Fenster(); @Published var b = 0; private(set) var win: NSWindow?
    func zeigen(_ n: Int) { b = n; if win == nil { win = einstellungsFenster("Kachelfeld", NSSize(width: 820, height: 620), Haupt()) }; NSApp.activate(ignoringOtherApps: true); win?.makeKeyAndOrderFront(nil) } }
struct Haupt: View { @ObservedObject var f = Fenster.s
    private let l = [("Aussehen", "paintpalette.fill"), ("Ordnen", "sparkles"), ("Öffnen", "hand.pinch.fill"), ("Hilfe", "questionmark.circle.fill")]
    var body: some View { HStack(spacing: 0) {
        VStack(alignment: .leading, spacing: 4) { HStack(spacing: 9) { Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 30, height: 30); Text("Kachelfeld").font(.system(size: 16, weight: .bold)) }.padding(.bottom, 12).padding(.leading, 4)
            ForEach(l.indices, id: \.self) { i in Button { f.b = i } label: { HStack(spacing: 10) { Image(systemName: l[i].1).font(.system(size: 13, weight: .semibold)).frame(width: 20).foregroundStyle(f.b == i ? .white : AKZENT); Text(l[i].0).font(.system(size: 13.5, weight: .medium)); Spacer() }.foregroundStyle(f.b == i ? .white : .primary).padding(.horizontal, 10).frame(height: 36).background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(f.b == i ? AKZENT : .clear)).contentShape(Rectangle()) }.buttonStyle(.plain) }
            Spacer(); Button { Fenster.s.win?.orderOut(nil); Feld.s.zeige() } label: { Label("Kachelfeld öffnen", systemImage: "square.grid.3x3.fill").frame(maxWidth: .infinity, minHeight: 24) }.controlSize(.large) }.padding(.top, 44).padding(.horizontal, 12).padding(.bottom, 14).frame(width: 205).background(.primary.opacity(0.035))
        Divider()
        ScrollView { VStack(alignment: .leading, spacing: 14) { Text(l[f.b].0).font(.system(size: 25, weight: .bold)).padding(.top, 34); switch f.b { case 1: OrdnenS(); case 2: OeffnenS(); case 3: HilfeS(); default: AussehenS() } }.padding(.horizontal, 26).padding(.bottom, 24) }.id(f.b).frame(maxWidth: .infinity)
    }.ignoresSafeArea().tint(AKZENT).frame(minWidth: 740, minHeight: 520).background(Color(nsColor: .windowBackgroundColor)) } }

struct AppBild: View { let p: String; var g: CGFloat = 34; @State private var b: CGImage?; @ObservedObject var s = Lager.s
    var body: some View { Group { if let b { Image(decorative: b, scale: 1).resizable().interpolation(.high) } else { Color.clear } }.frame(width: g, height: g).help(Lager.name(p)).task(id: "\(p)\(s.e.symbole)\(s.e.symbolFarbe)") { Bilder.hole(p) { b = $0 } } } }
struct AussehenS: View { @ObservedObject var s = Lager.s
    var body: some View {
        Karte(t: "Symbole") { Wahl(l: ["Original", "Rauch", "Punktraster", "Eine Farbe"], w: $s.e.symbole); if s.e.symbole == 3 { Farbwahl(hex: $s.e.symbolFarbe) }
            HStack(spacing: 6) { ForEach(Lager.s.e.seiten.flatMap { $0 }.flatMap { $0.apps ?? [$0.id] }.prefix(10), id: \.self) { AppBild(p: $0, g: 44) } }; Text("Gilt nur in Kachelfeld. Dock und Finder behalten die Originale.").font(.system(size: 12)).foregroundStyle(.secondary) }
        Karte(t: "Raster") { Wahl(l: ["Kompakt", "Standard", "Geräumig"], w: Binding(get: { s.e.dichte }, set: { Lager.dichte($0) })); Zeile(t: "Namen") { Wahl(l: ["Immer", "Beim Zeigen", "Nie"], w: $s.e.namen).frame(width: 330) } }
        Karte(t: "Hintergrund") { Wahl(l: ["Unscharfer Schreibtisch", "Farbe"], w: $s.e.grund); if s.e.grund == 1 { Farbwahl(hex: $s.e.grundFarbe) } else { Regler(t: "Abdunkeln", u: "\(Int(s.e.dunkel * 100)) %", w: $s.e.dunkel, b: 0...0.8, s: 0.04) } }
        Karte { Schalter(t: "Zuletzt benutzte Apps zeigen", u: "Unter dem Suchfeld.", an: $s.e.zuletztAn); Schalter(t: "Zähler an den Symbolen", u: "Zum Beispiel ungelesene Mails. Braucht die Freigabe „Bedienungshilfen“.", an: Binding(get: { s.e.zaehler }, set: { s.e.zaehler = $0; if $0 { _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary) } })) }
        if !s.e.versteckt.isEmpty { Karte(t: "Ausgeblendete Apps") { ForEach(s.e.versteckt, id: \.self) { p in HStack { AppBild(p: p, g: 28); Text(Lager.name(p)).font(.system(size: 13.5)); Spacer(); Button("Wieder zeigen") { s.e.versteckt.removeAll { $0 == p }; Lager.abgleich() } } } } } } }
struct OrdnenS: View { @ObservedObject var s = Lager.s; @State private var frei = true; @State private var v: (lose: [String], gruppen: [Platz]) = ([], []); @State private var fertig = false
    var body: some View {
        Text("Sortiert alle Apps nach ihrem Zweck in Ordner. Es ändert sich erst etwas, wenn du „Ordnen“ klickst.").font(.system(size: 13)).foregroundStyle(.secondary)
        HStack { Toggle("Zuletzt benutzte Apps nicht in Ordner legen", isOn: $frei).onChange(of: frei) { v = Lager.vorschlag(frei: frei) }; Spacer()
            if s.e.frueher != nil { Button("Rückgängig", systemImage: "arrow.uturn.backward") { Lager.ordnenZurueck(); fertig = false }.controlSize(.large) }
            Button { Lager.ordne(v); haptik(); withAnimation { fertig = true }; nach(0.5) { Fenster.s.win?.orderOut(nil); Feld.s.zeige(); fertig = false } } label: { Label(fertig ? "Geordnet" : "Ordnen", systemImage: fertig ? "checkmark" : "sparkles").frame(minWidth: 92) }.buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction) }
        if !v.lose.isEmpty { gruppe("Bleiben frei", v.lose) }; ForEach(v.gruppen) { g in gruppe(g.name, g.apps ?? []) }
        Color.clear.frame(height: 0).onAppear { v = Lager.vorschlag(frei: frei) } }
    private func gruppe(_ n: String, _ a: [String]) -> some View { Karte { HStack(spacing: 7) { Text(n).font(.system(size: 14, weight: .bold)); Text("\(a.count)").font(.system(size: 12.5)).foregroundStyle(.secondary) }; LazyVGrid(columns: [GridItem(.adaptive(minimum: 36), spacing: 6)], alignment: .leading, spacing: 6) { ForEach(a, id: \.self) { AppBild(p: $0, g: 36) } } } } }
struct OeffnenS: View { @ObservedObject var s = Lager.s
    var body: some View {
        Karte(t: "Trackpad") { Schalter(t: "Mit vier oder fünf Fingern zusammenziehen", u: "Spreizen schließt Kachelfeld wieder.", an: $s.e.geste)
            if s.e.geste { Text("macOS belegt dieselbe Geste mit seiner App-Übersicht. Schalte sie dort aus, sonst öffnet sich beides: Trackpad › Weitere Gesten › „Apps“.").font(.system(size: 12.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true); Button("Trackpad-Einstellungen öffnen") { if let u = URL(string: "x-apple.systempreferences:com.apple.Trackpad-Settings.extension") { NSWorkspace.shared.open(u) } } } }
        Karte(t: "Tastenkürzel") { Wahl(l: TASTEN.map(\.0), w: $s.e.taste) }
        Karte(t: "Bildschirmecke") { Wahl(l: ECKEN, w: $s.e.ecke); Text("Maus kurz in diese Ecke schieben.").font(.system(size: 12)).foregroundStyle(.secondary) }
        Karte(t: "Im Dock") { Text("Zieh Kachelfeld aus dem Ordner „Programme“ ins Dock. Ein Klick auf das Symbol öffnet die Übersicht.").font(.system(size: 13)).foregroundStyle(.secondary) }; Karte { Anmelden() } } }
struct HilfeS: View { var body: some View {
    HilfeListe(l: [("keyboard", "Suchen", "Einfach lostippen. ↩ öffnet den ersten Treffer, die Pfeiltasten wählen."), ("function", "Rechnen", "Zum Beispiel 3,5·(12+4) oder 19%·250 ins Suchfeld tippen."), ("globe", "Fragen", "Findet sich keine App: ↩ sucht im Web, ⌘↩ fragt Claude im Browser."), ("hand.draw", "Blättern", "Mit zwei Fingern wischen, Mausrad, oder ⌘← und ⌘→."), ("folder.badge.plus", "Ordner anlegen", "Eine App auf eine andere ziehen und kurz halten."), ("folder.badge.minus", "Aus dem Ordner nehmen", "App aus dem offenen Ordner hinausziehen."), ("arrow.left.and.right.square", "Auf eine andere Seite", "App an den Bildschirmrand ziehen und kurz warten."), ("contextualmenu.and.cursorarrow", "Mehr", "Rechtsklick auf App, Ordner oder freie Fläche.")])
    Karte(t: "Datenschutz") { Text("Kachelfeld sammelt nichts und geht selbst nicht ins Internet. Nur „Im Web suchen“ und „Claude fragen“ geben deinen Suchtext an deinen Browser weiter.").font(.system(size: 12.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }; Version() } }
