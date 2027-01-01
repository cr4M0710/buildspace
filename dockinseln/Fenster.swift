// Dockinseln – Einstellungen.
import AppKit
import SwiftUI

@MainActor final class Fenster: ObservableObject { static let s = Fenster()
    @Published var wahl = ""; @Published var reiter = 0; private(set) var win: NSWindow?
    func zeigen(_ id: String?) { if let id { wahl = id } else if Lager.insel(wahl) == nil { wahl = Lager.s.e.inseln.first?.id ?? "" }
        if win == nil { win = einstellungsFenster("Dockinseln", NSSize(width: 940, height: 620), Haupt()) }; NSApp.activate(ignoringOtherApps: true); win?.makeKeyAndOrderFront(nil) } }

struct Haupt: View { @ObservedObject var f = Fenster.s; @ObservedObject var s = Lager.s
    var body: some View { HStack(spacing: 0) {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 9) { Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 30, height: 30); Text("Dockinseln").font(.system(size: 16, weight: .bold)) }.padding(.bottom, 12).padding(.leading, 4)
            ScrollView { VStack(spacing: 4) { ForEach(s.e.inseln) { i in InselZeile(i: i, an: f.wahl == i.id) } } }
            HStack(spacing: 2) { knopf("plus", "Neue Insel") { f.wahl = Lager.neue() }; knopf("plus.square.on.square", "Duplizieren") { if let i = Lager.insel(f.wahl) { f.wahl = Lager.neue(wie: i) } }.disabled(Lager.insel(f.wahl) == nil)
                knopf("trash", "Löschen") { Lager.loesche(f.wahl); f.wahl = s.e.inseln.first?.id ?? "" }.disabled(Lager.insel(f.wahl) == nil); knopf("arrow.uturn.backward", "Letzte Änderung zurücknehmen") { Lager.zurueck(); if Lager.insel(f.wahl) == nil { f.wahl = s.e.inseln.last?.id ?? "" } }.disabled(!Lager.kannZurueck); Spacer(); knopf("questionmark.circle", "Hilfe und Allgemeines") { f.wahl = "hilfe" } }
        }.padding(.top, 44).padding(.horizontal, 12).padding(.bottom, 10).frame(width: 264).background(.primary.opacity(0.035))
        Divider()
        if let n = s.e.inseln.firstIndex(where: { $0.id == f.wahl }) { Detail(i: Binding(get: { s.e.inseln.indices.contains(n) ? s.e.inseln[n] : Insel() }, set: { if s.e.inseln.indices.contains(n) { s.e.inseln[n] = $0 } })).id(f.wahl) }
        else if f.wahl == "hilfe" { HilfeS() }
        else { VStack(spacing: 14) { Text("Noch keine Insel").font(.system(size: 20, weight: .bold)); Button("Insel anlegen") { f.wahl = Lager.neue() }.controlSize(.large).buttonStyle(.borderedProminent) }.frame(maxWidth: .infinity, maxHeight: .infinity) }
    }.ignoresSafeArea().tint(AKZENT).frame(minWidth: 820, minHeight: 520).background(Color(nsColor: .windowBackgroundColor)) }
    private func knopf(_ n: String, _ h: String, _ t: @escaping () -> Void) -> some View { Button(action: t) { Image(systemName: n).font(.system(size: 13, weight: .medium)).frame(width: 32, height: 30) }.buttonStyle(DruckStil()).help(h).accessibilityLabel(h) }
}
struct InselZeile: View { let i: Insel, an: Bool
    var body: some View { HStack(spacing: 10) {
        RoundedRectangle(cornerRadius: 2.5).strokeBorder(an ? .white : .primary.opacity(0.6), lineWidth: 1.6).frame(width: i.senkrecht ? 8 : 20, height: i.senkrecht ? 20 : 8).frame(width: 22)
        VStack(alignment: .leading, spacing: 1) { Text(i.name).font(.system(size: 13.5, weight: .semibold)).lineLimit(1); Text(i.beschreibung).font(.system(size: 11)).opacity(0.7).lineLimit(1) }; Spacer(minLength: 2)
        Button { Lager.aendere(i.id) { $0.sichtbar.toggle() } } label: { Image(systemName: i.sichtbar ? "eye" : "eye.slash").font(.system(size: 12)).frame(width: 28, height: 28).opacity(i.sichtbar ? 1 : 0.5) }.buttonStyle(DruckStil()).help(i.sichtbar ? "Ausblenden" : "Einblenden").accessibilityLabel(i.sichtbar ? "Ausblenden" : "Einblenden")
    }.foregroundStyle(an ? .white : .primary).padding(.leading, 8).padding(.trailing, 4).frame(height: 46).background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(an ? AKZENT : .clear)).contentShape(Rectangle()).onTapGesture { Fenster.s.wahl = i.id } } }

struct Detail: View { @Binding var i: Insel; @ObservedObject var f = Fenster.s; @State private var web = ""; @State private var wackel = 0.0; @State private var zug: String?
    var body: some View { VStack(alignment: .leading, spacing: 14) {
        TextField("Name", text: $i.name).textFieldStyle(.plain).font(.system(size: 25, weight: .bold)).padding(.top, 34)
        Wahl(l: ["Inhalt", "Stil", "Position", "Verhalten"], w: $f.reiter)
        ScrollView { VStack(alignment: .leading, spacing: 14) { switch f.reiter { case 1: stil; case 2: position; case 3: verhalten; default: inhalt } }.padding(.bottom, 24) }.scrollIndicators(.automatic)
    }.padding(.horizontal, 26).frame(maxWidth: .infinity, alignment: .leading) }

    @ViewBuilder private var inhalt: some View {
        HStack(spacing: 8) { Button("App oder Datei …", systemImage: "plus") { waehle(i.id) }; Button("Uhr", systemImage: "clock") { Lager.dazu([Ding(art: .uhr)], i.id) }; Button("Trenner", systemImage: "poweron") { Lager.dazu([Ding(art: .trenner)], i.id) } }.controlSize(.large)
        HStack { TextField("Webseite, zum Beispiel buildspaceos.de", text: $web).textFieldStyle(.roundedBorder).controlSize(.large).onSubmit(seite).offset(x: wackel); Button("Hinzufügen", action: seite).controlSize(.large) }
        if i.dinge.isEmpty { Karte { Text("Diese Insel ist leer. Füge oben etwas hinzu oder ziehe Apps aus dem Finder direkt auf die Insel.").font(.system(size: 13)).foregroundStyle(.secondary) } }
        else { VStack(spacing: 3) { ForEach(i.dinge) { d in HStack(spacing: 11) {
            Group { if d.art == .app || d.art == .datei { Image(nsImage: NSWorkspace.shared.icon(forFile: echterPfad(d.pfad))).resizable() } else { Image(systemName: d.art == .uhr ? "clock.fill" : d.art == .web ? "globe" : "poweron").font(.system(size: 15)).foregroundStyle(.secondary) } }.frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 0) { Text(d.art == .uhr ? "Uhr" : d.anzeige).font(.system(size: 13.5, weight: .medium)).lineLimit(1); Text(d.art == .app ? "App" : d.art == .web ? "Webseite" : d.art == .datei ? "Ordner oder Datei" : d.art == .uhr ? "Zeigt Uhrzeit, öffnet den Kalender" : "Abstand").font(.system(size: 11)).foregroundStyle(.secondary) }; Spacer()
            pfeil("chevron.up", "Nach vorn", d, -1); pfeil("chevron.down", "Nach hinten", d, 1)
            Button { Lager.merken(); withAnimation(.spring(duration: 0.28)) { i.dinge.removeAll { $0.id == d.id } } } label: { Image(systemName: "minus.circle.fill").foregroundStyle(.secondary).frame(width: 28, height: 28) }.buttonStyle(DruckStil()).help("Entfernen").accessibilityLabel("\(d.anzeige) entfernen")
        }.padding(.horizontal, 10).frame(height: 44).background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(.primary.opacity(0.045))) } } }
    }
    private func pfeil(_ n: String, _ h: String, _ d: Ding, _ w: Int) -> some View { let k = i.dinge.firstIndex(of: d) ?? 0, geht = i.dinge.indices.contains(k + w)
        return Button { withAnimation(.spring(duration: 0.28)) { i.dinge.swapAt(k, k + w) } } label: { Image(systemName: n).font(.system(size: 11, weight: .bold)).foregroundStyle(.secondary).frame(width: 26, height: 28) }.buttonStyle(DruckStil()).disabled(!geht).opacity(geht ? 1 : 0.25).accessibilityLabel(h) }
    private func seite() { var t = web.trimmingCharacters(in: .whitespaces); if !t.contains("://"), t.contains(".") { t = "https://" + t }
        if let u = URL(string: t), ["http", "https", "shortcuts"].contains(u.scheme ?? ""), u.host != nil { Lager.dazu([Ding(art: .web, pfad: t)], i.id); web = "" } else { wackel = 9; withAnimation(.spring(duration: 0.4, bounce: 0.75)) { wackel = 0 }; haptik() } }

    @ViewBuilder private var stil: some View {
        Karte(t: "Hintergrund") { Wahl(l: ["Liquid Glass", "Unschärfe", "Fläche", "Ohne"], w: $i.stil)
            if i.stil != 3 { Schalter(t: "Dunkel", u: "Helle Zeichen auf dunklem Grund.", an: $i.dunkel); Schalter(t: "Einfärben", an: $i.tonAn); if i.tonAn { Farbwahl(hex: $i.ton); if i.stil != 2 { Regler(t: "Deckkraft", u: "\(Int(i.tonStaerke * 100)) %", w: $i.tonStaerke, b: 0.1...0.95, s: 0.05) } } } }
        Karte(t: "Symbole") { Wahl(l: ["Original", "Rauch", "Punktraster", "Eine Farbe"], w: $i.symbole); if i.symbole == 3 { Farbwahl(hex: $i.symbolFarbe) }
            Regler(t: "Größe", u: "\(Int(i.groesse)) Punkt", w: $i.groesse, b: 28...96, s: 2); Regler(t: "Lupe", u: i.lupe < 1.02 ? "Aus" : "\(Int((i.lupe * 100).rounded())) %", w: $i.lupe, b: 1...2.4, s: 0.05) }
        if i.stil != 3 { Karte(t: "Rand") { Schalter(t: "Rand zeigen", an: $i.rand); if i.rand { Wahl(l: ["Haarlinie", "Dünn", "Mittel", "Dick"], w: $i.randBreite); Farbwahl(hex: $i.randFarbe); Regler(t: "Deckkraft", u: "\(Int(i.randDeckung * 100)) %", w: $i.randDeckung, b: 0.1...1, s: 0.05) } } }
        Karte(t: "Effekte") { Schalter(t: "Schnee", an: $i.schnee); Schalter(t: "Strahlen", an: $i.strahlen); Schalter(t: "Feuerwerk", an: $i.feuerwerk); if i.effekte { Wahl(l: ["Dezent", "Normal", "Kräftig"], w: $i.effekt) }
            if i.effekte, ruhig { Text("„Bewegung reduzieren“ ist in macOS eingeschaltet, deshalb pausieren die Effekte.").font(.system(size: 12)).foregroundStyle(.secondary) } }
        HStack { Spacer(); Button("Diesen Stil auf alle Inseln anwenden", systemImage: "paintbrush") { Lager.merken(); let v = i; for n in Lager.s.e.inseln.map(\.id) where n != v.id { Lager.aendere(n) { x in x.stil = v.stil; x.dunkel = v.dunkel; x.tonAn = v.tonAn; x.ton = v.ton; x.tonStaerke = v.tonStaerke; x.rand = v.rand; x.randBreite = v.randBreite; x.randFarbe = v.randFarbe; x.randDeckung = v.randDeckung; x.symbole = v.symbole; x.symbolFarbe = v.symbolFarbe; x.groesse = v.groesse; x.lupe = v.lupe; x.schnee = v.schnee; x.strahlen = v.strahlen; x.feuerwerk = v.feuerwerk; x.effekt = v.effekt } }; haptik() } } }

    private static let orte: [(String, Double, Double)] = [("Oben links", 0, 1), ("Oben", 0.5, 1), ("Oben rechts", 1, 1), ("Links", 0, 0.5), ("Mitte", 0.5, 0.5), ("Rechts", 1, 0.5), ("Unten links", 0, 0), ("Unten", 0.5, 0), ("Unten rechts", 1, 0)]
    @ViewBuilder private var position: some View {
        Karte(t: "Ausrichtung") { Wahl(l: ["Waagerecht", "Senkrecht"], w: Binding(get: { i.senkrecht ? 1 : 0 }, set: { i.senkrecht = $0 == 1 })) }
        Karte(t: "Platz") { HStack(alignment: .center, spacing: 22) {
            VStack(spacing: 6) { ForEach(0..<3, id: \.self) { z in HStack(spacing: 6) { ForEach(0..<3, id: \.self) { s in let o = Self.orte[z * 3 + s], an = abs(i.x - o.1) < 0.02 && abs(i.y - o.2) < 0.02
                Button { i.x = o.1; i.y = o.2 } label: { RoundedRectangle(cornerRadius: 7).fill(an ? AKZENT : .primary.opacity(0.1)).frame(width: 58, height: 36) }.buttonStyle(DruckStil()).help(o.0).accessibilityLabel(o.0) } } } }.padding(8).background(RoundedRectangle(cornerRadius: 13).strokeBorder(.primary.opacity(0.16)))
            Text("Oder die Insel am Griff (drei Striche) oder am Rand anfassen und frei verschieben. In der Mitte und an den Kanten rastet sie ein.").font(.system(size: 13)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) } }
        Karte(t: "Bildschirme") { Schalter(t: "Auf allen Bildschirmen", an: Binding(get: { i.schirme.contains("*") }, set: { i.schirme = $0 ? ["*"] : [] }))
            if !i.schirme.contains("*") { ForEach(NSScreen.screens.map(schluessel), id: \.self) { n in let haupt = n == schluessel(NSScreen.screens[0]); Schalter(t: n, u: haupt ? "Hauptbildschirm" : nil, an: Binding(get: { i.schirme.contains(n) || (i.schirme.isEmpty && haupt) }, set: { an in var l = Set(i.schirme.isEmpty ? [schluessel(NSScreen.screens[0])] : i.schirme); if an { l.insert(n) } else if l.count > 1 { l.remove(n) }; i.schirme = l.sorted() })) } } } }

    @ViewBuilder private var verhalten: some View {
        Karte(t: "Wo liegt die Insel?") { Wahl(l: ["Über Fenstern", "Auf dem Schreibtisch", "Am Rand versteckt"], w: $i.ebene); Text(["Sie bleibt immer sichtbar.", "Fenster liegen davor. Du siehst sie, wenn der Schreibtisch frei ist.", "Sie gleitet weg und kommt, wenn du die Maus an ihren Bildschirmrand schiebst. Das klappt nur, wenn sie an einem Rand liegt."][min(max(i.ebene, 0), 2)]).font(.system(size: 12)).foregroundStyle(.secondary) }
        Karte { Schalter(t: "Einklappbar", u: "Ein Pfeil am Anfang faltet die Insel zusammen.", an: $i.klappbar); Schalter(t: "Griff zeigen", u: "Drei Striche am Ende: ziehen verschiebt, klicken öffnet das Menü.", an: $i.griff); Schalter(t: "Position sperren", an: $i.fest); Schalter(t: "Namen zeigen", u: "Beim Darüberfahren.", an: $i.namen); Schalter(t: "Punkt bei laufenden Apps", an: $i.punkte) } }
}
struct HilfeS: View {
    var body: some View { ScrollView { VStack(alignment: .leading, spacing: 14) { Text("Hilfe und Allgemeines").font(.system(size: 25, weight: .bold)).padding(.top, 34)
        HilfeListe(l: [("line.3.horizontal", "Verschieben", "Am Griff oder am freien Rand der Insel ziehen."), ("plus.app", "Hinzufügen", "Apps, Ordner, Dateien oder Links auf die Insel ziehen."), ("arrow.left.arrow.right", "Umsortieren", "Symbol anfassen und an die neue Stelle ziehen."), ("minus.circle", "Entfernen", "Symbol aus der Insel herausziehen, bis „Entfernen“ erscheint."), ("doc.badge.arrow.up", "Datei öffnen", "Datei mitten auf eine App ziehen, um sie damit zu öffnen."), ("contextualmenu.and.cursorarrow", "Menü", "Rechtsklick auf ein Symbol oder die Insel."), ("keyboard", "Alle ein- und ausblenden", "⌃⌥I")])
        Karte { Anmelden() }; Karte(t: "Datenschutz") { Text("Dockinseln geht nicht ins Internet und sammelt nichts.").font(.system(size: 12.5)).foregroundStyle(.secondary) }; Version() }.padding(.horizontal, 26).padding(.bottom, 24) }.frame(maxWidth: .infinity) } }
