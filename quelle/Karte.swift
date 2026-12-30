// Randnotiz – die Notizkarte: Kopf, Werkzeuge, Schreibfeld, Fuß.
import AppKit
import SwiftUI

struct Eng: LabelStyle { func makeBody(configuration c: Configuration) -> some View { HStack(spacing: 5) { c.icon; c.title } } }

struct Knopf: ButtonStyle {
    var farbe: Color = .primary, flaeche = true
    @State private var drueber = false
    func makeBody(configuration c: Configuration) -> some View {
        c.label.lineLimit(1).fixedSize().font(.system(size: 12, weight: .medium)).foregroundStyle(farbe.opacity(flaeche ? 0.92 : drueber ? 0.95 : 0.6))
            .padding(.horizontal, flaeche ? 8 : 5).frame(minWidth: 26, minHeight: 26)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color.primary.opacity(flaeche ? (drueber ? 0.14 : 0.075) : (drueber ? 0.08 : 0))))
            .contentShape(Rectangle()).scaleEffect(c.isPressed ? 0.95 : 1).animation(.spring(response: 0.2, dampingFraction: 0.7), value: c.isPressed)
            .onHover { drueber = $0 }
    }
}

struct KartenAnsicht: View {
    @ObservedObject var rand: Rand
    @ObservedObject var ablage: Ablage
    @Environment(\.colorScheme) var schema
    var body: some View {
        ZStack {
            if let id = rand.offen, let n = ablage[id] {
                KarteInhalt(n: n, rand: rand, ablage: ablage, diktat: Diktat.s)
                    .modifier(Leuchten(an: rand.faellig.contains(id), farbe: Color(n.farbe), radius: 24))
                    .padding(Rand.saum).offset(versatz).opacity(rand.da ? 1 : 0)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).ignoresSafeArea()
    }
    private var versatz: CGSize {
        if rand.da || !rand.bewegt { return .zero }
        switch rand.geo.seite { case .rechts: return CGSize(width: 44, height: 0); case .links: return CGSize(width: -44, height: 0); case .oben: return CGSize(width: 0, height: -32); case .unten: return CGSize(width: 0, height: 32) }
    }
}

struct KarteInhalt: View {
    let n: Notiz
    @ObservedObject var rand: Rand
    @ObservedObject var ablage: Ablage
    @ObservedObject var diktat: Diktat
    @Environment(\.colorScheme) var schema
    @FocusState private var nameFokus: Bool
    @State private var wann = Date().addingTimeInterval(3600)
    @State private var minuten = 25
    @State private var startMass: (NSPoint, Double, Double)?

    private var dunkel: Bool { schema == .dark }
    private var c: Color { Color(n.farbe) }
    private var ed: NotizText? { rand.editor }
    private func klappe(_ s: String) -> Binding<Bool> { Binding(get: { rand.klappe == s }, set: { x in if x { rand.klappe = s } else if rand.klappe == s { rand.klappe = nil } }) }

    var body: some View {
        let form = RoundedRectangle(cornerRadius: 13, style: .continuous)
        VStack(spacing: 0) {
            kopf; leiste
            Divider().opacity(0.7)
            if n.fern.konflikt != nil { konflikt }
            if let f = ablage.speicherFehler ?? diktat.fehler { hinweis(f) }
            EditorFeld(id: n.id, ablage: ablage, dunkel: dunkel, bereit: { rand.editor = $0 }, escape: { rand.schliessen() })
                .overlay(alignment: .bottomLeading) { if n.text.isEmpty { vorlagen } }
            fuss
        }
        .background(form.fill(LinearGradient(colors: dunkel ? [Color(red: 0.128, green: 0.13, blue: 0.155), Color(red: 0.108, green: 0.11, blue: 0.128)] : [.white, Color(white: 0.975)], startPoint: .top, endPoint: .bottom)))
        .clipShape(form)
        .overlay(form.strokeBorder(rand.faellig.contains(n.id) ? c : dunkel ? .white.opacity(0.14) : .black.opacity(0.12), lineWidth: rand.faellig.contains(n.id) ? 1.5 : 1))
        .overlay(alignment: rand.geo.seite == .rechts ? .bottomLeading : .bottomTrailing) { griff }
        .shadow(color: .black.opacity(dunkel ? 0.45 : 0.22), radius: 16, y: 6)
    }

    private var kopf: some View {
        HStack(spacing: 8) {
            Button { rand.klappe = "farbe" } label: { Circle().fill(c).frame(width: 11, height: 11).frame(width: 26, height: 26).contentShape(Rectangle()) }.buttonStyle(.plain)
                .help("Farbe wählen").accessibilityLabel("Farbe wählen")
                .popover(isPresented: klappe("farbe"), arrowEdge: .bottom) {
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(30)), count: 4), spacing: 8) {
                        ForEach(FARBEN.indices, id: \.self) { i in
                            Button { ablage.aendere(n.id, zeit: false) { $0.farbe = i }; rand.klappe = nil } label: {
                                Circle().fill(Color(i)).frame(width: 22, height: 22).padding(3).overlay(Circle().strokeBorder(Color.primary.opacity(i == n.farbe ? 0.9 : 0), lineWidth: 2)).contentShape(Rectangle())
                            }.buttonStyle(.plain).help(FARBEN[i].name).accessibilityLabel(FARBEN[i].name)
                        }
                    }.padding(12)
                }
            TextField("Name", text: Binding(get: { n.name }, set: { x in ablage.aendere(n.id) { $0.name = String(x.prefix(60)) } }))
                .textFieldStyle(.plain).font(.system(size: 14, weight: .semibold)).focused($nameFokus).onSubmit { rand.schreibbereit() }.onExitCommand { rand.schliessen() }
            if let t = n.timerEnde { Button { rand.klappe = "timer" } label: { TimerSchild(ende: t, farbe: c) }.buttonStyle(.plain).help("Timer") }
            Button { rand.angeheftet.toggle() } label: { Image(systemName: rand.angeheftet ? "pin.fill" : "pin") }.buttonStyle(Knopf(farbe: rand.angeheftet ? c : .primary, flaeche: false))
                .help(rand.angeheftet ? "Wieder von selbst einfahren" : "Anheften: bleibt offen").accessibilityLabel("Anheften")
            Button { Fenster.s.zeigen(nil) } label: { Image(systemName: "gearshape") }.buttonStyle(Knopf(flaeche: false)).help("Suche und Einstellungen").accessibilityLabel("Suche und Einstellungen")
        }.padding(.leading, 9).padding(.trailing, 8).padding(.top, 8).padding(.bottom, 4)
    }

    private var leiste: some View {
        HStack(spacing: 5) {
            Button { ed?.neueAufgabe() } label: { Label("Aufgabe", systemImage: "checkmark.square") }.help("Aufgabe hinzufügen (oder [] tippen)")
            Button { wann = Date().addingTimeInterval(3600); rand.klappe = "erinnerung" } label: { Label("Erinnerung", systemImage: "bell") }.help("Zeit für diese Zeile")
                .popover(isPresented: klappe("erinnerung"), arrowEdge: .bottom) { erinnerung }
            Button { rand.klappe = "schrift" } label: { Text("Aa") }.help("Schrift").accessibilityLabel("Schrift").popover(isPresented: klappe("schrift"), arrowEdge: .bottom) { schrift }
            Button { rand.klappe = "timer" } label: { Image(systemName: "timer") }.help("Timer").accessibilityLabel("Timer").popover(isPresented: klappe("timer"), arrowEdge: .bottom) { timer }
            Button { rand.schreibbereit(); DispatchQueue.main.async { NSApp.orderFrontCharacterPalette(nil) } } label: { Image(systemName: "face.smiling") }.help("Emoji und Symbole").accessibilityLabel("Emoji und Symbole")
            Spacer(minLength: 0)
        }.buttonStyle(Knopf()).labelStyle(Eng()).padding(.horizontal, 12).padding(.bottom, 10)
    }

    private var erinnerung: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Diese Zeile leuchtet auf, wenn …").font(.system(size: 12)).foregroundStyle(.secondary)
            HStack(spacing: 6) {
                ForEach(schnellZeiten(), id: \.0) { t in Button(t.0) { ed?.erinnere(t.1); rand.klappe = nil } }
            }.buttonStyle(Knopf())
            HStack { DatePicker("", selection: $wann, in: Date()..., displayedComponents: [.date, .hourAndMinute]).labelsHidden(); Button("Setzen") { ed?.erinnere(wann); rand.klappe = nil }.keyboardShortcut(.defaultAction) }
            Text("Oder einfach dazuschreiben: „morgen 17 Uhr“, „Fr 8:00“, „in 20 min“.").font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }.padding(14).frame(width: 336)
    }
    private func schnellZeiten() -> [(String, Date)] {
        let k = Calendar.current, j = Date(), m = k.date(byAdding: .day, value: 1, to: j)!
        func um(_ h: Int, _ min: Int, _ d: Date) -> Date { k.date(bySettingHour: h, minute: min, second: 0, of: d)! }
        var a = [("in 10 Min", j.addingTimeInterval(600)), ("in 1 Std", j.addingTimeInterval(3600))]
        if um(17, 0, j) > j { a.append(("17 Uhr", um(17, 0, j))) }
        return a + [("Morgen 7:30", um(7, 30, m))]
    }
    private var schrift: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Button { ed?.schriftschnitt(.rnFett) } label: { Text("F").bold() }.help("Fett (⌘B)").accessibilityLabel("Fett")
                Button { ed?.schriftschnitt(.rnKursiv) } label: { Text("K").italic() }.help("Kursiv (⌘I)").accessibilityLabel("Kursiv")
                Button { ed?.umschalten(.punkt) } label: { Image(systemName: "list.bullet") }.help("Aufzählung").accessibilityLabel("Aufzählung")
                Button { ed?.umschalten(.offen) } label: { Image(systemName: "checklist") }.help("Checkliste (⌘L)").accessibilityLabel("Checkliste")
                Spacer()
                ThemaSchalter(ablage: ablage)
            }.buttonStyle(Knopf())
            Picker("Schrift", selection: $ablage.e.schrift) { Text("Standard").tag(0); Text("Rund").tag(1); Text("Serifen").tag(2); Text("Mono").tag(3) }.pickerStyle(.segmented).labelsHidden()
            HStack { Image(systemName: "textformat.size.smaller"); Slider(value: $ablage.e.groesse, in: 12...24, step: 1).accessibilityLabel("Textgröße"); Image(systemName: "textformat.size.larger") }.foregroundStyle(.secondary)
        }.padding(14).frame(width: 290)
    }
    private var timer: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let t = n.timerEnde {
                TimelineView(.periodic(from: .now, by: 1)) { x in Text(restzeit(t.timeIntervalSince(x.date))).font(.system(size: 40, weight: .bold, design: .rounded)).monospacedDigit().frame(maxWidth: .infinity) }
                HStack { Button("+ 1 Min") { ablage.aendere(n.id, zeit: false, still: true) { $0.timerEnde = $0.timerEnde?.addingTimeInterval(60) } }; Spacer(); Button("Stoppen") { ablage.aendere(n.id, zeit: false, still: true) { $0.timerEnde = nil } } }.buttonStyle(Knopf())
            } else {
                HStack(spacing: 6) { ForEach([3, 5, 10, 15, 20, 45], id: \.self) { m in Button("\(m)") { starte(m) }.accessibilityLabel("\(m) Minuten") } }.buttonStyle(Knopf())
                HStack { Stepper("\(minuten) Minuten", value: $minuten, in: 1...180); Spacer(); Button("Starten") { starte(minuten) }.keyboardShortcut(.defaultAction) }
                Text("Die Restzeit steht am Rand neben dem Reiter.").font(.system(size: 11)).foregroundStyle(.secondary)
            }
        }.padding(14).frame(width: 270)
    }
    private func starte(_ m: Int) { ablage.aendere(n.id, zeit: false, still: true) { $0.timerEnde = Date().addingTimeInterval(Double(m) * 60); $0.timerFertig = nil }; rand.klappe = nil }

    private var vorlagen: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Vorlagen").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
            Umbruch(abstand: 6) {
                ForEach(VORLAGEN) { v in
                    Button { ablage.aendere(n.id) { x in x.text = v.text; x.stile = []; x.termine = []; x.ids = []; x.rev += 1; if x.name.hasPrefix("Notiz ") { x.name = v.id } }; rand.schreibbereit() } label: { Label(v.id, systemImage: v.symbol) }
                }
            }.buttonStyle(Knopf()).labelStyle(Eng())
        }.padding(.horizontal, 18).padding(.bottom, 8)
    }

    private func hinweis(_ t: String) -> some View {
        HStack(alignment: .top) { Image(systemName: "exclamationmark.triangle"); Text(t).fixedSize(horizontal: false, vertical: true); Spacer(minLength: 0); Button { diktat.fehler = nil } label: { Image(systemName: "xmark") }.buttonStyle(.plain).accessibilityLabel("Schließen") }
            .font(.system(size: 12)).padding(10).background(Color.orange.opacity(0.16))
    }
    private var konflikt: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Auf Mac und iPhone geändert. Welche Fassung gilt?").font(.system(size: 12, weight: .medium))
            HStack(spacing: 6) { Button("Mac") { Abgleich.s.entscheide(n.id, 0) }; Button("iPhone") { Abgleich.s.entscheide(n.id, 1) }; Button("Beide behalten") { Abgleich.s.entscheide(n.id, 2) } }.buttonStyle(Knopf())
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 14).padding(.vertical, 9).background(c.opacity(0.14))
    }

    private var fuss: some View {
        HStack(spacing: 4) {
            Button { rand.schliessen(); ablage.aendere(n.id) { $0.archiviert = true } } label: { Label("Archiv", systemImage: "archivebox") }.help("Ins Archiv legen")
            Button { rand.schliessen(); ablage.aendere(n.id) { $0.geloescht = Date() } } label: { Label("Löschen", systemImage: "trash") }.help("In den Papierkorb (30 Tage)")
            if n.hatFertige { Button { ed?.fertigeEntfernen() } label: { Label("Erledigte", systemImage: "eraser") }.help("Abgehakte Zeilen entfernen") }
            Spacer(minLength: 0)
            if n.timerFertig == true { Button("Timer fertig") { ablage.aendere(n.id, zeit: false, still: true) { $0.timerFertig = nil } }.buttonStyle(Knopf(farbe: c)) }
            Button { diktat.laeuft ? diktat.stopp() : diktat.start(rand) } label: {
                Image(systemName: diktat.laeuft ? "stop.fill" : "mic").font(.system(size: 14, weight: .medium)).foregroundStyle(diktat.laeuft ? Color.black.opacity(0.8) : c)
                    .frame(width: 32, height: 32).background(Circle().fill(diktat.laeuft ? c : c.opacity(0.16))).overlay(Circle().strokeBorder(c.opacity(0.45)))
                    .background(Circle().fill(c.opacity(diktat.laeuft ? 0.3 : 0)).scaleEffect(1 + diktat.pegel * 0.7)).animation(.easeOut(duration: 0.12), value: diktat.pegel)
            }.buttonStyle(.plain).help(diktat.laeuft ? "Diktat beenden" : "Diktieren").accessibilityLabel(diktat.laeuft ? "Diktat beenden" : "Diktieren")
        }.buttonStyle(Knopf(flaeche: false)).labelStyle(Eng()).padding(.leading, 12).padding(.trailing, 12).padding(.bottom, 10).padding(.top, 4)
    }

    private var griff: some View {
        Color.clear.frame(width: 14, height: 14).contentShape(Rectangle())
            .onHover { $0 ? NSCursor.crosshair.push() : NSCursor.pop() }
            .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global).onChanged { _ in
                let p = NSEvent.mouseLocation
                if startMass == nil { startMass = (p, ablage.e.breite, ablage.e.hoehe) }
                let (o, b, h) = startMass!, s: Double = rand.geo.seite == .rechts ? -1 : 1, mitte: Double = rand.geo.seite.hochkant ? 1 : 2, mitte2: Double = rand.geo.seite.hochkant ? 2 : 1
                var e = ablage.e
                let dx = Double(p.x - o.x), dy = Double(o.y - p.y)
                e.breite = min(max(b + s * dx * mitte, 330), 760); e.hoehe = min(max(h + dy * mitte2, 300), 1100); ablage.e = e
            }.onEnded { _ in startMass = nil })
            .accessibilityHidden(true)
    }
}

struct ThemaSchalter: View {
    @ObservedObject var ablage: Ablage
    @Environment(\.colorScheme) var schema
    var body: some View {
        Button { ablage.e.thema = schema == .dark ? 1 : 2 } label: { Image(systemName: schema == .dark ? "sun.max" : "moon") }.buttonStyle(Knopf()).help(schema == .dark ? "Hell" : "Dunkel").accessibilityLabel(schema == .dark ? "Helles Aussehen" : "Dunkles Aussehen")
    }
}

/// Einfache Anordnung mit Zeilenumbruch.
struct Umbruch: Layout {
    var abstand: CGFloat
    private func orte(_ b: CGFloat, _ s: Subviews) -> ([CGPoint], CGSize) {
        var x: CGFloat = 0, y: CGFloat = 0, h: CGFloat = 0, w: CGFloat = 0, p: [CGPoint] = []
        for v in s { let g = v.sizeThatFits(.unspecified); if x > 0, x + g.width > b { x = 0; y += h + abstand; h = 0 }; p.append(CGPoint(x: x, y: y)); x += g.width + abstand; h = max(h, g.height); w = max(w, x - abstand) }
        return (p, CGSize(width: w, height: y + h))
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { orte(proposal.width ?? 400, subviews).1 }
    func placeSubviews(in r: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { for (v, p) in zip(subviews, orte(r.width, subviews).0) { v.place(at: CGPoint(x: r.minX + p.x, y: r.minY + p.y), proposal: .unspecified) } }
}
