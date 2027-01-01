// Dockwerk – die Widgets in der Leiste. Alle Maße hängen an T (Kachelgröße).
import SwiftUI
import AppKit

struct Look: Equatable {
    var T: CGFloat, kachel: Int, farbe: Int, grund: Int
    static func schema(_ grund: Int) -> ColorScheme? { [2, 4].contains(grund) ? .dark : grund == 3 ? .light : nil }
    var schema: ColorScheme? { kachel == 1 || kachel == 3 ? .dark : kachel == 2 ? .light : Look.schema(grund) }
    var a: Color { Color(hex: PALETTE[min(max(farbe, 0), PALETTE.count - 1)].a) }
    var b: Color { Color(hex: PALETTE[min(max(farbe, 0), PALETTE.count - 1)].b) }
}
extension Look { var ecke: CGFloat { T * 0.25 } }

/// Welcher Knopf gerade unter der Maus liegt oder gedrückt ist.
@MainActor final class Zeiger: ObservableObject { static let s = Zeiger(); @Published var ueber: String?; @Published var gedrueckt: String?}

struct Schema: ViewModifier { let s: ColorScheme?; func body(content: Content) -> some View { if let s { content.environment(\.colorScheme, s) } else { content } } }

struct Kachel<C: View>: View {
    let l: Look, d: Ding; var grund: AnyShapeStyle? = nil; @ViewBuilder var c: C
    var body: some View {
        let f = RoundedRectangle(cornerRadius: l.ecke, style: .continuous)
        c.frame(width: d.breite * l.T, height: l.T).background { if let g = grund { f.fill(g) } else { fuell(f) } }
            .clipShape(f)
            .overlay { f.strokeBorder(LinearGradient(colors: [.white.opacity(l.kachel == 2 ? 0.9 : 0.22), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom), lineWidth: 0.75) }
            .modifier(Schema(s: grund == nil ? l.schema : .dark))
    }
    @ViewBuilder private func fuell(_ f: RoundedRectangle) -> some View {
        switch l.kachel {
        case 1: f.fill(LinearGradient(colors: [Color(hex: 0x23272F), Color(hex: 0x12141A)], startPoint: .top, endPoint: .bottom))
        case 2: f.fill(LinearGradient(colors: [.white, Color(hex: 0xEEF0F3)], startPoint: .top, endPoint: .bottom))
        case 3: f.fill(LinearGradient(colors: [l.a, l.b], startPoint: .topLeading, endPoint: .bottomTrailing))
        default: f.fill(Color.primary.opacity(0.085))
        }
    }
}
struct ZonenKnopf: View {
    let d: Ding, id: String, bild: String, T: CGFloat; var farbe: Color? = nil
    @ObservedObject private var z = Zeiger.s
    var body: some View {
        if let r = zonen(d).first(where: { $0.id == id })?.r {
            let k = d.id + "/" + id, g = r.width * T
            Image(systemName: bild).font(.system(size: g * 0.42, weight: .bold)).contentTransition(.symbolEffect(.replace.downUp))
                .foregroundStyle(farbe == nil ? AnyShapeStyle(.primary) : AnyShapeStyle(.white))
                .frame(width: g, height: g).background(Circle().fill(farbe.map { AnyShapeStyle($0) } ?? AnyShapeStyle(.primary.opacity(z.ueber == k ? 0.22 : 0.11))))
                .scaleEffect(z.gedrueckt == k ? 0.86 : z.ueber == k ? 1.07 : 1).animation(.spring(duration: 0.22, bounce: 0.35), value: z.ueber).animation(.spring(duration: 0.18, bounce: 0.3), value: z.gedrueckt)
                .position(x: r.midX * T, y: r.midY * T)
        }
    }
}
extension View { func zahl(_ g: CGFloat, _ w: Font.Weight = .semibold) -> some View { font(.system(size: g, weight: w, design: .rounded)).monospacedDigit().lineLimit(1) } }

struct Ring: View {
    let wert: Double, farbe: Color, dicke: CGFloat
    var body: some View {
        ZStack { Circle().stroke(farbe.opacity(0.2), lineWidth: dicke); Circle().trim(from: 0, to: min(1, max(0, wert))).stroke(farbe, style: StrokeStyle(lineWidth: dicke, lineCap: .round)).rotationEffect(.degrees(-90)).opacity(wert > 0.002 ? 1 : 0) }
            .padding(dicke / 2).animation(.spring(duration: 0.6), value: wert)
    }
}
/// Weiche Kurve durch die Messwerte.
struct Kurve: Shape {
    var w: [Double], max: Double, zu: Bool
    func path(in r: CGRect) -> Path {
        var p = Path(); guard w.count > 1 else { return p }
        let q = w.enumerated().map { CGPoint(x: r.minX + r.width * CGFloat($0.offset) / CGFloat(w.count - 1), y: r.maxY - r.height * CGFloat(min(1, $0.element / Swift.max(max, 1e-9)))) }
        p.move(to: q[0]); for i in 1..<q.count { let m = (q[i - 1].x + q[i].x) / 2; p.addCurve(to: q[i], control1: CGPoint(x: m, y: q[i - 1].y), control2: CGPoint(x: m, y: q[i].y)) }
        if zu { p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath() }
        return p
    }
}

struct WidgetSicht: View {
    let d: Ding, l: Look
    var body: some View {
        Group {
            switch d.art {
            case .uhr: UhrW(d: d, l: l)
            case .datum: DatumW(d: d, l: l)
            case .termine: TermineW(d: d, l: l)
            case .aufgaben: AufgabenW(d: d, l: l)
            case .wetter: WetterW(d: d, l: l)
            case .musik: MusikW(d: d, l: l)
            case .cpu, .ram, .netz, .speicher, .akku: SystemW(d: d, l: l)
            case .fokus: FokusW(d: d, l: l)
            case .stunde: StundeW(d: d, l: l)
            case .countdown: CountdownW(d: d, l: l)
            case .klang: KlangW(d: d, l: l)
            case .bild: BildW(d: d, l: l)
            case .trenner: RoundedRectangle(cornerRadius: 1).fill(.primary.opacity(0.2)).frame(width: 1, height: l.T * 0.7).frame(width: d.breite * l.T, height: l.T).modifier(Schema(s: Look.schema(l.grund)))
            case .raumwahl: RaumwahlW(l: l, b: d.breite)
            default: EmptyView()
            }
        }.frame(width: d.breite * l.T, height: l.T)
    }
}

struct UhrW: View {
    let d: Ding, l: Look; @ObservedObject var t = Takt.s
    var body: some View {
        let T = l.T, k = Calendar.current, h = k.component(.hour, from: t.jetzt), m = k.component(.minute, from: t.jetzt)
        if d.stil == 0 {
            Kachel(l: l, d: d) { HStack(spacing: T * 0.14) {
                Zifferblatt(t: t.jetzt, g: T * 0.84)
                if d.groesse > 1 { VStack(alignment: .leading, spacing: 0) { Text(String(format: "%d:%02d", h, m)).zahl(T * 0.34).contentTransition(.numericText()); Text(t.jetzt.formatted(.dateTime.weekday(.wide))).font(.system(size: T * 0.19, weight: .medium)).foregroundStyle(.secondary) }.frame(maxWidth: .infinity, alignment: .leading) }
            }.padding(.horizontal, T * 0.08) }
        } else if d.stil == 1 {
            Kachel(l: l, d: d) {
                if d.groesse == 1 { VStack(spacing: -T * 0.06) { Text(String(format: "%02d", h)).zahl(T * 0.44, .bold); Text(String(format: "%02d", m)).zahl(T * 0.44, .bold).foregroundStyle(.secondary).contentTransition(.numericText()) } }
                else { VStack(spacing: -T * 0.02) { Text(String(format: "%d:%02d", h, m)).zahl(T * 0.52, .semibold).contentTransition(.numericText()); Text(t.jetzt.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.system(size: T * 0.17, weight: .medium)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7) }.padding(.horizontal, T * 0.08) }
            }.animation(.spring(duration: 0.45), value: m)
        } else {
            HStack(spacing: T * 0.07) { ForEach([h, m].prefix(d.groesse == 1 ? 1 : 2).indices, id: \.self) { i in KlappKarte(text: String(format: "%02d", i == 0 ? h : m), T: T, b: d.groesse == 1 ? T : (d.breite * T - T * 0.07) / 2, l: l) } }
        }
    }
}
struct Zifferblatt: View {
    let t: Date, g: CGFloat
    var body: some View {
        let k = Calendar.current, s = Double(k.component(.second, from: t)), m = Double(k.component(.minute, from: t)) + s / 60, h = Double(k.component(.hour, from: t) % 12) + m / 60
        // Fortlaufender Winkel, damit der Zeiger bei 60 → 0 nicht rückwärts läuft
        let sek = floor(t.timeIntervalSince1970) * 6
        ZStack {
            Circle().fill(LinearGradient(colors: [.white, Color(hex: 0xE9EBEE)], startPoint: .top, endPoint: .bottom)).shadow(color: .black.opacity(0.18), radius: g * 0.02, y: g * 0.012)
            ForEach(0..<12) { i in Capsule().fill(Color(hex: i % 3 == 0 ? 0x20242B : 0x9AA1AB)).frame(width: g * (i % 3 == 0 ? 0.032 : 0.02), height: g * (i % 3 == 0 ? 0.095 : 0.06)).offset(y: -g * 0.415).rotationEffect(.degrees(Double(i) * 30)) }
            zeiger(g * 0.055, g * 0.25, Color(hex: 0x20242B)).rotationEffect(.degrees(h * 30))
            zeiger(g * 0.042, g * 0.36, Color(hex: 0x20242B)).rotationEffect(.degrees(m * 6))
            zeiger(g * 0.018, g * 0.4, Color(hex: 0xE4572E)).rotationEffect(.degrees(sek)).animation(.spring(duration: 0.28, bounce: 0.45), value: sek)
            Circle().fill(Color(hex: 0xE4572E)).frame(width: g * 0.075)
        }.frame(width: g, height: g)
    }
    private func zeiger(_ b: CGFloat, _ h: CGFloat, _ f: Color) -> some View { Capsule().fill(f).frame(width: b, height: h).offset(y: -h / 2 + b * 0.8) }
}
struct KlappKarte: View {
    let text: String, T: CGFloat, b: CGFloat, l: Look
    @State private var alt = ""; @State private var dreh = 0.0
    var body: some View {
        let hell = l.kachel == 2, f = hell ? Color(hex: 0xF7F8FA) : l.kachel == 3 ? l.b : Color(hex: 0x1A1D23), vor = alt.isEmpty ? text : alt
        ZStack {
            haelfte(text, oben: true, f); haelfte(vor, oben: false, f)
            if dreh > 0, dreh < 90 { haelfte(vor, oben: true, f).rotation3DEffect(.degrees(-dreh), axis: (1, 0, 0), perspective: 0.4) }
            if dreh >= 90 { haelfte(text, oben: false, f).rotation3DEffect(.degrees(180 - dreh), axis: (1, 0, 0), perspective: 0.4) }
            Rectangle().fill(.black.opacity(hell ? 0.12 : 0.55)).frame(height: max(1, T * 0.018))
        }.frame(width: b, height: T).environment(\.colorScheme, hell ? .light : .dark)
            .onAppear { alt = text }
            .onChange(of: text) { _, _ in
                if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion { alt = text; return }
                dreh = 0.01; withAnimation(.easeIn(duration: 0.2)) { dreh = 89.9 } completion: { dreh = 90; withAnimation(.spring(duration: 0.28, bounce: 0.3)) { dreh = 180 } completion: { alt = text; dreh = 0 } }
            }
    }
    private func haelfte(_ s: String, oben: Bool, _ f: Color) -> some View {
        Text(s).zahl(T * 0.66, .bold).frame(width: b, height: T).background(RoundedRectangle(cornerRadius: l.ecke, style: .continuous).fill(LinearGradient(colors: [f, f.opacity(0.92)], startPoint: .top, endPoint: .bottom)))
            .mask(alignment: oben ? .top : .bottom) { Rectangle().frame(height: T / 2) }
    }
}
struct DatumW: View {
    let d: Ding, l: Look; @ObservedObject var t = Takt.s
    var body: some View { let T = l.T
        Kachel(l: l, d: d) { VStack(spacing: -T * 0.05) {
            Text(t.jetzt.formatted(.dateTime.weekday(.abbreviated)).uppercased()).font(.system(size: T * 0.19, weight: .bold)).foregroundStyle(l.kachel == 3 ? AnyShapeStyle(.white.opacity(0.85)) : AnyShapeStyle(Color(hex: 0xE4572E)))
            Text(t.jetzt.formatted(.dateTime.day())).zahl(T * 0.52, .medium)
        } } }
}
struct Freigabe: View { let T: CGFloat, bild: String, text: String
    var body: some View { HStack(spacing: T * 0.12) { Image(systemName: bild).font(.system(size: T * 0.3)); Text(text).font(.system(size: T * 0.19, weight: .medium)).lineLimit(2) }.foregroundStyle(.secondary).padding(.horizontal, T * 0.12) } }
struct TermineW: View {
    let d: Ding, l: Look; @ObservedObject var k = Kal.s; @ObservedObject var t = Takt.s
    var body: some View { let T = l.T, n = k.naechste(t.jetzt, 3)
        Kachel(l: l, d: d) {
            if !k.darfTermine { Freigabe(T: T, bild: "calendar", text: "Klicken für Kalender") }
            else if n.isEmpty { Freigabe(T: T, bild: "checkmark.circle", text: "Keine Termine") }
            else if d.groesse < 3 { let e = n[0]
                HStack(spacing: T * 0.12) { Capsule().fill(Color(nsColor: e.farbe)).frame(width: T * 0.07, height: T * 0.62)
                    VStack(alignment: .leading, spacing: T * 0.01) { Text(e.titel).font(.system(size: T * 0.22, weight: .semibold)).lineLimit(1); Text(lage(e)).font(.system(size: T * 0.19, weight: .medium)).monospacedDigit().foregroundStyle(.secondary).lineLimit(1).contentTransition(.numericText()) }
                    Spacer(minLength: 0) }.padding(.horizontal, T * 0.14)
            } else {
                HStack(spacing: T * 0.18) {
                    VStack(spacing: -T * 0.05) { Text(t.jetzt.formatted(.dateTime.weekday(.abbreviated)).uppercased()).font(.system(size: T * 0.19, weight: .bold)).foregroundStyle(l.kachel == 3 ? .white : Color(hex: 0xE4572E)); Text(t.jetzt.formatted(.dateTime.day())).zahl(T * 0.46, .medium) }.frame(width: T * 0.7)
                    VStack(alignment: .leading, spacing: T * 0.035) { ForEach(n) { e in HStack(spacing: T * 0.09) { Capsule().fill(Color(nsColor: e.farbe)).frame(width: T * 0.055, height: T * 0.2); Text(e.titel).font(.system(size: T * 0.185, weight: .medium)).lineLimit(1); Spacer(minLength: T * 0.05); Text(lage(e)).font(.system(size: T * 0.165, weight: .medium)).monospacedDigit().foregroundStyle(.secondary).fixedSize() } } }
                }.padding(.leading, T * 0.08).padding(.trailing, T * 0.16)
            }
        } }
    private func lage(_ e: Termin) -> String { e.ganztags ? "ganztägig" : e.von <= t.jetzt ? "bis " + e.bis.formatted(date: .omitted, time: .shortened) : inZeit(e.von, t.jetzt) }
}
struct AufgabenW: View {
    let d: Ding, l: Look; @ObservedObject var k = Kal.s
    var body: some View { let T = l.T, o = k.aufgaben.filter { !$0.fertig }, blau = Color(hex: 0x3E8BE8)
        Kachel(l: l, d: d) {
            if !k.darfAufgaben { if d.groesse == 1 { Image(systemName: "checklist").font(.system(size: T * 0.4)).foregroundStyle(.secondary) } else { Freigabe(T: T, bild: "checklist", text: "Klicken für Erinnerungen") } }
            else if d.groesse == 1 { VStack(spacing: -T * 0.03) { Text("\(o.count)").zahl(T * 0.46, .bold).contentTransition(.numericText()); Image(systemName: "checklist").font(.system(size: T * 0.22, weight: .bold)).foregroundStyle(l.kachel == 3 ? .white : blau) } }
            else if o.isEmpty { Freigabe(T: T, bild: "checkmark.circle", text: "Alles erledigt") }
            else { VStack(alignment: .leading, spacing: T * 0.06) { ForEach(o.prefix(2)) { a in HStack(spacing: T * 0.1) { Circle().strokeBorder(l.kachel == 3 ? .white : blau, lineWidth: T * 0.03).frame(width: T * 0.2); Text(a.titel).font(.system(size: T * 0.2, weight: .medium)).lineLimit(1) } } }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, T * 0.15) }
        } }
}
func himmelsfarben(_ c: Int, tag: Bool, daemmer: Bool) -> [Color] {
    if daemmer && c < 3 { return [Color(hex: 0x4A5A9A), Color(hex: 0xC9708A), Color(hex: 0xF2A65A)] }
    if !tag { return c < 3 ? [Color(hex: 0x0E1836), Color(hex: 0x2B3A6E)] : [Color(hex: 0x1A2130), Color(hex: 0x3A4557)] }
    switch c { case 0, 1: return [Color(hex: 0x1F6FC9), Color(hex: 0x62AEEA)]; case 2: return [Color(hex: 0x3878B8), Color(hex: 0x86B1D3)]; case 71...77, 85, 86: return [Color(hex: 0x5F7C99), Color(hex: 0xA3B8CB)]; case 95...99: return [Color(hex: 0x2C2F48), Color(hex: 0x5B5C7C)]; default: return [Color(hex: 0x465B71), Color(hex: 0x7F95A9)] }
}
struct WetterW: View {
    let d: Ding, l: Look; @ObservedObject var w = Wetter.s; @ObservedObject var t = Takt.s
    var body: some View { let T = l.T
        if let x = w.d { let tag = x.current.is_day == 1, h = himmel(x.current.weather_code, tag: tag), s = t.jetzt.timeIntervalSince1970, dm = min(abs(s - x.daily.sunrise[0]), abs(s - x.daily.sunset[0])) < 2400
            Kachel(l: l, d: d, grund: d.stil == 0 ? AnyShapeStyle(LinearGradient(colors: himmelsfarben(x.current.weather_code, tag: tag, daemmer: dm), startPoint: .top, endPoint: .bottom)) : nil) {
                if d.groesse == 1 { VStack(spacing: 0) { bild(h.symbol, T * 0.34); Text("\(Int(x.current.temperature_2m.rounded()))°").zahl(T * 0.32) } }
                else { HStack(spacing: T * 0.12) {
                    bild(h.symbol, T * 0.44).frame(width: T * 0.54)
                    VStack(alignment: .leading, spacing: -T * 0.02) { Text("\(Int(x.current.temperature_2m.rounded()))°").zahl(T * 0.42).contentTransition(.numericText()); Text("\(h.text)").font(.system(size: T * 0.18, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7).opacity(0.85) }
                    Spacer(minLength: 0)
                    if d.groesse == 2 { VStack(alignment: .trailing, spacing: T * 0.04) { Text("↑\(Int(x.daily.temperature_2m_max[0].rounded()))°"); Text("↓\(Int(x.daily.temperature_2m_min[0].rounded()))°").opacity(0.75) }.zahl(T * 0.18, .medium) }
                    else { ForEach(x.naechste(t.jetzt, 4), id: \.self) { i in VStack(spacing: T * 0.02) { Text(Date(timeIntervalSince1970: x.hourly.time[i]).formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)))).font(.system(size: T * 0.15, weight: .medium)).opacity(0.8).fixedSize(); bild(himmel(x.hourly.weather_code[i], tag: x.hourly.is_day[i] == 1).symbol, T * 0.2).frame(height: T * 0.24); Text("\(Int(x.hourly.temperature_2m[i].rounded()))°").zahl(T * 0.18) }.frame(width: T * 0.42) } }
                }.padding(.horizontal, T * 0.14) }
            }
        } else { Kachel(l: l, d: d) { Image(systemName: w.fehler ? "wifi.slash" : "cloud.sun").font(.system(size: T * 0.36)).foregroundStyle(.secondary).symbolEffect(.pulse, isActive: !w.fehler) } }
    }
    private func bild(_ n: String, _ g: CGFloat) -> some View { Group { if d.stil == 1 { Wetterzeichen(n: n) } else { Image(systemName: n).symbolRenderingMode(.multicolor) } }.font(.system(size: g * 0.86)) }
}
struct Cover: View {
    let g: CGFloat, e: CGFloat; @ObservedObject var m = Musik.s
    var body: some View { ZStack { if let b = m.bild { Image(nsImage: b).resizable().interpolation(.high).aspectRatio(contentMode: .fill).transition(.opacity) } else { LinearGradient(colors: [Color(hex: 0xF0647A), Color(hex: 0x9B3FBF)], startPoint: .topLeading, endPoint: .bottomTrailing); Image(systemName: "music.note").font(.system(size: g * 0.42, weight: .semibold)).foregroundStyle(.white) } }.frame(width: g, height: g).clipShape(RoundedRectangle(cornerRadius: e, style: .continuous)) }
}
struct MusikW: View {
    let d: Ding, l: Look; @ObservedObject var m = Musik.s; @ObservedObject var t = Takt.s
    var body: some View { let T = l.T, p = m.dauer > 0 ? m.position(t.jetzt) / m.dauer : 0
        Kachel(l: l, d: d, grund: m.da ? AnyShapeStyle(LinearGradient(colors: [Color(nsColor: m.ton), Color(nsColor: m.ton.blended(withFraction: 0.45, of: .black) ?? m.ton)], startPoint: .topLeading, endPoint: .bottomTrailing)) : nil) {
            if d.groesse == 1 {
                ZStack { Cover(g: T, e: 0); if m.da { VStack { Spacer(); GeometryReader { r in Capsule().fill(.white.opacity(0.35)).overlay(alignment: .leading) { Capsule().fill(.white).frame(width: r.size.width * p) } }.frame(height: T * 0.05).padding(T * 0.11) } } }
            } else { ZStack(alignment: .topLeading) {
                HStack(spacing: T * 0.14) {
                    Cover(g: T * 0.78, e: l.ecke * 0.62).scaleEffect(m.laeuft || !m.da ? 1 : 0.9).animation(.spring(duration: 0.4, bounce: 0.3), value: m.laeuft)
                    VStack(alignment: .leading, spacing: T * 0.02) {
                        Text(m.da ? m.titel : "Musik").font(.system(size: T * 0.22, weight: .semibold)).lineLimit(1)
                        Text(m.da ? m.wer : "Nichts läuft").font(.system(size: T * 0.18, weight: .medium)).lineLimit(1).opacity(0.72)
                        if d.groesse == 3, m.da { GeometryReader { r in Capsule().fill(.primary.opacity(0.2)).overlay(alignment: .leading) { Capsule().fill(.primary).frame(width: max(r.size.height, r.size.width * p)).animation(.linear(duration: 1), value: p) } }.frame(height: T * 0.06).padding(.top, T * 0.06) }
                    }.frame(width: d.breite * T - T * (d.groesse == 3 ? 2.62 : 1.76), alignment: .leading)
                }.padding(.leading, T * 0.11).frame(height: T)
                ZonenKnopf(d: d, id: "zurueck", bild: "backward.fill", T: T); ZonenKnopf(d: d, id: "spiel", bild: m.laeuft ? "pause.fill" : "play.fill", T: T); ZonenKnopf(d: d, id: "weiter", bild: "forward.fill", T: T)
            } }
        } }
}
func systemFarbe(_ a: Art) -> Color { switch a { case .cpu: Color(hex: 0x25B4C8); case .ram: Color(hex: 0xF08A34); case .netz: Color(hex: 0x4E8DF5); case .speicher: Color(hex: 0xA57BE8); default: Color(hex: 0x3FB968) } }
struct SystemW: View {
    let d: Ding, l: Look; @ObservedObject var s = System.s
    var body: some View { let T = l.T, f = l.kachel == 3 ? Color.white : (d.art == .akku && s.akku < 0.2 && !s.laedt ? Color(hex: 0xE4572E) : systemFarbe(d.art))
        Kachel(l: l, d: d) {
            if d.art == .netz { netz(T) }
            else if d.groesse == 1 { ZStack { Ring(wert: wert, farbe: f, dicke: T * 0.085); VStack(spacing: T * 0.01) { Image(systemName: bild).font(.system(size: T * 0.17, weight: .semibold)).foregroundStyle(f); Text(kurz).zahl(T * (kurz.count > 3 ? 0.18 : 0.23), .bold) } }.padding(T * 0.08) }
            else if d.art == .cpu || d.art == .ram { ZStack(alignment: .top) {
                let v = d.art == .cpu ? s.vCpu : s.vRam
                VStack(spacing: 0) { Spacer(); ZStack { Kurve(w: v, max: 1, zu: true).fill(LinearGradient(colors: [f.opacity(0.42), f.opacity(0.03)], startPoint: .top, endPoint: .bottom)); Kurve(w: v, max: 1, zu: false).stroke(f, style: StrokeStyle(lineWidth: max(1.2, T * 0.032), lineCap: .round)) }.frame(height: T * 0.55) }
                kopf(T, f)
            } }
            else { VStack(alignment: .leading, spacing: T * 0.1) { kopf(T, f).padding(.top, -T * 0.02); GeometryReader { r in Capsule().fill(f.opacity(0.2)).overlay(alignment: .leading) { Capsule().fill(f).frame(width: max(r.size.height, r.size.width * wert)) } }.frame(height: T * 0.1).padding(.horizontal, T * 0.15); Text(zusatz).font(.system(size: T * 0.16, weight: .medium)).foregroundStyle(.secondary).lineLimit(1).padding(.horizontal, T * 0.15) } }
        } }
    private func kopf(_ T: CGFloat, _ f: Color) -> some View { HStack(spacing: T * 0.08) { Image(systemName: bild).font(.system(size: T * 0.19, weight: .semibold)).foregroundStyle(f); Text(d.art == .cpu ? "CPU" : d.art == .ram ? "RAM" : d.art == .akku ? "Akku" : "Frei").font(.system(size: T * 0.19, weight: .medium)).foregroundStyle(.secondary); Spacer(); Text(d.art == .speicher ? giga(s.frei) : kurz).zahl(T * 0.22, .bold) }.padding(.horizontal, T * 0.15).padding(.top, d.art == .cpu || d.art == .ram ? T * 0.12 : 0) }
    private var wert: Double { switch d.art { case .cpu: s.cpu; case .ram: s.ram; case .speicher: 1 - Double(s.frei) / Double(s.ganz); default: s.akku } }
    private var bild: String { switch d.art { case .cpu: "cpu"; case .ram: "memorychip"; case .speicher: "internaldrive"; default: s.laedt ? "bolt.fill" : "battery.75percent" } }
    private var kurz: String { d.art == .speicher ? giga(s.frei) : "\(Int((wert * 100).rounded()))%" }
    private var zusatz: String { d.art == .speicher ? "von \(giga(s.ganz))" : !s.hatAkku ? "Kein Akku" : s.rest.map { (s.laedt ? "voll in " : "noch ") + uhrzeit($0) + " Std" } ?? (s.laedt ? "Am Netzteil" : "Akkubetrieb") }
    @ViewBuilder private func netz(_ T: CGFloat) -> some View { let a = l.kachel == 3 ? Color.white : systemFarbe(.netz), b = l.kachel == 3 ? Color.white.opacity(0.6) : Color(hex: 0x25B4C8)
        if d.groesse == 1 { VStack(alignment: .leading, spacing: T * 0.07) { zeile("arrow.down", s.rein, a, T); zeile("arrow.up", s.raus, b, T) }.minimumScaleFactor(0.6).padding(.horizontal, T * 0.09) }
        else { ZStack(alignment: .top) { let m = max(20000, (s.vRein + s.vRaus).max() ?? 1)
            VStack(spacing: 0) { Spacer(); ZStack { Kurve(w: s.vRein, max: m, zu: true).fill(LinearGradient(colors: [a.opacity(0.35), a.opacity(0.02)], startPoint: .top, endPoint: .bottom)); Kurve(w: s.vRein, max: m, zu: false).stroke(a, lineWidth: max(1.2, T * 0.032)); Kurve(w: s.vRaus, max: m, zu: false).stroke(b, lineWidth: max(1.2, T * 0.032)) }.frame(height: T * 0.5).padding(.bottom, T * 0.05) }
            HStack { zeile("arrow.down", s.rein, a, T); Spacer(); zeile("arrow.up", s.raus, b, T) }.padding(.horizontal, T * 0.14).padding(.top, T * 0.13) } }
    }
    private func zeile(_ p: String, _ w: Double, _ f: Color, _ T: CGFloat) -> some View { HStack(spacing: T * 0.04) { Image(systemName: p).font(.system(size: T * 0.14, weight: .heavy)).foregroundStyle(f); Text(tempoKurz(w)).zahl(T * 0.17, .semibold).fixedSize() } }
}
struct FokusW: View {
    let d: Ding, l: Look; @ObservedObject var f = Fokus.s; @ObservedObject var t = Takt.s
    var body: some View { let T = l.T, c = l.kachel == 3 ? Color.white : f.pause ? Color(hex: 0x3FB968) : Color(hex: 0xF0803C), u = f.uebrig(t.jetzt)
        Kachel(l: l, d: d) {
            if d.groesse == 1 { ZStack { Ring(wert: f.anteil(t.jetzt), farbe: c, dicke: T * 0.085); VStack(spacing: 0) { Image(systemName: f.pause ? "cup.and.saucer.fill" : "timer").font(.system(size: T * 0.17, weight: .bold)).foregroundStyle(c); Text(u >= 60 ? "\(Int(ceil(u / 60)))" : "\(Int(ceil(u)))s").zahl(T * 0.27, .bold).contentTransition(.numericText(countsDown: true)) } }.padding(T * 0.08) }
            else { ZStack(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: T * 0.01) { Text(dauer(u)).zahl(T * 0.42, .semibold).foregroundStyle(f.laeuft ? c : .primary).contentTransition(.numericText(countsDown: true)); HStack(spacing: T * 0.06) { Text(f.pause ? "Pause" : "Fokus").font(.system(size: T * 0.18, weight: .medium)).foregroundStyle(.secondary); ForEach(0..<4) { i in Circle().fill(i < (f.runden % 4 == 0 && f.runden > 0 && f.pause ? 4 : f.runden % 4) ? c : .primary.opacity(0.2)).frame(width: T * 0.075) } } }.frame(height: T).padding(.leading, T * 0.16)
                ZonenKnopf(d: d, id: "spiel", bild: f.laeuft ? "pause.fill" : "play.fill", T: T, farbe: l.kachel == 3 ? nil : c)
            } }
        } }
}
struct StundeW: View {
    let d: Ding, l: Look; @ObservedObject var t = Takt.s; @ObservedObject var s = Speicher.s
    var body: some View { let T = l.T, x = StundenLage(s.e.stunden, t.jetzt), c = l.kachel == 3 ? Color.white : x.jetzt?.name.contains("Pause") == true ? Color(hex: 0x3FB968) : Color(hex: 0x4E8DF5)
        Kachel(l: l, d: d) {
            if d.groesse == 1 { ZStack { Ring(wert: x.anteil, farbe: c, dicke: T * 0.085); if x.jetzt != nil { VStack(spacing: -T * 0.04) { Text("\(x.rest)").zahl(T * 0.33, .bold).contentTransition(.numericText(countsDown: true)); Text("Min").font(.system(size: T * 0.14, weight: .semibold)).foregroundStyle(.secondary) } } else { Image(systemName: "graduationcap.fill").font(.system(size: T * 0.3)).foregroundStyle(c) } }.padding(T * 0.08) }
            else { VStack(alignment: .leading, spacing: T * 0.06) {
                HStack(alignment: .firstTextBaseline) { Text(x.jetzt?.name ?? (x.naechste == nil ? "Schulfrei" : "Gleich")).font(.system(size: T * 0.23, weight: .semibold)).lineLimit(1); Spacer(minLength: 2); if x.jetzt != nil { Text("\(x.rest) Min").zahl(T * 0.21, .bold).foregroundStyle(c).contentTransition(.numericText(countsDown: true)) } }
                if x.jetzt != nil { GeometryReader { r in Capsule().fill(c.opacity(0.2)).overlay(alignment: .leading) { Capsule().fill(c).frame(width: max(r.size.height, r.size.width * x.anteil)) } }.frame(height: T * 0.09) }
                Text(x.naechste.map { x.jetzt == nil ? "\($0.name) um \(uhrzeit($0.von))" : "Danach \($0.name)" } ?? (x.jetzt == nil ? "Heute nichts mehr" : "Danach Schluss")).font(.system(size: T * 0.165, weight: .medium)).foregroundStyle(.secondary).lineLimit(1)
            }.padding(.horizontal, T * 0.16) }
        } }
}
func tageBis(_ z: Date?, _ jetzt: Date) -> Int { let k = Calendar.current; return z.map { k.dateComponents([.day], from: k.startOfDay(for: jetzt), to: k.startOfDay(for: $0)).day ?? 0 } ?? 0 }
struct CountdownW: View {
    let d: Ding, l: Look; @ObservedObject var t = Takt.s
    var body: some View { let T = l.T, n = tageBis(d.datum, t.jetzt)
        Kachel(l: l, d: d) {
            if d.datum == nil { Image(systemName: "calendar.badge.plus").font(.system(size: T * 0.36)).foregroundStyle(.secondary) }
            else if d.groesse == 1 { VStack(spacing: -T * 0.04) { Text("\(abs(n))").zahl(T * (abs(n) > 99 ? 0.38 : 0.48), .bold); Text(n == 0 ? "Heute" : n < 0 ? "seither" : n == 1 ? "Tag" : "Tage").font(.system(size: T * 0.16, weight: .semibold)).foregroundStyle(.secondary) } }
            else { HStack(spacing: T * 0.14) { Text("\(abs(n))").zahl(T * 0.52, .bold).foregroundStyle(l.kachel == 3 ? .white : Color(hex: 0xA57BE8)); VStack(alignment: .leading, spacing: 0) { Text(d.name ?? "Countdown").font(.system(size: T * 0.21, weight: .semibold)).lineLimit(1); Text(n == 0 ? "ist heute" : n < 0 ? "Tage her" : n == 1 ? "Tag noch" : "Tage noch").font(.system(size: T * 0.17, weight: .medium)).foregroundStyle(.secondary) }; Spacer(minLength: 0) }.padding(.horizontal, T * 0.15) }
        } }
}
struct KlangW: View {
    let d: Ding, l: Look; @ObservedObject var k = Klang.s
    var body: some View { let T = l.T, x = KLAENGE[k.art], c = Color(hex: x.farbe)
        Kachel(l: l, d: d, grund: k.laeuft ? AnyShapeStyle(LinearGradient(colors: [c, c.mix(schwarz: 0.45)], startPoint: .top, endPoint: .bottom)) : nil) {
            if d.groesse == 1 { Image(systemName: x.symbol).font(.system(size: T * 0.38, weight: .semibold)).foregroundStyle(k.laeuft ? .white : c).symbolEffect(.variableColor.iterative, isActive: k.laeuft) }
            else { ZStack(alignment: .topLeading) {
                HStack(spacing: T * 0.12) { Image(systemName: x.symbol).font(.system(size: T * 0.28, weight: .semibold)).foregroundStyle(k.laeuft ? .white : c).frame(width: T * 0.4); Text(x.name).font(.system(size: T * 0.2, weight: .semibold)).lineLimit(2).frame(width: T * 0.88, alignment: .leading).minimumScaleFactor(0.75) }.padding(.leading, T * 0.12).frame(height: T)
                ZonenKnopf(d: d, id: "spiel", bild: k.laeuft ? "pause.fill" : "play.fill", T: T)
            } }
        } }
}
extension Color { func mix(schwarz f: Double) -> Color { Color(nsColor: NSColor(self).usingColorSpace(.sRGB)?.blended(withFraction: f, of: .black) ?? .black) } }
struct BildW: View {
    let d: Ding, l: Look
    var body: some View { Kachel(l: l, d: d) { if let p = d.pfad { BewegtesBild(pfad: p) } else { Image(systemName: "photo.badge.plus").font(.system(size: l.T * 0.36)).foregroundStyle(.secondary) } } }
}
struct BewegtesBild: NSViewRepresentable {
    let pfad: String
    final class V: NSView { override var isFlipped: Bool { true } }
    func makeNSView(context: Context) -> V { let v = V(); v.wantsLayer = true; v.layer?.contentsGravity = .resizeAspectFill; v.layer?.masksToBounds = true; return v }
    func updateNSView(_ v: V, context: Context) {
        guard v.identifier?.rawValue != pfad else { return }; v.identifier = .init(pfad); v.layer?.removeAllAnimations()
        guard let q = CGImageSourceCreateWithURL(URL(fileURLWithPath: pfad) as CFURL, nil) else { return }
        let n = min(CGImageSourceGetCount(q), 300), o = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 400, kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary
        let b = (0..<n).compactMap { CGImageSourceCreateThumbnailAtIndex(q, $0, o) }; v.layer?.contents = b.first; guard b.count > 1 else { return }
        let z = (0..<n).map { i -> Double in let g = (CGImageSourceCopyPropertiesAtIndex(q, i, nil) as? [CFString: Any])?[kCGImagePropertyGIFDictionary] as? [CFString: Any]; return max(0.02, g?[kCGImagePropertyGIFUnclampedDelayTime] as? Double ?? 0.1) }
        let sum = z.reduce(0, +), a = CAKeyframeAnimation(keyPath: "contents"); var k = [0.0]; for x in z { k.append(k.last! + x / sum) }
        a.values = b; a.keyTimes = k.map { NSNumber(value: min(1, $0)) }; if b.count != n { return }; a.calculationMode = .discrete; a.duration = sum; a.repeatCount = .infinity; a.isRemovedOnCompletion = false; v.layer?.add(a, forKey: "gif")
    }
}
struct RaumwahlW: View {
    let l: Look, b: CGFloat; @ObservedObject var s = Speicher.s; @Environment(\.raumId) var raum
    var body: some View { VStack(spacing: l.T * 0.09) { ForEach(s.e.raeume) { r in Capsule().fill(.primary.opacity(r.id == raum ? 0.85 : 0.28)).frame(width: l.T * 0.095, height: r.id == raum ? l.T * 0.24 : l.T * 0.095) } }.animation(.spring(duration: 0.35, bounce: 0.3), value: raum).modifier(Schema(s: Look.schema(l.grund))) }
}
private struct RaumKey: EnvironmentKey { static let defaultValue = "" }
extension EnvironmentValues { var raumId: String { get { self[RaumKey.self] } set { self[RaumKey.self] = newValue } } }

// MARK: Symbole, die als Bild gezeichnet werden
struct OrdnerBild: View {
    let vorschau: [NSImage], symbol: String, a: Color, b: Color
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 13, style: .continuous).fill(LinearGradient(colors: [b, b.mix(schwarz: 0.25)], startPoint: .top, endPoint: .bottom)).frame(width: 54, height: 46).offset(y: 1)
            ForEach(Array(vorschau.prefix(3).enumerated().reversed()), id: \.offset) { i, n in Image(nsImage: n).resizable().aspectRatio(contentMode: .fit).frame(width: 30, height: 30).shadow(color: .black.opacity(0.25), radius: 1.5, y: 1).rotationEffect(.degrees([0, -11, 11][i])).offset(x: [0, -10, 10][i], y: -11) }
            if vorschau.isEmpty { ForEach(0..<2) { i in RoundedRectangle(cornerRadius: 4).fill(.white.opacity(i == 0 ? 0.6 : 0.95)).frame(width: 36, height: 28).shadow(color: .black.opacity(0.3), radius: 1, y: 0.5).rotationEffect(.degrees(i == 0 ? -5 : 3)).offset(y: -10) } }
            UnevenRoundedRectangle(topLeadingRadius: 8, bottomLeadingRadius: 13, bottomTrailingRadius: 13, topTrailingRadius: 8, style: .continuous).fill(LinearGradient(colors: [a.opacity(0.97), a.mix(schwarz: 0.14)], startPoint: .top, endPoint: .bottom)).overlay { UnevenRoundedRectangle(topLeadingRadius: 8, bottomLeadingRadius: 13, bottomTrailingRadius: 13, topTrailingRadius: 8, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 0.7) }.frame(width: 58, height: 32).offset(y: 11)
            Image(systemName: symbol).font(.system(size: 15, weight: .bold)).foregroundStyle(.white.opacity(0.95)).offset(y: 11)
        }.frame(width: 64, height: 64)
    }
}
struct Eimer: Shape { func path(in r: CGRect) -> Path { var p = Path(); let e = r.width * 0.13; p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX - e, y: r.maxY - 6)); p.addQuadCurve(to: CGPoint(x: r.maxX - e - 7, y: r.maxY), control: CGPoint(x: r.maxX - e - 0.7, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX + e + 7, y: r.maxY)); p.addQuadCurve(to: CGPoint(x: r.minX + e, y: r.maxY - 6), control: CGPoint(x: r.minX + e + 0.7, y: r.maxY)); p.closeSubpath(); return p } }
struct PapierkorbBild: View {
    let voll: Bool
    var body: some View {
        ZStack {
            Ellipse().fill(Color(hex: 0x767E89)).frame(width: 46, height: 12).offset(y: -19)
            Ellipse().fill(Color(hex: 0x3A404A)).frame(width: 40, height: 8.5).offset(y: -19)
            if voll { ForEach(0..<4) { i in Image(systemName: ["doc.fill", "newspaper.fill", "photo.fill", "doc.text.fill"][i]).font(.system(size: 15)).foregroundStyle(Color.white, Color(hex: 0xBFD3EA)).shadow(color: .black.opacity(0.3), radius: 1).rotationEffect(.degrees([-24, 12, -6, 30][i])).offset(x: [-12, -2, 7, 14][i], y: [-24, -27, -24, -22][i]) } }
            Eimer().fill(LinearGradient(colors: [Color(hex: 0xC9D0D9, 0.93), Color(hex: 0x8D96A3, 0.95), Color(hex: 0xB6BEC9, 0.93)], startPoint: .leading, endPoint: .trailing)).frame(width: 46, height: 44).offset(y: 5)
            HStack(spacing: 6.5) { ForEach(0..<4) { i in Capsule().fill(.white.opacity(0.4)).frame(width: 1.8, height: 31).rotationEffect(.degrees([-4.5, -1.5, 1.5, 4.5][i])) } }.offset(y: 5)
            Ellipse().trim(from: 0, to: 0.5).stroke(Color(hex: 0xEDF0F4), lineWidth: 2.4).frame(width: 46, height: 12).offset(y: -19)
        }.frame(width: 64, height: 64)
    }
}
/// Wie in Apples Dock zeigt das Kalendersymbol den heutigen Tag.
struct KalenderBild: View { let t = Date()
    var body: some View { RoundedRectangle(cornerRadius: 13, style: .continuous).fill(LinearGradient(colors: [.white, Color(hex: 0xF0F1F3)], startPoint: .top, endPoint: .bottom)).overlay { RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(.black.opacity(0.08), lineWidth: 0.5) }.overlay { VStack(spacing: -4) { Text(t.formatted(.dateTime.weekday(.abbreviated))).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(hex: 0xF0382E)); Text(t.formatted(.dateTime.day())).font(.system(size: 31, weight: .regular)).foregroundStyle(Color(hex: 0x1C1D20)) } }.frame(width: 52, height: 52).shadow(color: .black.opacity(0.22), radius: 1.2, y: 0.8).frame(width: 64, height: 64) } }
struct PaketBild: View { let symbol: String, a: Color, b: Color
    var body: some View { RoundedRectangle(cornerRadius: 14.5, style: .continuous).fill(LinearGradient(colors: [a, b], startPoint: .top, endPoint: .bottom)).overlay { RoundedRectangle(cornerRadius: 14.5, style: .continuous).strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom), lineWidth: 0.8) }.overlay { Image(systemName: symbol).font(.system(size: 26, weight: .semibold)).foregroundStyle(.white).shadow(color: .black.opacity(0.2), radius: 1, y: 1) }.frame(width: 56, height: 56).frame(width: 64, height: 64) } }
struct GruppeBild: View { let bilder: [NSImage], mehr: Int
    var body: some View { RoundedRectangle(cornerRadius: 14.5, style: .continuous).fill(Color(nsColor: .gray).opacity(0.32)).overlay { RoundedRectangle(cornerRadius: 14.5, style: .continuous).strokeBorder(.white.opacity(0.25), lineWidth: 0.7) }.overlay { LazyVGrid(columns: [GridItem(.fixed(22), spacing: 3), GridItem(.fixed(22), spacing: 3)], spacing: 3) { ForEach(bilder.prefix(4).indices, id: \.self) { i in Image(nsImage: bilder[i]).resizable().frame(width: 23, height: 23) } } }.frame(width: 56, height: 56).frame(width: 64, height: 64) } }
struct ZaehlerBild: View { let text: String; var body: some View { Text(text).font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(.white).padding(.horizontal, 6).frame(minWidth: 21, minHeight: 21).background(Capsule().fill(Color(hex: 0xE5372C))) } }
struct MinusBild: View { var body: some View { Image(systemName: "minus").font(.system(size: 10, weight: .heavy)).foregroundStyle(.white).frame(width: 20, height: 20).background(Circle().fill(Color(hex: 0x3A3F48))).overlay(Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1)) } }
