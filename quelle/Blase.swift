// Dockwerk – die Karte, die über einem Widget aufgeht.
import AppKit
import SwiftUI

final class BlasenPanel: NSPanel { override var canBecomeKey: Bool { true }; var esc: () -> Void = {}; override func cancelOperation(_ s: Any?) { esc() } }
@MainActor final class BlasenLage: ObservableObject { @Published var auf = false; var groesse: (CGSize) -> Void = { _ in } }

@MainActor final class Blase {
    let element: Element?; private let p = BlasenPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false), lage = BlasenLage(), h: NSHostingView<BlasenRahmen>
    private weak var schirm: NSScreen?; private let nachOben: Bool; private var anker = NSRect.zero, kante: CGFloat = 0, horcher: [Any] = []
    private static let luft: CGFloat = 26
    var fenster: NSPanel { p }
    convenience init(_ e: Element, _ l: Leiste) {
        self.init(e.ding, element: e, stufe: NSWindow.Level(rawValue: l.panel.level.rawValue + 1), oben: false, ausnahme: l.panel) { [weak l] in l?.blaseZu() }
        folge(l.panel.convertToScreen(e.r), kante: l.panel.convertToScreen(l.leisteR).maxY, schirm: l.panel.screen); zeigen()
    }
    /// oben: Die Karte hängt unter der Menüleiste, sonst steht sie über dem Dock.
    init(_ d: Ding, element e: Element? = nil, stufe: NSWindow.Level, oben: Bool, ausnahme: NSWindow?, schliessen: @escaping () -> Void) {
        element = e; nachOben = oben; h = NSHostingView(rootView: BlasenRahmen(d: d, oben: oben, lage: lage)); h.sizingOptions = [.intrinsicContentSize]
        p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.level = stufe; p.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]; p.isReleasedWhenClosed = false; p.hidesOnDeactivate = false; p.animationBehavior = .none; p.contentView = h
        lage.groesse = { [weak self] g in DispatchQueue.main.async { MainActor.assumeIsolated { guard let self, g.width > 60, abs(g.width - self.p.frame.width) > 1 || abs(g.height - self.p.frame.height) > 1 else { return }; self.p.setContentSize(g); self.setze() } } }
        p.esc = schliessen
        p.setContentSize(h.fittingSize)
        horcher = [NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in MainActor.assumeIsolated { schliessen() } } as Any,
                   NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self, weak ausnahme] e in MainActor.assumeIsolated { if let self, e.window !== self.p, e.window !== ausnahme { schliessen() } }; return e } as Any]
        if [.cpu, .ram, .speicher, .akku, .netz].contains(d.art) { System.s.prozesseLesen() }
        if d.art == .ordner, let q = d.pfad, !Speicher.s.e.ordnerFrei.contains(q) { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { MainActor.assumeIsolated { Speicher.s.e.ordnerFrei.append(q) } } }
    }
    func zeigen() { p.orderFrontRegardless(); p.makeKey(); let nah = ruhig ? Animation.easeOut(duration: 0.12) : .spring(duration: 0.34, bounce: 0.24); DispatchQueue.main.async { MainActor.assumeIsolated { withAnimation(nah) { self.lage.auf = true } } } }
    func folge(_ r: NSRect, kante k: CGFloat, schirm s: NSScreen?) { anker = r; kante = k; if let s { schirm = s }; setze() }
    private func setze() {
        guard anker != .zero, let s = schirm ?? NSScreen.main else { return }; let g = p.frame.size, r = anker
        let o = NSPoint(x: round(min(max(s.frame.minX - Self.luft + 10, r.midX - g.width / 2), s.frame.maxX - g.width + Self.luft - 10)), y: round(nachOben ? kante - 6 - g.height + Self.luft : kante + 10 - Self.luft)); if p.frame.origin != o { p.setFrameOrigin(o) }
    }
    func zu() { horcher.forEach(NSEvent.removeMonitor); horcher = []; withAnimation(ruhig ? .easeOut(duration: 0.1) : .easeIn(duration: 0.14)) { lage.auf = false }; let p = p; DispatchQueue.main.asyncAfter(deadline: .now() + 0.17) { p.orderOut(nil) } }
}
struct Glas: NSViewRepresentable { let ecke: CGFloat
    func makeNSView(context: Context) -> NSView { glasAnsicht(ecke) }
    func updateNSView(_ v: NSView, context: Context) { glasEcke(v, ecke) } }
struct BlasenRahmen: View {
    let d: Ding; var oben = false; @ObservedObject var lage: BlasenLage
    var body: some View {
        BlasenInhalt(d: d).padding(18).background { ZStack { Glas(ecke: 26); RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color(nsColor: .windowBackgroundColor).opacity(0.62)); RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.18), lineWidth: 0.7) } }
            .shadow(color: .black.opacity(0.22), radius: 14, y: 6).padding(26)
            .background { GeometryReader { g in Color.clear.onChange(of: g.size, initial: true) { _, n in lage.groesse(n) } } }
            .scaleEffect(lage.auf ? 1 : 0.86, anchor: oben ? .top : .bottom).offset(y: lage.auf ? 0 : oben ? -10 : 10).opacity(lage.auf ? 1 : 0).fixedSize()
    }
}
struct Kopf: View { let t: String; var z: String? = nil
    var body: some View { HStack(alignment: .firstTextBaseline) { Text(t).font(.system(size: 17, weight: .bold)); Spacer(); if let z { Text(z).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary) } } } }
struct RundKnopf: View { let bild: String, hilfe: String; var g: CGFloat = 38; var farbe: Color? = nil; let tu: () -> Void
    @State private var drauf = false
    var body: some View { Button(action: tu) { Image(systemName: bild).font(.system(size: g * 0.4, weight: .bold)).contentTransition(.symbolEffect(.replace)).foregroundStyle(farbe == nil ? AnyShapeStyle(.primary) : AnyShapeStyle(.white)).frame(width: g, height: g).background(Circle().fill(farbe.map { AnyShapeStyle($0) } ?? AnyShapeStyle(.primary.opacity(drauf ? 0.18 : 0.09)))).scaleEffect(drauf ? 1.05 : 1).contentShape(Circle()) }.buttonStyle(DruckStil()).onHover { drauf = $0 }.animation(.spring(duration: 0.2), value: drauf).help(hilfe).accessibilityLabel(hilfe) } }
struct DruckStil: ButtonStyle { func makeBody(configuration c: Configuration) -> some View { c.label.scaleEffect(c.isPressed ? 0.93 : 1).animation(.spring(duration: 0.18, bounce: 0.3), value: c.isPressed) } }

struct BlasenInhalt: View {
    let d: Ding
    var body: some View {
        switch d.art {
        case .uhr, .datum, .termine: KalenderB()
        case .aufgaben: AufgabenB()
        case .wetter: WetterB()
        case .musik: MusikB()
        case .cpu, .ram, .netz, .speicher, .akku: SystemB()
        case .fokus: FokusB()
        case .stunde: StundenB()
        case .countdown: CountdownB(id: d.id, name: d.name ?? "", datum: d.datum ?? Date().addingTimeInterval(86400 * 14))
        case .klang: KlangB()
        case .ordner: OrdnerB(pfad: d.pfad ?? "")
        case .aktive: AktiveB()
        default: EmptyView()
        }
    }
}
struct KalenderB: View {
    @ObservedObject var k = Kal.s; @ObservedObject var t = Takt.s
    @State private var monat = 0; @State private var wahl: Date?
    var body: some View {
        let c = Calendar.current, heute = c.startOfDay(for: t.jetzt), m = c.date(byAdding: .month, value: monat, to: c.date(from: c.dateComponents([.year, .month], from: heute))!)!, vor = (c.component(.weekday, from: m) - c.firstWeekday + 7) % 7, n = c.range(of: .day, in: .month, for: m)!.count, w = wahl ?? heute
        HStack(alignment: .top, spacing: 20) {
            VStack(spacing: 8) {
                HStack { Text(m.formatted(.dateTime.month(.wide).year())).font(.system(size: 17, weight: .bold)).contentTransition(.numericText()); Spacer(); RundKnopf(bild: "chevron.left", hilfe: "Voriger Monat", g: 28) { withAnimation(.spring(duration: 0.3)) { monat -= 1 } }; RundKnopf(bild: "circle.fill", hilfe: "Heute", g: 28) { withAnimation(.spring(duration: 0.3)) { monat = 0; wahl = nil } }; RundKnopf(bild: "chevron.right", hilfe: "Nächster Monat", g: 28) { withAnimation(.spring(duration: 0.3)) { monat += 1 } } }
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(34), spacing: 2), count: 7), spacing: 2) {
                    ForEach(0..<7, id: \.self) { i in Text(c.veryShortWeekdaySymbols[(i + c.firstWeekday - 1) % 7]).font(.system(size: 11, weight: .bold)).foregroundStyle(.secondary) }
                    ForEach(0..<42, id: \.self) { i in let x = i - vor; if x >= 0, x < n { let g = c.date(byAdding: .day, value: x, to: m)!, h = g == heute, s = g == w
                        Button { withAnimation(.spring(duration: 0.25)) { wahl = g } } label: { Text("\(x + 1)").font(.system(size: 14, weight: h ? .bold : .medium, design: .rounded)).foregroundStyle(h ? .white : c.isDateInWeekend(g) ? .secondary : .primary).frame(width: 34, height: 32).background { if h { Circle().fill(Color(hex: 0xE4572E)) } else if s { Circle().fill(.primary.opacity(0.12)) } } }.buttonStyle(DruckStil()).accessibilityLabel(g.formatted(date: .long, time: .omitted)) } else { Color.clear.frame(width: 34, height: 32) } }
                }
            }.frame(width: 252)
            VStack(alignment: .leading, spacing: 9) {
                Kopf(t: w == heute ? "Heute" : w.formatted(.dateTime.weekday(.wide)), z: w.formatted(.dateTime.day().month(.abbreviated)))
                if !k.darfTermine { Text("Damit deine Termine hier stehen, braucht Dockwerk den Kalender.").font(.system(size: 13)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true); Button("Kalender freigeben") { Kal.s.fragen(.event) }.controlSize(.large) }
                else { let e = k.tag(w); if e.isEmpty { Text("Keine Termine").font(.system(size: 13)).foregroundStyle(.secondary) }
                    ScrollView { VStack(alignment: .leading, spacing: 9) { ForEach(e) { e in HStack(spacing: 9) { Capsule().fill(Color(nsColor: e.farbe)).frame(width: 4, height: 32); VStack(alignment: .leading, spacing: 1) { Text(e.titel).font(.system(size: 13, weight: .semibold)).lineLimit(1); Text(e.ganztags ? "ganztägig" : "\(e.von.formatted(date: .omitted, time: .shortened)) – \(e.bis.formatted(date: .omitted, time: .shortened))").font(.system(size: 12)).monospacedDigit().foregroundStyle(.secondary) } } } }.frame(maxWidth: .infinity, alignment: .leading) }.scrollIndicators(.never) }
                Spacer(minLength: 0)
                Button { NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app")) } label: { Label("Kalender öffnen", systemImage: "arrow.up.forward").font(.system(size: 12, weight: .medium)) }.buttonStyle(.plain).foregroundStyle(.secondary)
            }.frame(width: 206, height: 268)
        }
    }
}
struct AufgabenB: View {
    @ObservedObject var k = Kal.s; @State private var neu = ""; @FocusState private var fokus: Bool
    var body: some View { VStack(alignment: .leading, spacing: 11) {
        Kopf(t: "Erinnerungen", z: "\(k.aufgaben.filter { !$0.fertig }.count) offen")
        HStack { Image(systemName: "plus").foregroundStyle(.secondary); TextField("Neue Erinnerung", text: $neu).textFieldStyle(.plain).focused($fokus).onSubmit { let t = neu.trimmingCharacters(in: .whitespaces); if !t.isEmpty { Kal.s.neu(t); neu = ""; haptik() } } }.font(.system(size: 14)).padding(.horizontal, 11).frame(height: 36).background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(.primary.opacity(0.07)))
        ScrollView { VStack(alignment: .leading, spacing: 2) { ForEach(k.aufgaben.prefix(40)) { a in Button { Kal.s.fertig(a); haptik() } label: { HStack(spacing: 10) { Image(systemName: a.fertig ? "checkmark.circle.fill" : "circle").font(.system(size: 18)).foregroundStyle(Color(hex: 0x3E8BE8)).contentTransition(.symbolEffect(.replace)); VStack(alignment: .leading, spacing: 0) { Text(a.titel).font(.system(size: 13.5, weight: .medium)).strikethrough(a.fertig).lineLimit(2); if let w = a.wann { Text(w.formatted(.dateTime.weekday(.abbreviated).day().month().hour().minute())).font(.system(size: 11.5)).foregroundStyle(w < Date() ? Color(hex: 0xE4572E) : .secondary) } }; Spacer(minLength: 0) }.padding(.vertical, 5).contentShape(Rectangle()) }.buttonStyle(DruckStil()).opacity(a.fertig ? 0.5 : 1) } } }.scrollIndicators(.never).frame(height: 230)
    }.frame(width: 290).onAppear { fokus = true } }
}
struct WetterB: View {
    @ObservedObject var w = Wetter.s; @ObservedObject var t = Takt.s
    var body: some View { VStack(alignment: .leading, spacing: 14) {
        if let x = w.d { let h = himmel(x.current.weather_code, tag: x.current.is_day == 1), lo = x.daily.temperature_2m_min.min() ?? 0, hi = max(lo + 1, x.daily.temperature_2m_max.max() ?? 1), s = x.naechste(t.jetzt, 8)
            HStack(spacing: 14) { Image(systemName: h.symbol).symbolRenderingMode(.multicolor).font(.system(size: 38)).frame(width: 52); VStack(alignment: .leading, spacing: 0) { Text(Speicher.s.e.ort.name).font(.system(size: 13, weight: .medium)).opacity(0.85); Text("\(Int(x.current.temperature_2m.rounded()))°").zahl(38) }; Spacer(); VStack(alignment: .trailing, spacing: 3) { Text(h.text).font(.system(size: 14, weight: .semibold)); Text("Gefühlt \(Int(x.current.apparent_temperature.rounded()))°"); Text("Wind \(Int(x.current.wind_speed_10m.rounded())) km/h"); Text("Feuchte \(Int(x.current.relative_humidity_2m)) %") }.font(.system(size: 12)).opacity(0.95) }
                .foregroundStyle(.white).padding(14).background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(LinearGradient(colors: himmelsfarben(x.current.weather_code, tag: x.current.is_day == 1, daemmer: false), startPoint: .top, endPoint: .bottom))).environment(\.colorScheme, .dark)
            HStack(spacing: 0) { ForEach(s, id: \.self) { i in VStack(spacing: 5) { Text(Date(timeIntervalSince1970: x.hourly.time[i]).formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)))).font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary); Wetterzeichen(n: himmel(x.hourly.weather_code[i], tag: x.hourly.is_day[i] == 1).symbol).font(.system(size: 16)).frame(height: 20); Text("\(Int(x.hourly.temperature_2m[i].rounded()))°").zahl(14); Text((x.hourly.precipitation_probability[i] ?? 0) >= 15 ? "\(Int(x.hourly.precipitation_probability[i] ?? 0))%" : " ").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(Color(hex: 0x2E86D8)) }.frame(maxWidth: .infinity) } }
            Divider()
            VStack(spacing: 7) { ForEach(x.daily.time.indices, id: \.self) { i in HStack(spacing: 10) { Text(i == 0 ? "Heute" : Date(timeIntervalSince1970: x.daily.time[i] + 43200).formatted(.dateTime.weekday(.abbreviated))).font(.system(size: 13, weight: .semibold)).frame(width: 46, alignment: .leading); Wetterzeichen(n: himmel(x.daily.weather_code[i], tag: true).symbol).font(.system(size: 15)).frame(width: 24); Text("\(Int(x.daily.temperature_2m_min[i].rounded()))°").zahl(13, .medium).foregroundStyle(.secondary).frame(width: 32, alignment: .trailing)
                GeometryReader { g in let a = (x.daily.temperature_2m_min[i] - lo) / (hi - lo), b = (x.daily.temperature_2m_max[i] - lo) / (hi - lo); Capsule().fill(.primary.opacity(0.1)).overlay(alignment: .leading) { Capsule().fill(LinearGradient(colors: [Color(hex: 0x4FA3E0), Color(hex: 0xF2A33C)], startPoint: .leading, endPoint: .trailing)).frame(width: max(6, g.size.width * (b - a))).offset(x: g.size.width * a) } }.frame(height: 5)
                Text("\(Int(x.daily.temperature_2m_max[i].rounded()))°").zahl(13).frame(width: 30, alignment: .trailing) } } }
            Text("Daten: Open-Meteo.com").font(.system(size: 10.5)).foregroundStyle(.tertiary)
        } else { Kopf(t: "Wetter"); Text(w.fehler ? "Gerade keine Verbindung. Dockwerk versucht es gleich noch einmal." : "Lädt …").foregroundStyle(.secondary) }
    }.frame(width: 344) }
}
/// Bunte Wettersymbole haben weiße Wolken. Auf hellem Grund wären sie unsichtbar.
struct Wetterzeichen: View { let n: String; @Environment(\.colorScheme) var s
    var body: some View { let wolke = Color(hex: 0x7E8B9A), sonne = Color(hex: 0xF0A020), nass = Color(hex: 0x2E86D8), mond = Color(hex: 0x5B62B8)
        if s == .dark { Image(systemName: n).symbolRenderingMode(.multicolor) }
        else if n.hasPrefix("sun.") { Image(systemName: n).foregroundStyle(sonne) } else if n.hasPrefix("moon") { Image(systemName: n).foregroundStyle(mond) }
        else if n.contains("sun.rain") { Image(systemName: n).symbolRenderingMode(.palette).foregroundStyle(wolke, sonne, nass) } else if n.contains("moon.rain") { Image(systemName: n).symbolRenderingMode(.palette).foregroundStyle(wolke, mond, nass) }
        else if n.contains("sun") { Image(systemName: n).symbolRenderingMode(.palette).foregroundStyle(wolke, sonne) } else if n.contains("moon") { Image(systemName: n).symbolRenderingMode(.palette).foregroundStyle(wolke, mond) }
        else { Image(systemName: n).symbolRenderingMode(.palette).foregroundStyle(wolke, nass) } } }
struct MusikB: View {
    @ObservedObject var m = Musik.s; @ObservedObject var t = Takt.s; @State private var zieh: Double?
    var body: some View { VStack(spacing: 14) {
        Cover(g: 232, e: 18).shadow(color: .black.opacity(0.28), radius: 12, y: 6).scaleEffect(m.laeuft || !m.da ? 1 : 0.92).animation(.spring(duration: 0.45, bounce: 0.3), value: m.laeuft)
        VStack(spacing: 2) { Text(m.da ? m.titel : "Nichts läuft").font(.system(size: 16, weight: .bold)).lineLimit(1); Text(m.da ? m.wer : "Starte Musik oder Spotify").font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1) }
        if m.da { let p = zieh ?? (m.dauer > 0 ? m.position(t.jetzt) / m.dauer : 0)
            VStack(spacing: 4) { GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(.primary.opacity(0.13)); Capsule().fill(.primary.opacity(0.85)).frame(width: max(6, g.size.width * p)) }.frame(height: zieh == nil ? 6 : 10).frame(maxHeight: .infinity).contentShape(Rectangle()).gesture(DragGesture(minimumDistance: 0).onChanged { zieh = min(1, max(0, $0.location.x / g.size.width)) }.onEnded { _ in if let z = zieh { Musik.s.springe(z * m.dauer) }; zieh = nil }) }.frame(height: 16).animation(.spring(duration: 0.2), value: zieh == nil)
                HStack { Text(zeit(p * m.dauer)); Spacer(); Text("-" + zeit(m.dauer * (1 - p))) }.font(.system(size: 11, weight: .medium)).monospacedDigit().foregroundStyle(.secondary) } }
        HStack(spacing: 16) { RundKnopf(bild: "backward.fill", hilfe: "Zurück", g: 42) { m.zurueck() }; RundKnopf(bild: m.laeuft ? "pause.fill" : "play.fill", hilfe: m.laeuft ? "Pause" : "Abspielen", g: 54, farbe: Color(nsColor: m.ton)) { m.spiel() }; RundKnopf(bild: "forward.fill", hilfe: "Weiter", g: 42) { m.weiter() } }
        if m.da { Button("In \(m.quelle == .spotify ? "Spotify" : "Musik") zeigen") { m.oeffnen() }.buttonStyle(.plain).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary) }
    }.frame(width: 232) }
    private func zeit(_ s: Double) -> String { let n = Int(s); return "\(n / 60):" + String(format: "%02d", n % 60) }
}
struct SystemB: View {
    @ObservedObject var s = System.s; let takt = Timer.publish(every: 3, on: .main, in: .common).autoconnect()
    var body: some View { VStack(alignment: .leading, spacing: 14) {
        Kopf(t: "Dein Mac", z: s.hatAkku ? (s.laedt ? "Am Netzteil" : s.rest.map { "noch \(uhrzeit($0)) Std" } ?? "Akkubetrieb") : nil)
        HStack(spacing: 14) { ring("CPU", s.cpu, "\(Int(s.cpu * 100))%", .cpu); ring("RAM", s.ram, "\(Int(s.ram * 100))%", .ram); ring("Belegt", 1 - Double(s.frei) / Double(s.ganz), "\(Int((1 - Double(s.frei) / Double(s.ganz)) * 100))%", .speicher); if s.hatAkku { ring("Akku", s.akku, "\(Int(s.akku * 100))%", .akku) } }
        HStack { Label(tempo(s.rein), systemImage: "arrow.down"); Spacer(); Label(tempo(s.raus), systemImage: "arrow.up"); Spacer(); Label(giga(s.frei) + " frei", systemImage: "internaldrive") }.font(.system(size: 12, weight: .medium)).monospacedDigit().foregroundStyle(.secondary)
        Divider()
        VStack(spacing: 6) { ForEach(s.prozesse.indices, id: \.self) { i in let p = s.prozesse[i]; HStack { Text(p.name).font(.system(size: 12.5, weight: .medium)).lineLimit(1); Spacer(); Text("\(Int(p.mb)) MB").font(.system(size: 12)).foregroundStyle(.secondary).frame(width: 64, alignment: .trailing); Text(String(format: "%.1f %%", p.cpu).replacingOccurrences(of: ".", with: ",")).font(.system(size: 12, weight: .semibold)).frame(width: 60, alignment: .trailing) }.monospacedDigit() } }.frame(minHeight: 120, alignment: .top)
        Button { NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app")) } label: { Label("Aktivitätsanzeige", systemImage: "arrow.up.forward").font(.system(size: 12, weight: .medium)) }.buttonStyle(.plain).foregroundStyle(.secondary)
    }.frame(width: 316).onReceive(takt) { _ in System.s.prozesseLesen() } }
    private func ring(_ n: String, _ w: Double, _ t: String, _ a: Art) -> some View { VStack(spacing: 6) { Ring(wert: w, farbe: systemFarbe(a), dicke: 7).frame(width: 62, height: 62).overlay { Text(t).zahl(15, .bold) }; Text(n).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(.secondary) }.frame(maxWidth: .infinity) }
}
struct FokusB: View {
    @ObservedObject var f = Fokus.s; @ObservedObject var t = Takt.s; @ObservedObject var s = Speicher.s
    var body: some View { let c = f.pause ? Color(hex: 0x3FB968) : Color(hex: 0xF0803C)
        VStack(spacing: 14) {
            Picker("", selection: Binding(get: { f.pause }, set: { f.neu(pause: $0) })) { Text("Fokus").tag(false); Text("Pause").tag(true) }.pickerStyle(.segmented).labelsHidden()
            Ring(wert: f.anteil(t.jetzt), farbe: c, dicke: 13).frame(width: 178, height: 178).overlay { VStack(spacing: 0) { Text(dauer(f.uebrig(t.jetzt))).zahl(40).contentTransition(.numericText(countsDown: true)).animation(.spring(duration: 0.3), value: Int(f.uebrig(t.jetzt))); Text(f.pause ? "Durchatmen" : "Runde \(f.runden + 1)").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary) } }
            HStack(spacing: 14) { RundKnopf(bild: "arrow.counterclockwise", hilfe: "Neu beginnen", g: 40) { f.neu(pause: f.pause) }; RundKnopf(bild: f.laeuft ? "pause.fill" : "play.fill", hilfe: f.laeuft ? "Anhalten" : "Starten", g: 56, farbe: c) { f.umschalten() }; RundKnopf(bild: "forward.end.fill", hilfe: "Überspringen", g: 40) { f.neu(pause: !f.pause) } }
            HStack { Stepper("Fokus \(s.e.fokusMin) Min", value: $s.e.fokusMin, in: 5...120, step: 5); Spacer(); Stepper("Pause \(s.e.pauseMin)", value: $s.e.pauseMin, in: 1...60) }.font(.system(size: 12)).fixedSize()
            Text("Heute: \(f.runden) \(f.runden == 1 ? "Runde" : "Runden"), \(f.minuten) Minuten").font(.system(size: 12)).foregroundStyle(.secondary)
        }.frame(width: 262) }
}
struct StundenB: View {
    @ObservedObject var t = Takt.s; @ObservedObject var s = Speicher.s
    var body: some View { let l = StundenLage(s.e.stunden, t.jetzt), b = Color(hex: 0x4E8DF5)
        VStack(alignment: .leading, spacing: 4) { Kopf(t: "Heute in der Schule").padding(.bottom, 6)
            ForEach(s.e.stunden.sorted { $0.von < $1.von }) { x in let j = l.jetzt?.id == x.id; HStack { Text(x.name).font(.system(size: 13, weight: j ? .bold : .medium)); Spacer(); if j { Text("noch \(l.rest) Min").font(.system(size: 12, weight: .bold)).foregroundStyle(b) }; Text("\(uhrzeit(x.von)) – \(uhrzeit(x.bis))").font(.system(size: 12)).monospacedDigit().foregroundStyle(.secondary) }.padding(.horizontal, 10).padding(.vertical, 6).background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(j ? b.opacity(0.14) : .clear)) }
            Button("Zeiten ändern …") { Zentrale.s.kartenZu(); Fenster.s.zeigen(.inhalte) }.buttonStyle(.plain).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary).padding(.top, 8).padding(.leading, 10)
        }.frame(width: 290) }
}
struct CountdownB: View { let id: String; @State var name: String; @State var datum: Date
    var body: some View { VStack(alignment: .leading, spacing: 12) { Kopf(t: "Countdown", z: { let n = tageBis(datum, Date()); return n == 0 ? "heute" : n == 1 ? "1 Tag" : "\(n) Tage" }()); TextField("Worauf wartest du? Zum Beispiel Osterferien", text: $name).textFieldStyle(.roundedBorder); DatePicker("", selection: $datum, displayedComponents: .date).datePickerStyle(.graphical).labelsHidden(); Button("Übernehmen") { Speicher.s.aendereDing(id) { $0.name = name.isEmpty ? nil : name; $0.datum = datum }; Zentrale.s.kartenZu() }.keyboardShortcut(.defaultAction).controlSize(.large).frame(maxWidth: .infinity, alignment: .trailing) }.frame(width: 268) } }
struct KlangB: View { @ObservedObject var k = Klang.s
    var body: some View { VStack(alignment: .leading, spacing: 12) { Kopf(t: "Klänge", z: k.laeuft ? "läuft" : nil)
        LazyVGrid(columns: [GridItem(.fixed(92)), GridItem(.fixed(92)), GridItem(.fixed(92))], spacing: 8) { ForEach(KLAENGE.indices, id: \.self) { i in let x = KLAENGE[i], an = k.laeuft && k.art == i; Button { if an { k.aus() } else { k.art = i; k.an() }; haptik() } label: { VStack(spacing: 6) { Image(systemName: x.symbol).font(.system(size: 21, weight: .semibold)); Text(x.name).font(.system(size: 11, weight: .semibold)).lineLimit(2).multilineTextAlignment(.center) }.foregroundStyle(an ? .white : .primary).frame(width: 92, height: 78).background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(an ? Color(hex: x.farbe) : .primary.opacity(0.07))) }.buttonStyle(DruckStil()).animation(.spring(duration: 0.25), value: an) } }
        HStack { Image(systemName: "speaker.fill"); Slider(value: $k.laut, in: 0...1); Image(systemName: "speaker.wave.3.fill") }.font(.system(size: 12)).foregroundStyle(.secondary) }.frame(width: 292) } }
struct OrdnerB: View { let pfad: String; @State private var l: [URL] = []; @State private var geladen = false
    var body: some View { VStack(alignment: .leading, spacing: 10) { Kopf(t: FileManager.default.displayName(atPath: pfad), z: "Neueste zuerst")
        if geladen, l.isEmpty { Text("Nichts zu sehen. Falls macOS nachfragt: Zugriff auf den Ordner erlauben.").font(.system(size: 13)).foregroundStyle(.secondary).frame(maxHeight: .infinity) }
        ScrollView { LazyVGrid(columns: Array(repeating: GridItem(.fixed(86), spacing: 6), count: 4), spacing: 8) { ForEach(l, id: \.self) { u in Kachelchen(bild: NSWorkspace.shared.icon(forFile: u.path), name: u.lastPathComponent) { NSWorkspace.shared.open(u); Zentrale.s.kartenZu() }.onDrag { NSItemProvider(object: u as NSURL) }.contextMenu { Button("Im Finder zeigen") { NSWorkspace.shared.activateFileViewerSelecting([u]) } } } } }.scrollIndicators(.never)
        Button { NSWorkspace.shared.open(URL(fileURLWithPath: pfad)) } label: { Label("Im Finder öffnen", systemImage: "arrow.up.forward").font(.system(size: 12, weight: .medium)) }.buttonStyle(.plain).foregroundStyle(.secondary) }.frame(width: 368, height: 330).task { let p = pfad; l = await Task.detached { Ordner.neueste(p, 40) }.value; geladen = true } } }
struct Kachelchen: View { let bild: NSImage, name: String, tu: () -> Void; @State private var drauf = false
    var body: some View { Button(action: tu) { VStack(spacing: 5) { Image(nsImage: bild).resizable().interpolation(.high).frame(width: 48, height: 48).scaleEffect(drauf ? 1.08 : 1); Text(name).font(.system(size: 11, weight: .medium)).lineLimit(2).multilineTextAlignment(.center).frame(height: 28, alignment: .top) }.frame(width: 80).padding(4).background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(.primary.opacity(drauf ? 0.08 : 0))).contentShape(Rectangle()) }.buttonStyle(DruckStil()).onHover { drauf = $0 }.animation(.spring(duration: 0.22, bounce: 0.35), value: drauf).help(name) } }
struct AktiveB: View { @State private var l: [NSRunningApplication] = []
    var body: some View { VStack(alignment: .leading, spacing: 10) { Kopf(t: "Laufende Apps", z: "\(l.count)")
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(86), spacing: 6), count: 4), spacing: 8) { ForEach(l, id: \.processIdentifier) { a in Kachelchen(bild: a.icon ?? NSImage(), name: a.localizedName ?? "") { if let u = a.bundleURL { NSWorkspace.shared.openApplication(at: u, configuration: NSWorkspace.OpenConfiguration()) }; Zentrale.s.kartenZu() }.contextMenu { Button("Beenden") { a.terminate(); l.removeAll { $0 == a } } } } } }.frame(width: 368).onAppear { laden() } }
    private func laden() { l = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && $0.processIdentifier != getpid() } } }
