// Dockwerk – Galerie und Einstellungen.
import AppKit
import SwiftUI
import ServiceManagement

enum Bereich: String, CaseIterable, Identifiable { case widgets, oben, vorlagen, raeume, aussehen, verhalten, inhalte, hilfe
    var id: String { rawValue }
    var titel: String { switch self { case .widgets: "Widgets"; case .oben: "Menüleiste"; case .vorlagen: "Vorlagen"; case .raeume: "Räume"; case .aussehen: "Aussehen"; case .verhalten: "Verhalten"; case .inhalte: "Inhalte"; case .hilfe: "Hilfe" } }
    var symbol: String { switch self { case .widgets: "square.grid.2x2.fill"; case .oben: "menubar.rectangle"; case .vorlagen: "wand.and.stars"; case .raeume: "square.stack.fill"; case .aussehen: "paintpalette.fill"; case .verhalten: "cursorarrow.motionlines"; case .inhalte: "slider.horizontal.3"; case .hilfe: "questionmark.circle.fill" } } }

@MainActor final class Fenster: NSObject, ObservableObject, NSWindowDelegate {
    static let s = Fenster()
    @Published var b = Bereich.widgets; @Published var raum = ""; @Published var paketId: String?
    private(set) var win: NSWindow?; var offen: Bool { win?.isVisible == true }
    func zeigen(_ n: Bereich?, raum r: String? = nil) {
        if let n { b = n }; let s = Speicher.s!
        raum = r ?? (s.e.raeume.contains { $0.id == raum } ? raum : Zentrale.s.leisten.first?.raum.id ?? s.e.raeume[0].id)
        if win == nil { let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 860, height: 590), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false); w.title = "Dockwerk"; w.titlebarAppearsTransparent = true; w.titleVisibility = .hidden; w.isReleasedWhenClosed = false; w.contentMinSize = NSSize(width: 760, height: 500); w.contentView = NSHostingView(rootView: Haupt()); w.delegate = self
            if let v = NSScreen.main?.visibleFrame { w.setFrameOrigin(NSPoint(x: v.midX - 430, y: max(v.minY + 130, v.midY - 230))) }; win = w }
        NSApp.activate(ignoringOtherApps: true); win?.makeKeyAndOrderFront(nil); Zentrale.s.bearbeiten = true; Zentrale.s.sammeln(); Zentrale.s.leisten.forEach { $0.zeigen(false) }
    }
    func paket(_ id: String) { paketId = id; zeigen(.widgets) }
    func windowWillClose(_ n: Notification) { DispatchQueue.main.async { MainActor.assumeIsolated { Zentrale.s.bearbeiten = false; Zentrale.s.sammeln(); Zentrale.s.ausweichen() } } }
}

struct Haupt: View {
    @ObservedObject var f = Fenster.s; @Namespace private var n
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 9) { Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 30, height: 30); Text("Dockwerk").font(.system(size: 16, weight: .bold)) }.padding(.bottom, 14).padding(.leading, 6)
                ForEach(Bereich.allCases) { b in Button { withAnimation(.spring(duration: 0.28, bounce: 0.16)) { f.b = b } } label: { HStack(spacing: 10) { Image(systemName: b.symbol).font(.system(size: 13, weight: .semibold)).frame(width: 20).foregroundStyle(f.b == b ? .white : AKZENT); Text(b.titel).font(.system(size: 13.5, weight: .medium)); Spacer() }.foregroundStyle(f.b == b ? .white : .primary).padding(.horizontal, 10).frame(height: 34).background { if f.b == b { RoundedRectangle(cornerRadius: 10, style: .continuous).fill(AKZENT).matchedGeometryEffect(id: "w", in: n) } }.contentShape(Rectangle()) }.buttonStyle(.plain) }
                Spacer()
            }.padding(.top, 44).padding(.horizontal, 12).frame(width: 190).background(.primary.opacity(0.035))
            Divider()
            ScrollView { VStack(alignment: .leading, spacing: 18) {
                Text(f.b.titel).font(.system(size: 26, weight: .bold))
                switch f.b { case .widgets: GalerieS(); case .oben: ObenS(); case .vorlagen: VorlagenS(); case .raeume: RaeumeS(); case .aussehen: AussehenS(); case .verhalten: VerhaltenS(); case .inhalte: InhalteS(); case .hilfe: HilfeS() }
            }.padding(.horizontal, 28).padding(.top, 30).padding(.bottom, 28).frame(maxWidth: .infinity, alignment: .leading) }.id(f.b)
        }.ignoresSafeArea().tint(AKZENT).frame(minWidth: 760, minHeight: 500).background(Color(nsColor: .windowBackgroundColor))
            .sheet(item: Binding(get: { f.paketId.map { PaketId(id: $0) } }, set: { f.paketId = $0?.id })) { PaketS(id: $0.id) }
    }
}
struct PaketId: Identifiable { let id: String }
let AKZENT = Color(hex: 0x2E6FB8)
struct Karte<C: View>: View { var t: String? = nil; @ViewBuilder var c: C
    var body: some View { VStack(alignment: .leading, spacing: 12) { if let t { Text(t).font(.system(size: 14, weight: .bold)) }; c }.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.primary.opacity(0.045))) } }
struct Zeile<C: View>: View { let t: String; var u: String? = nil; @ViewBuilder var c: C
    var body: some View { HStack { VStack(alignment: .leading, spacing: 2) { Text(t).font(.system(size: 13.5, weight: .medium)); if let u { Text(u).font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) } }; Spacer(minLength: 16); c } } }
struct RaumWahl: View { @ObservedObject var f = Fenster.s; @ObservedObject var s = Speicher.s
    var body: some View { Picker("Raum", selection: Binding(get: { f.raum }, set: { f.raum = $0; if let l = Zentrale.s.leisten.first { Zentrale.s.wechsel(l.schirm, zu: $0) } })) { ForEach(s.e.raeume) { Label($0.name, systemImage: $0.symbol).tag($0.id) } }.fixedSize() } }

struct GalerieS: View {
    @ObservedObject var f = Fenster.s; @ObservedObject var s = Speicher.s
    static let gruppen: [(String, [Ding])] = [
        ("Zeit", [Ding(art: .uhr), Ding(art: .uhr, groesse: 2, stil: 2), Ding(art: .uhr, groesse: 2, stil: 1), Ding(art: .datum), Ding(art: .fokus, groesse: 2), Ding(art: .countdown, name: "Ferien", datum: Date().addingTimeInterval(86400 * 42))]),
        ("Tag und Schule", [Ding(art: .termine, groesse: 2), Ding(art: .termine, groesse: 3), Ding(art: .stunde, groesse: 2), Ding(art: .stunde), Ding(art: .aufgaben, groesse: 2), Ding(art: .aufgaben)]),
        ("Wetter und Musik", [Ding(art: .wetter), Ding(art: .wetter, groesse: 2), Ding(art: .wetter, groesse: 3), Ding(art: .musik), Ding(art: .musik, groesse: 2), Ding(art: .musik, groesse: 3), Ding(art: .klang, groesse: 2), Ding(art: .bild)]),
        ("Mac", [Ding(art: .cpu, groesse: 2), Ding(art: .ram), Ding(art: .netz, groesse: 2), Ding(art: .speicher, groesse: 2), Ding(art: .akku), Ding(art: .cpu)])]
    var body: some View {
        HStack { Text("Klicken oder in die Leiste ziehen. Ein Rechtsklick auf ein Widget ändert Größe und Aussehen.").font(.system(size: 13)).foregroundStyle(.secondary); Spacer(); RaumWahl() }
        ForEach(Self.gruppen, id: \.0) { g in VStack(alignment: .leading, spacing: 10) { Text(g.0).font(.system(size: 15, weight: .bold)); Fluss(abstand: 12) { ForEach(g.1) { GalerieKachel(d: $0) } } } }
        VStack(alignment: .leading, spacing: 10) { Text("Apps und Ordner").font(.system(size: 15, weight: .bold)); HStack(spacing: 10) {
            Button("App …", systemImage: "app.badge") { if let u = dateiWaehlen([.applicationBundle], "App wählen") { dazu(Ding(art: .app, pfad: u.path)) } }
            Button("Ordner …", systemImage: "folder") { if let u = ordnerWaehlen() { dazu(Ding(art: .ordner, pfad: u.path)) } }
            Button("Startpaket", systemImage: "bolt.fill") { let d = Ding(art: .paket, name: "Startpaket", ziele: []); dazu(d); f.paketId = d.id }
            Button("Papierkorb", systemImage: "trash") { dazu(Ding(art: .papierkorb)) }; Button("Laufende Apps", systemImage: "circle.grid.2x2") { if !s.e.raeume.contains(where: { $0.id == f.raum && $0.dinge.contains { $0.art == .aktive } }) { dazu(Ding(art: .aktive)) } }; Button("Trenner", systemImage: "poweron") { dazu(Ding(art: .trenner)) } }.controlSize(.large) }
    }
    private func dazu(_ d: Ding) { s.dazu(d, raum: f.raum); haptik() }
}
@MainActor func ordnerWaehlen() -> URL? { let o = NSOpenPanel(); o.canChooseDirectories = true; o.canChooseFiles = false; o.message = "Ordner wählen"; return o.runModal() == .OK ? o.url : nil }
struct GalerieKachel: View { let d: Ding; @State private var drauf = false; @State private var drin = false; @ObservedObject var f = Fenster.s; @ObservedObject var s = Speicher.s
    var body: some View { let r = s.e.raeume.first { $0.id == f.raum }
        Button { var x = d; x.id = UUID().uuidString; if x.art == .countdown { x.name = nil; x.datum = nil }; s.dazu(x, raum: f.raum); haptik(); withAnimation(.spring(duration: 0.25)) { drin = true }; DispatchQueue.main.asyncAfter(deadline: .now() + 1) { withAnimation { drin = false } } } label: {
            VStack(spacing: 8) { WidgetSicht(d: d, l: Look(T: 60, kachel: r?.kachel ?? 0, farbe: r?.farbe ?? 0, grund: 0)).allowsHitTesting(false)
                Text(drin ? "Hinzugefügt" : d.art.titel).font(.system(size: 11.5, weight: .medium)).foregroundStyle(drin ? AKZENT : .secondary).contentTransition(.opacity) }
                .padding(12).background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.primary.opacity(drauf ? 0.09 : 0.045)))
                .overlay(alignment: .topTrailing) { Image(systemName: drin ? "checkmark" : "plus").font(.system(size: 11, weight: .heavy)).contentTransition(.symbolEffect(.replace)).foregroundStyle(.white).frame(width: 22, height: 22).background(Circle().fill(AKZENT)).opacity(drauf || drin ? 1 : 0).scaleEffect(drauf || drin ? 1 : 0.5).offset(x: 6, y: -6) }
        }.buttonStyle(DruckStil()).onHover { drauf = $0 }.animation(.spring(duration: 0.25, bounce: 0.3), value: drauf).onDrag { NSItemProvider(object: "dockwerk:\(d.art.rawValue):\(d.groesse):\(d.stil)" as NSString) }.accessibilityLabel("\(d.art.titel) hinzufügen") } }
/// Kacheln nebeneinander, mit Umbruch.
struct Fluss: Layout { let abstand: CGFloat
    private func lege(_ b: CGFloat, _ s: Subviews) -> ([CGPoint], CGSize) { var p: [CGPoint] = [], x: CGFloat = 0, y: CGFloat = 0, h: CGFloat = 0, w: CGFloat = 0; for v in s { let g = v.sizeThatFits(.unspecified); if x > 0, x + g.width > b { x = 0; y += h + abstand; h = 0 }; p.append(CGPoint(x: x, y: y)); x += g.width + abstand; h = max(h, g.height); w = max(w, x - abstand) }; return (p, CGSize(width: w, height: y + h)) }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { lege(proposal.width ?? 600, subviews).1 }
    func placeSubviews(in r: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { let p = lege(r.width, subviews).0; for (i, v) in subviews.enumerated() { v.place(at: CGPoint(x: r.minX + p[i].x, y: r.minY + p[i].y), proposal: .unspecified) } } }
struct PaketS: View { let id: String; @ObservedObject var s = Speicher.s; @Environment(\.dismiss) var zu; @State private var adresse = ""; @State private var wackel = 0.0
    private var d: Ding { s.e.raeume.flatMap(\.dinge).first { $0.id == id } ?? Ding(art: .paket) }
    static let symbole = ["bolt.fill", "graduationcap.fill", "book.fill", "pencil.and.ruler.fill", "globe", "envelope.fill", "briefcase.fill", "gamecontroller.fill", "sportscourt.fill", "music.note", "house.fill", "star.fill", "hammer.fill", "paintbrush.fill"]
    var body: some View { VStack(alignment: .leading, spacing: 14) {
        HStack(spacing: 14) { PaketBild(symbol: d.symbol ?? "bolt.fill", a: Color(hex: PALETTE[d.farbe ?? 0].a), b: Color(hex: PALETTE[d.farbe ?? 0].b)); TextField("Name", text: Binding(get: { d.name ?? "" }, set: { t in s.aendereDing(id) { $0.name = t } })).textFieldStyle(.roundedBorder).font(.system(size: 15)) }
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(34), spacing: 6), count: 10), alignment: .leading, spacing: 6) { ForEach(Self.symbole, id: \.self) { n in Button { s.aendereDing(id) { $0.symbol = n } } label: { Image(systemName: n).frame(width: 34, height: 32).background(RoundedRectangle(cornerRadius: 9).fill(.primary.opacity((d.symbol ?? "bolt.fill") == n ? 0.16 : 0.05))) }.buttonStyle(DruckStil()) } }
        HStack { ForEach(PALETTE.indices, id: \.self) { i in Farbpunkt(i: i, an: (d.farbe ?? 0) == i) { s.aendereDing(id) { $0.farbe = i } } } }
        Text("Ein Klick öffnet alles zusammen:").font(.system(size: 13, weight: .semibold))
        ScrollView { VStack(spacing: 4) { ForEach(d.ziele ?? [], id: \.self) { z in HStack { Image(nsImage: z.contains("://") ? (NSImage(systemSymbolName: "globe", accessibilityDescription: nil) ?? NSImage()) : NSWorkspace.shared.icon(forFile: z)).resizable().aspectRatio(contentMode: .fit).frame(width: 20, height: 20); Text(z.contains("://") ? z : FileManager.default.displayName(atPath: z)).font(.system(size: 13)).lineLimit(1); Spacer(); Button { s.aendereDing(id) { $0.ziele?.removeAll { $0 == z } } } label: { Image(systemName: "minus.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain).accessibilityLabel("Entfernen") }.padding(.horizontal, 10).frame(height: 32).background(RoundedRectangle(cornerRadius: 9).fill(.primary.opacity(0.05))) } } }.frame(height: 130)
        HStack { TextField("Webadresse, zum Beispiel buildspaceos.de", text: $adresse).textFieldStyle(.roundedBorder).onSubmit(web).offset(x: wackel); Button("Hinzufügen", action: web) }
        HStack { Button("App oder Datei …") { let o = NSOpenPanel(); o.allowsMultipleSelection = true; o.canChooseDirectories = true; o.directoryURL = URL(fileURLWithPath: "/Applications"); if o.runModal() == .OK { s.aendereDing(id) { d in for u in o.urls where !(d.ziele ?? []).contains(u.path) { d.ziele = (d.ziele ?? []) + [u.path] } } } }; Spacer(); Button("Fertig") { zu() }.keyboardShortcut(.defaultAction) }
    }.padding(22).frame(width: 460) }
    private func web() { var t = adresse.trimmingCharacters(in: .whitespaces); if !t.contains("://"), t.contains(".") { t = "https://" + t }; if let u = URL(string: t), u.host != nil || u.scheme == "shortcuts" { if !(d.ziele ?? []).contains(t) { s.aendereDing(id) { $0.ziele = ($0.ziele ?? []) + [t] } }; adresse = "" } else { wackel = 9; withAnimation(.spring(duration: 0.4, bounce: 0.75)) { wackel = 0 }; haptik() } }
}
struct Farbpunkt: View { let i: Int, an: Bool, tu: () -> Void
    var body: some View { Button(action: tu) { Circle().fill(LinearGradient(colors: [Color(hex: PALETTE[i].a), Color(hex: PALETTE[i].b)], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: 28, height: 28).padding(4).overlay(Circle().strokeBorder(AKZENT, lineWidth: an ? 2.5 : 0)) }.buttonStyle(DruckStil()).help(PALETTE[i].name).accessibilityLabel(PALETTE[i].name) } }

struct MiniLeiste: View { let r: Raum; var T: CGFloat = 40
    var body: some View { let l = Look(T: T, kachel: r.kachel, farbe: r.farbe, grund: r.grund), p = PALETTE[r.farbe]
        HStack(spacing: T * 0.13) { ForEach(r.dinge.filter { $0.art != .aktive }.prefix(12)) { d in
            if d.art.istSymbol { Group { switch d.art { case .papierkorb: PapierkorbBild(voll: false).scaleEffect(T / 64); case .ordner: OrdnerBild(vorschau: [], symbol: "arrow.down", a: Color(hex: PALETTE[0].a), b: Color(hex: PALETTE[0].b)).scaleEffect(T / 64); case .paket: PaketBild(symbol: d.symbol ?? "bolt.fill", a: Color(hex: p.a), b: Color(hex: p.b)).scaleEffect(T / 64); default: if d.pfad == "/System/Applications/Calendar.app" { KalenderBild().scaleEffect(T / 64 * 1.13) } else { Image(nsImage: NSWorkspace.shared.icon(forFile: echterPfad(d.pfad ?? "/"))).resizable().interpolation(.high).scaleEffect(1.13) } } }.frame(width: T, height: T) } else { WidgetSicht(d: d, l: l) } } }
            .padding(T * 0.16).background { RoundedRectangle(cornerRadius: T * 0.41, style: .continuous).fill(r.grund == 2 ? AnyShapeStyle(Color(hex: 0x16181D)) : r.grund == 3 ? AnyShapeStyle(Color(hex: 0xF6F6F3)) : r.grund == 4 ? AnyShapeStyle(LinearGradient(colors: [Color(hex: p.a), Color(hex: p.b)], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(.primary.opacity(0.08))).overlay(RoundedRectangle(cornerRadius: T * 0.41, style: .continuous).strokeBorder(.primary.opacity(0.1), lineWidth: 0.7)) }.allowsHitTesting(false) } }
struct VorlagenS: View { @ObservedObject var f = Fenster.s; @ObservedObject var s = Speicher.s; @State private var da = ""
    var body: some View { HStack { Text("Ein Klick tauscht Widgets und Aussehen. Deine Apps bleiben.").font(.system(size: 13)).foregroundStyle(.secondary); Spacer(); RaumWahl() }
        ForEach(Vorlage.alle) { v in Karte { HStack { VStack(alignment: .leading, spacing: 1) { Text(v.name).font(.system(size: 14, weight: .bold)); Text(v.text).font(.system(size: 12)).foregroundStyle(.secondary) }; Spacer(); Button { s.merken(); s.aendere(f.raum) { v.anwenden(&$0) }; haptik(); withAnimation { da = v.id }; DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { withAnimation { da = "" } } } label: { Label(da == v.id ? "Übernommen" : "Übernehmen", systemImage: da == v.id ? "checkmark" : "arrow.down.to.line").frame(minWidth: 112) } }
            MiniLeiste(r: { var r = Raum(name: ""); r.dinge = s.e.raeume.first { $0.id == f.raum }?.dinge.filter { $0.art == .app }.prefix(3).map { $0 } ?? []; v.anwenden(&r); return r }()).frame(maxWidth: .infinity, alignment: .leading) } }
    } }
struct RaeumeS: View { @ObservedObject var s = Speicher.s; @ObservedObject var f = Fenster.s
    static let symbole = ["house", "graduationcap", "moon", "briefcase", "figure.handball", "book", "gamecontroller", "music.note", "leaf", "star"], tage = [(2, "Mo"), (3, "Di"), (4, "Mi"), (5, "Do"), (6, "Fr"), (7, "Sa"), (1, "So")]
    var body: some View { Text("Jeder Raum ist eine eigene Leiste. Wechseln: zwei Finger waagerecht über die Leiste, ein Klick auf die Punkte links oder ⌃⌥ mit Pfeiltaste.").font(.system(size: 13)).foregroundStyle(.secondary)
        ForEach($s.e.raeume) { $r in Karte {
            HStack(spacing: 10) { Menu { ForEach(Self.symbole, id: \.self) { n in Button { r.symbol = n } label: { Image(systemName: n) } } } label: { Image(systemName: r.symbol) }.fixedSize(); TextField("Name", text: $r.name).textFieldStyle(.roundedBorder).frame(width: 180); Spacer()
                Button("Zeigen") { f.raum = r.id; if let l = Zentrale.s.leisten.first { Zentrale.s.wechsel(l.schirm, zu: r.id) } }
                Button(role: .destructive) { let id = r.id; if s.e.raeume.count > 1 { s.merken(); if f.raum == id { f.raum = s.e.raeume.first { $0.id != id }!.id }; withAnimation(.spring(duration: 0.3)) { s.e.raeume.removeAll { $0.id == id } } } } label: { Image(systemName: "trash") }.disabled(s.e.raeume.count < 2).help(s.e.raeume.count < 2 ? "Ein Raum muss bleiben" : "Raum löschen") }
            Toggle("Automatisch zu festen Zeiten", isOn: Binding(get: { r.plan?.an ?? false }, set: { r.plan = r.plan ?? Plan(); r.plan?.an = $0; Zentrale.s.planen() })).toggleStyle(.switch).controlSize(.small)
            if let p = r.plan, p.an { HStack(spacing: 5) { ForEach(Self.tage, id: \.0) { t in Button { if p.tage.contains(t.0) { r.plan?.tage.removeAll { $0 == t.0 } } else { r.plan?.tage.append(t.0) } } label: { Text(t.1).font(.system(size: 12, weight: .semibold)).frame(width: 30, height: 26).foregroundStyle(p.tage.contains(t.0) ? .white : .primary).background(RoundedRectangle(cornerRadius: 8).fill(p.tage.contains(t.0) ? AKZENT : .primary.opacity(0.08))) }.buttonStyle(DruckStil()) }; Spacer(); Uhrwahl(m: Binding(get: { p.von }, set: { r.plan?.von = $0 })); Text("bis"); Uhrwahl(m: Binding(get: { p.bis }, set: { r.plan?.bis = $0 })) } }
        } }
        Button("Neuer Raum", systemImage: "plus") { s.merken(); let v = s.e.raeume.first { $0.id == f.raum } ?? s.e.raeume[0]; let n = Raum(name: "Neuer Raum", symbol: "star", dinge: Vorlage.frisch(v.dinge), grund: v.grund, kachel: v.kachel, farbe: v.farbe); withAnimation(.spring(duration: 0.3)) { s.e.raeume.append(n) } }.controlSize(.large) } }
struct Uhrwahl: View { @Binding var m: Int
    var body: some View { DatePicker("", selection: Binding(get: { Calendar.current.date(bySettingHour: min(23, m / 60), minute: m % 60, second: 0, of: Date())! }, set: { m = Calendar.current.component(.hour, from: $0) * 60 + Calendar.current.component(.minute, from: $0) }), displayedComponents: .hourAndMinute).labelsHidden().fixedSize() } }
struct AussehenS: View { @ObservedObject var s = Speicher.s; @ObservedObject var f = Fenster.s
    var body: some View { let i = s.e.raeume.firstIndex { $0.id == f.raum } ?? 0
        HStack { Text("Farben gelten für den gewählten Raum.").font(.system(size: 13)).foregroundStyle(.secondary); Spacer(); RaumWahl() }
        Karte(t: "Leiste") { Wahl(l: ["Glas", "Klares Glas", "Nacht", "Papier", "Farbe"], w: $s.e.raeume[i].grund) }
        Karte(t: "Widgets") { Wahl(l: ["Glas", "Dunkel", "Hell", "Farbig"], w: $s.e.raeume[i].kachel) }
        Karte(t: "Farbe") { HStack(spacing: 8) { ForEach(PALETTE.indices, id: \.self) { n in Farbpunkt(i: n, an: s.e.raeume[i].farbe == n) { s.e.raeume[i].farbe = n } } }; Text("Wirkt bei „Farbe“ und „Farbig“.").font(.system(size: 12)).foregroundStyle(.secondary) }
        Karte(t: "Größe") {
            Zeile(t: "Symbole", u: "\(Int(s.e.groesse)) Punkt") { Slider(value: $s.e.groesse, in: 36...92, step: 2).frame(width: 240) }
            Zeile(t: "Lupe", u: s.e.lupe < 1.02 ? "Aus" : "\(Int((s.e.lupe * 100).rounded())) %") { Slider(value: $s.e.lupe, in: 1...2, step: 0.05).frame(width: 240) }
            Zeile(t: "Abstand zum Rand", u: "\(Int(s.e.rand)) Punkt") { Slider(value: $s.e.rand, in: 2...30, step: 1).frame(width: 240) } }
        Toggle("Punkte zum Wechseln der Räume zeigen", isOn: $s.e.raumwahl) } }
struct Wahl: View { let l: [String]; @Binding var w: Int; @Namespace private var n
    var body: some View { HStack(spacing: 4) { ForEach(l.indices, id: \.self) { i in Button { withAnimation(.spring(duration: 0.28, bounce: 0.2)) { w = i } } label: { Text(l[i]).font(.system(size: 13, weight: .medium)).foregroundStyle(w == i ? .white : .primary).frame(maxWidth: .infinity).frame(height: 32).background { if w == i { RoundedRectangle(cornerRadius: 9, style: .continuous).fill(AKZENT).matchedGeometryEffect(id: "a", in: n) } }.contentShape(Rectangle()) }.buttonStyle(.plain) } }.padding(3).background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.primary.opacity(0.06))) } }
struct VerhaltenS: View { @ObservedObject var s = Speicher.s; @State private var an = SMAppService.mainApp.status == .enabled; @State private var frei = AXIsProcessTrusted()
    var body: some View {
        Karte(t: "Apples Dock") { Zeile(t: "Apples Dock ersetzen", u: "Blendet Apples Dock aus, solange Dockwerk läuft. Beim Beenden kommt es genau so zurück, wie es war, auch nach einem Absturz.") { Toggle("", isOn: Binding(get: { s.e.ersetzen }, set: { s.e.ersetzen = $0; Zentrale.s.ersetzen($0) })).toggleStyle(.switch).labelsHidden() }
            Button("Apps aus Apples Dock übernehmen", systemImage: "square.and.arrow.down") { s.merken(); let r = Fenster.s.raum; s.aendere(r) { r in let da = Set(r.dinge.compactMap { $0.pfad.map(AppKennung.von) }); let neu = AppleDock.apps().filter { !da.contains(AppKennung.von($0)) }.map { Ding(art: .app, pfad: $0) }; let i = r.dinge.lastIndex { $0.art == .app }.map { $0 + 1 } ?? r.dinge.count; r.dinge.insert(contentsOf: neu, at: i) } } }
        Karte(t: "Wann ist die Leiste da?") { Wahl(l: ["Immer", "Weicht Fenstern aus", "Nur am Rand"], w: $s.e.verhalten); Text(["Sie liegt immer über deinen Fenstern.", "Sie verschwindet, sobald ein Fenster sie berühren würde, und kommt am unteren Rand zurück.", "Sie erscheint, wenn du die Maus an den unteren Rand schiebst."][min(max(s.e.verhalten, 0), 2)]).font(.system(size: 12)).foregroundStyle(.secondary) }
        Karte { Zeile(t: "Beim Anmelden starten") { Toggle("", isOn: Binding(get: { an }, set: { x in try? x ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister(); an = SMAppService.mainApp.status == .enabled })).toggleStyle(.switch).labelsHidden() }
            Zeile(t: "Auf allen Bildschirmen", u: "Jeder Bildschirm merkt sich seinen eigenen Raum.") { Toggle("", isOn: $s.e.alleBildschirme).toggleStyle(.switch).labelsHidden() }
            Zeile(t: "Minimierte Fenster zeigen", u: frei ? "Sie liegen rechts in der Leiste. Ein Klick holt sie zurück." : "Sie liegen rechts in der Leiste. Braucht die Freigabe „Bedienungshilfen“.") { HStack { if s.e.minis, !frei { Button("Freigeben …") { Minis.freigeben() } }; Toggle("", isOn: Binding(get: { s.e.minis }, set: { s.e.minis = $0; if $0 { Minis.freigeben() } })).toggleStyle(.switch).labelsHidden() } }.onReceive(Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()) { _ in if AXIsProcessTrusted() != frei { frei.toggle(); Minis.s.lesen() } }
            Zeile(t: "Zähler an den Symbolen", u: frei ? "Zum Beispiel ungelesene Mails." : "Zum Beispiel ungelesene Mails. Braucht die Freigabe „Bedienungshilfen“.") { Toggle("", isOn: Binding(get: { s.e.zaehler }, set: { s.e.zaehler = $0; if $0 { Minis.freigeben() }; Zentrale.s.zaehlerLesen(); Zentrale.s.sammeln() })).toggleStyle(.switch).labelsHidden() }
            Zeile(t: "Spürbare Rückmeldung", u: "Leichtes Klicken im Trackpad beim Ziehen.") { Toggle("", isOn: $s.e.haptik).toggleStyle(.switch).labelsHidden() } } } }
struct InhalteS: View { @ObservedObject var s = Speicher.s; @State private var suche = ""; @State private var treffer: [(ort: Ort, zusatz: String)] = []; @State private var leer = false
    var body: some View {
        Karte(t: "Wetter") { Zeile(t: s.e.ort.name, u: "Dieser Ort wird angezeigt.") { TextField("Anderen Ort suchen", text: $suche).textFieldStyle(.roundedBorder).frame(width: 220).onSubmit { let t = suche; Task { treffer = await Wetter.suche(t); leer = treffer.isEmpty } } }
            if leer { Text("Nichts gefunden. Prüfe die Schreibweise und deine Verbindung.").font(.system(size: 12)).foregroundStyle(.secondary) }
            ForEach(treffer.indices, id: \.self) { i in Button { s.e.ort = treffer[i].ort; treffer = []; suche = "" } label: { HStack { Text(treffer[i].ort.name).fontWeight(.semibold); Text(treffer[i].zusatz).foregroundStyle(.secondary); Spacer() }.padding(8).background(RoundedRectangle(cornerRadius: 8).fill(.primary.opacity(0.05))) }.buttonStyle(DruckStil()) } }
        Karte(t: "Schulstunden") { Text("Montag bis Freitag. Trage hier die Zeiten deiner Schule ein.").font(.system(size: 12)).foregroundStyle(.secondary)
            ForEach($s.e.stunden) { $x in HStack { TextField("Name", text: $x.name).textFieldStyle(.roundedBorder).frame(width: 160); Spacer(); Uhrwahl(m: $x.von); Text("bis"); Uhrwahl(m: $x.bis); Button { let id = x.id; s.e.stunden.removeAll { $0.id == id } } label: { Image(systemName: "minus.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain).accessibilityLabel("Entfernen") } }
            Button("Stunde hinzufügen", systemImage: "plus") { let b = s.e.stunden.map(\.bis).max() ?? 480; s.e.stunden.append(Schulstunde(name: "Stunde", von: min(b, 1390), bis: min(b + 45, 1435))) } }
        Karte(t: "Fokus-Timer") { Stepper("Fokus: \(s.e.fokusMin) Minuten", value: $s.e.fokusMin, in: 5...120, step: 5); Stepper("Pause: \(s.e.pauseMin) Minuten", value: $s.e.pauseMin, in: 1...60) } } }
struct HilfeS: View {
    private let l: [(String, String, String)] = [("hand.draw", "Umsortieren", "Symbol oder Widget anklicken, halten und ziehen."), ("arrow.up.to.line", "Entfernen", "Nach oben aus der Leiste ziehen, bis „Entfernen“ erscheint."), ("plus.app", "Hinzufügen", "Apps, Ordner und Dateien aus dem Finder in die Leiste ziehen."), ("doc.badge.arrow.up", "Dateien ablegen", "Datei auf eine App ziehen öffnet sie dort. Auf einen Ordner ziehen verschiebt sie, auf den Papierkorb wirft sie weg."), ("contextualmenu.and.cursorarrow", "Größe und Aussehen", "Rechtsklick auf ein Widget."), ("menubar.rectangle", "Menüleiste", "Kleine Widgets oben am Bildschirm. Auswählen unter „Menüleiste“, verschieben mit ⌘ und ziehen."), ("macwindow", "Minimierte Fenster", "Sie liegen rechts in der Leiste. Ein Klick holt sie zurück."), ("square.stack", "Räume", "Zwei Finger waagerecht über die Leiste, oder ⌃⌥← und ⌃⌥→."), ("eye.slash", "Leiste ein- und ausblenden", "⌃⌥D")]
    var body: some View { Karte { ForEach(l, id: \.1) { x in HStack(spacing: 14) { Image(systemName: x.0).font(.system(size: 17, weight: .medium)).foregroundStyle(AKZENT).frame(width: 28); VStack(alignment: .leading, spacing: 1) { Text(x.1).font(.system(size: 13.5, weight: .semibold)); Text(x.2).font(.system(size: 12.5)).foregroundStyle(.secondary) } } } }
        Karte(t: "Datenschutz") { Text("Dockwerk sammelt nichts. Ins Internet geht nur zweierlei: die Wetterabfrage bei Open-Meteo mit den Koordinaten deines Ortes und das Albumbild von Spotify.").font(.system(size: 12.5)).foregroundStyle(.secondary) }
        Text("Dockwerk \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")").font(.system(size: 12)).foregroundStyle(.tertiary) } }
struct Willkommen: View { let fertig: (Bool) -> Void
    var body: some View { VStack(spacing: 18) { Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 84, height: 84); Text("Willkommen bei Dockwerk").font(.system(size: 24, weight: .bold)); Text("Deine Apps aus Apples Dock sind schon da. Soll Dockwerk es ersetzen? Beim Beenden kommt Apples Dock genau so zurück, wie es war.").font(.system(size: 14)).foregroundStyle(.secondary).multilineTextAlignment(.center).frame(width: 340)
        VStack(spacing: 10) { Button { fertig(true) } label: { Text("Apples Dock ersetzen").frame(width: 250, height: 26) }.buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction); Button { fertig(false) } label: { Text("Beide nebeneinander nutzen").frame(width: 250, height: 26) }.controlSize(.large) } }.padding(.horizontal, 40).padding(.top, 36).padding(.bottom, 32).fixedSize().ignoresSafeArea().tint(AKZENT) } }
