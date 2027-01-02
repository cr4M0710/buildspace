// Klassentresor – Tabelle zum schnellen Eintippen: Enter oder Pfeil = nächste Zeile, Tab = nächste Spalte.
import AppKit
import SwiftUI

struct RSpalte: Identifiable { let id: String; let titel: String; let unter: String; var farbe = F.leise }
private struct VersatzKey: PreferenceKey { static var defaultValue: CGFloat = 0; static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() } }

struct Raster<KR: View, R: View>: View {
    @EnvironmentObject var l: Lager
    let schueler: [Schueler]; let spalten: [RSpalte]; var zb: CGFloat = 104; let rb: CGFloat
    let wert: (String, String) -> String; let farbe: (String, String) -> Color?; let setze: (String, String, String) -> Bool
    var spalteAuf: ((String) -> Void)?; var nameAuf: ((String) -> Void)?
    @ViewBuilder let kopfRechts: () -> KR; @ViewBuilder let rechts: (Schueler) -> R
    @State private var aktiv: (s: String, c: String)?; @State private var text = ""; @State private var w: CGFloat = 0; @State private var x: CGFloat = 0; @State private var mon: Any?; @FocusState private var fokus: Bool
    private let zh: CGFloat = 38, nb: CGFloat = 196
    var body: some View { VStack(spacing: 0) {
        HStack(spacing: 0) { Text("Name").font(.system(size: 12.5, weight: .semibold)).foregroundStyle(F.leise).padding(.leading, 16).frame(width: nb, alignment: .leading)
            Color.clear.frame(maxWidth: .infinity).overlay(alignment: .leading) { HStack(spacing: 0) { ForEach(spalten) { c in kopf(c) } }.offset(x: x).fixedSize() }.clipped(); kopfRechts().frame(width: rb) }.frame(height: 56).background(F.flach)
        Rectangle().fill(F.linie).frame(height: 1)
        ScrollViewReader { roll in ScrollView(.vertical, showsIndicators: false) { HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) { ForEach(schueler) { s in Button { nameAuf?(s.id) } label: { HStack(spacing: 9) { Text("\(s.nr)").font(.system(size: 11).monospacedDigit()).foregroundStyle(F.leise).frame(width: 18, alignment: .trailing); Text(l.name(s)).font(.system(size: 13.5, weight: .medium)).foregroundStyle(F.tinte).lineLimit(1); Spacer(minLength: 0) }.padding(.leading, 12).frame(width: nb, height: zh).background(zeile(s.id)).contentShape(Rectangle()) }.buttonStyle(.plain).id(s.id); strich } }.frame(width: nb)
            ScrollView(.horizontal) { VStack(alignment: .leading, spacing: 0) { ForEach(schueler) { s in HStack(spacing: 0) { ForEach(spalten) { c in zelle(s, c) } }.background(zeile(s.id)); strich } }.background(GeometryReader { g in Color.clear.preference(key: VersatzKey.self, value: g.frame(in: .named("quer")).minX) }) }.coordinateSpace(name: "quer").onPreferenceChange(VersatzKey.self) { v in MainActor.assumeIsolated { x = v } }.frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 0) { ForEach(schueler) { s in rechts(s).frame(width: rb, height: zh).background(zeile(s.id)); strich } }.frame(width: rb)
        } }.onChange(of: aktiv?.s) { _, n in if let n { roll.scrollTo(n) } } } }
        .background(F.karte).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)).overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(F.linie, lineWidth: 1))
        .onAppear { mon = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in guard aktiv != nil else { return e }; switch e.keyCode { case 48: weiter(0, e.modifierFlags.contains(.shift) ? -1 : 1); case 125: weiter(1, 0); case 126: weiter(-1, 0); case 53: aktiv = nil; default: return e }; return nil } }
        .onDisappear { _ = ablegen(); if let mon { NSEvent.removeMonitor(mon) } }.onReceive(NotificationCenter.default.publisher(for: .vorSperre)) { _ in _ = ablegen() } }
    private var strich: some View { Rectangle().fill(F.linie.opacity(0.7)).frame(height: 1) }
    private func zeile(_ s: String) -> Color { aktiv?.s == s ? F.blau.opacity(0.07) : .clear }
    private func kopf(_ c: RSpalte) -> some View { Button { spalteAuf?(c.id) } label: { VStack(spacing: 3) { Text(c.titel).font(.system(size: 12, weight: .semibold)).foregroundStyle(F.tinte).lineLimit(2).multilineTextAlignment(.center); Text(c.unter).font(.system(size: 11)).foregroundStyle(c.farbe).lineLimit(1) }.padding(.horizontal, 5).frame(width: zb, height: 56).contentShape(Rectangle()) }.buttonStyle(.plain).help(c.titel) }
    @ViewBuilder private func zelle(_ s: Schueler, _ c: RSpalte) -> some View {
        if let a = aktiv, a.s == s.id, a.c == c.id { TextField("", text: $text).textFieldStyle(.plain).multilineTextAlignment(.center).font(.system(size: 14, weight: .semibold).monospacedDigit()).foregroundStyle(F.tinte).focused($fokus).onSubmit { weiter(1, 0) }.frame(width: zb - 14, height: 28).background(RoundedRectangle(cornerRadius: 7).fill(F.karte)).overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(F.blau, lineWidth: 2)).modifier(Wackeln(animatableData: w)).frame(width: zb, height: zh).onAppear { DispatchQueue.main.async { fokus = true } } }
        else { let v = wert(s.id, c.id), f = farbe(s.id, c.id); Button { if ablegen() { los(s.id, c.id) } } label: { Group { if v.isEmpty { Text("–").foregroundStyle(F.leise.opacity(0.6)) } else if let f { Text(v).fontWeight(.semibold).foregroundStyle(f).padding(.horizontal, 9).padding(.vertical, 3).background(Capsule().fill(f.opacity(0.12))) } else { Text(v).foregroundStyle(F.tinte) } }.font(.system(size: 13.5).monospacedDigit()).frame(width: zb, height: zh).contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityLabel("\(l.name(s)), \(c.titel): \(v.isEmpty ? "leer" : v)") }
    }
    private func los(_ s: String, _ c: String) { text = wert(s, c); aktiv = (s, c); fokus = false; DispatchQueue.main.async { fokus = true } }
    private func ablegen() -> Bool { guard let a = aktiv else { return true }; if text == wert(a.s, a.c) || setze(a.s, a.c, text) { aktiv = nil; return true }; withAnimation(ruhig ? nil : .linear(duration: 0.35)) { w += 1 }; NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now); return false }
    private func weiter(_ ds: Int, _ dc: Int) { guard let a = aktiv, let i = schueler.firstIndex(where: { $0.id == a.s }), let j = spalten.firstIndex(where: { $0.id == a.c }), ablegen() else { return }; var ni = i + ds, nj = j + dc; if nj >= spalten.count { nj = 0; ni += 1 }; if nj < 0 { nj = spalten.count - 1; ni -= 1 }; if schueler.indices.contains(ni) { los(schueler[ni].id, spalten[nj].id) } }
}
