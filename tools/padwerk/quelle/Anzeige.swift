// Padwerk – kleine Anzeige auf dem Bildschirm (Regler, Taste, Form oder ganzes Pad).
import AppKit
import SwiftUI

final class AnzeigeStand: ObservableObject {
    @Published var titel = ""
    @Published var symbol = "circle"
    @Published var fuellung: Double?
    @Published var richtung = 0
    @Published var gedimmt = false
    @Published var linie: [Punkt] = []
    @Published var zone: Zone?
    @Published var belegung: Belegung?
    @Published var finger: Punkt?
    @Published var ganzesPad = false
}

let padBlau = Color(red: 0.29, green: 0.58, blue: 0.93)

private struct Schild: View {
    @ObservedObject var s: AnzeigeStand
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                if s.linie.count > 1 { LinienBild(punkte: s.linie).stroke(padBlau, style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round)) }
                else { Image(systemName: s.symbol).font(.system(size: 21, weight: .semibold)).foregroundStyle(s.gedimmt ? .secondary : .primary) }
            }.frame(width: 38, height: 34)
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(s.titel).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                    Spacer(minLength: 0)
                    if let f = s.fuellung { Text("\(Int((f * 100).rounded())) %").font(.system(size: 13, weight: .medium)).monospacedDigit().foregroundStyle(.secondary) }
                    else if s.richtung != 0 { Image(systemName: s.richtung > 0 ? "plus" : "minus").font(.system(size: 12, weight: .bold)).foregroundStyle(padBlau) }
                }
                if let f = s.fuellung {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.primary.opacity(0.14))
                            Capsule().fill(padBlau).frame(width: max(6, g.size.width * f))
                        }
                    }.frame(height: 6)
                }
            }
        }
        .padding(.horizontal, 18).frame(width: 268, height: 64)
    }
}

private struct LinienBild: Shape {
    let punkte: [Punkt]
    func path(in r: CGRect) -> Path {
        let xs = punkte.map(\.x), ys = punkte.map(\.y)
        guard let x0 = xs.min(), let x1 = xs.max(), let y0 = ys.min(), let y1 = ys.max() else { return Path() }
        let m = min(r.width / max(x1 - x0, 0.05), r.height / max(y1 - y0, 0.05)) * 0.86
        var p = Path()
        p.addLines(punkte.map { CGPoint(x: r.midX + ($0.x - (x0 + x1) / 2) * m, y: r.midY + ($0.y - (y0 + y1) / 2) * m) })
        return p
    }
}

private struct PadBild: View {
    @ObservedObject var s: AnzeigeStand
    let b: Belegung
    private let g = CGSize(width: 384, height: 248)

    var body: some View {
        ZStack(alignment: .topLeading) {
            if b.obenAn {
                let summe = b.tasten.reduce(0) { $0 + $1.breite }
                ForEach(b.tasten.indices, id: \.self) { i in
                    let x = b.tasten[..<i].reduce(0) { $0 + $1.breite } / summe
                    feld(x, 0, b.tasten[i].breite / summe, b.obenHoehe, b.tasten[i].aktion.symbol, s.zone == .oben(i))
                }
            }
            let y0 = b.obenAn ? b.obenHoehe : 0
            if b.links.an { feld(0, y0, b.links.breite, 1 - y0, b.links.symbol, s.zone == .links, s.zone == .links ? s.fuellung : nil) }
            if b.rechts.an { feld(1 - b.rechts.breite, y0, b.rechts.breite, 1 - y0, b.rechts.symbol, s.zone == .rechts, s.zone == .rechts ? s.fuellung : nil) }
            let m = b.mittelfeld
            if b.unten.an { feld(m.0, 1 - b.unten.breite, m.2 - m.0, b.unten.breite, b.unten.symbol, s.zone == .unten) }
            if b.mitte == "raster" {
                let bw = (m.2 - m.0) / Double(b.spalten), bh = (m.3 - m.1) / Double(b.zeilen)
                ForEach(0..<(b.zeilen * b.spalten), id: \.self) { i in
                    feld(m.0 + Double(i % b.spalten) * bw, m.1 + Double(i / b.spalten) * bh, bw, bh,
                         b.raster.indices.contains(i) ? b.raster[i].symbol : "circle.dashed", s.zone == .raster(i))
                }
            } else {
                feld(m.0, m.1, m.2 - m.0, m.3 - m.1, b.mitte == "zeichnen" && s.linie.count < 2 ? "scribble.variable" : "", false)
            }
            if s.linie.count > 1 {
                Path { p in p.addLines(s.linie.map { CGPoint(x: $0.x / 1.55 * g.width, y: $0.y * g.height) }) }
                    .stroke(padBlau, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
            if let f = s.finger {
                Circle().fill(padBlau.opacity(0.35)).overlay(Circle().stroke(padBlau, lineWidth: 2))
                    .frame(width: 30, height: 30).offset(x: f.x * g.width - 15, y: f.y * g.height - 15)
            }
        }
        .frame(width: g.width, height: g.height, alignment: .topLeading)
        .overlay(alignment: .bottom) {
            if !s.titel.isEmpty {
                Text(s.titel).font(.system(size: 13, weight: .semibold)).padding(.horizontal, 14).padding(.vertical, 7)
                    .background(.thickMaterial, in: Capsule()).padding(.bottom, 12)
            }
        }
        .padding(12)
    }

    private func feld(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ symbol: String, _ aktiv: Bool, _ voll: Double? = nil) -> some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(aktiv && voll == nil ? AnyShapeStyle(padBlau) : AnyShapeStyle(.primary.opacity(0.08)))
            if let voll { RoundedRectangle(cornerRadius: 10, style: .continuous).fill(padBlau).frame(height: max(8, (h * g.height - 5) * voll)) }
            if !symbol.isEmpty {
                Image(systemName: symbol).font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(aktiv ? Color.white : Color.primary.opacity(0.75)).frame(maxHeight: .infinity)
            }
        }
        .frame(width: max(4, w * g.width - 5), height: max(4, h * g.height - 5))
        .offset(x: x * g.width + 2.5, y: y * g.height + 2.5)
    }
}

struct AnzeigeBild: View {
    @ObservedObject var s: AnzeigeStand
    var body: some View {
        Group {
            if s.ganzesPad, let b = s.belegung { PadBild(s: s, b: b) } else { Schild(s: s) }
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.primary.opacity(0.12)))
        .padding(16)
    }
}

final class Anzeige {
    let stand = AnzeigeStand()
    private let feld: NSPanel
    private var ausblenden: DispatchWorkItem?
    var ort = "unten"

    init() {
        feld = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        feld.isOpaque = false
        feld.backgroundColor = .clear
        feld.hasShadow = false
        feld.level = .statusBar
        feld.ignoresMouseEvents = true
        feld.hidesOnDeactivate = false
        feld.isReleasedWhenClosed = false
        feld.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let h = NSHostingView(rootView: AnzeigeBild(s: stand))
        h.sizingOptions = []
        feld.contentView = h
        feld.alphaValue = 0
    }

    func zeigen() {
        ausblenden?.cancel()
        let g = stand.ganzesPad && stand.belegung != nil ? CGSize(width: 440, height: 304) : CGSize(width: 300, height: 96)
        if feld.alphaValue < 1 || feld.frame.size != g { platzieren(g) }
        feld.alphaValue = 1
        feld.orderFrontRegardless()
    }

    private func platzieren(_ g: CGSize) {
        let maus = NSEvent.mouseLocation
        guard let r = (NSScreen.screens.first { $0.frame.contains(maus) } ?? NSScreen.main)?.visibleFrame else { return }
        var p = CGPoint(x: r.midX - g.width / 2, y: r.minY + 56)
        if ort == "zeiger" {
            p = CGPoint(x: clamp(maus.x + 18, r.minX, r.maxX - g.width), y: clamp(maus.y - g.height - 8, r.minY, r.maxY - g.height))
        }
        feld.setFrame(CGRect(origin: p, size: g), display: true)
    }

    func weg(nach s: Double) {
        ausblenden?.cancel()
        let a = DispatchWorkItem { [weak self] in
            guard let self else { return }
            NSAnimationContext.runAnimationGroup({ $0.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.22; self.feld.animator().alphaValue = 0 }) {
                if self.feld.alphaValue == 0 { self.feld.orderOut(nil); self.leeren() }
            }
        }
        ausblenden = a
        DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: a)
    }

    func leeren() {
        stand.titel = ""; stand.fuellung = nil; stand.richtung = 0; stand.linie = []
        stand.zone = nil; stand.finger = nil; stand.gedimmt = false
    }
}
