// Dockwerk – Federn und Anordnung der Leiste. Reine Rechnung ohne Oberfläche.
import Foundation

struct Feder {
    var x: CGFloat, v: CGFloat = 0, ziel: CGFloat
    init(_ x: CGFloat, _ z: CGFloat? = nil) { self.x = x; ziel = z ?? x }
    var ruht: Bool { abs(x - ziel) < 0.0015 && abs(v) < 0.02 }
    /// dauer ≈ Zeit bis zum Ziel, federn 0 = kein Nachschwingen. Exakte Lösung der gedämpften Schwingung: bei 60 wie bei 120 Hz derselbe Verlauf.
    mutating func schritt(_ dt: CGFloat, dauer: CGFloat = 0.32, federn: CGFloat = 0.12) {
        if ruht { x = ziel; v = 0; return }
        let w = 2 * .pi / dauer, d = min(max(1 - federn, 0.05), 0.9999), a = x - ziel
        let wd = w * sqrt(1 - d * d), e = exp(-d * w * dt), b = (v + d * w * a) / wd, c = cos(wd * dt), s = sin(wd * dt)
        x = ziel + e * (a * c + b * s)
        v = e * ((b * wd - d * w * a) * c - (a * wd + d * w * b) * s)
    }
    mutating func sofort() { x = ziel; v = 0 }
}

struct Anordnung {
    struct Teil { var breite: CGFloat; var da: CGFloat; var lupe: Bool }
    var x: [CGFloat] = [], b: [CGFloat] = [], links: CGFloat = 0, rechts: CGFloat = 0, ruheX: [CGFloat] = []

    /// staerke 0…1 blendet die Lupe ein. Der Punkt unter der Maus bleibt immer unter der Maus, dadurch zittert nichts.
    init(_ t: [Teil], kachel: CGFloat, luecke: CGFloat, mitte: CGFloat, maus: CGFloat, staerke: CGFloat, faktor: CGFloat) {
        let w = t.map { $0.breite * kachel * $0.da }, g = t.map { luecke * $0.da }
        let summe = zip(w, g).reduce(0) { $0 + $1.0 + $1.1 } - (t.isEmpty ? 0 : luecke * (t.last?.da ?? 0))
        let l0 = mitte - summe / 2
        var p = l0
        for i in t.indices { ruheX.append(p); p += w[i] + g[i] }
        let u = min(max(maus, l0), l0 + max(summe, 0)), weite = kachel * 2.6
        var vor: CGFloat = 0, gesamt: CGFloat = 0, gefunden = false
        for i in t.indices {
            let c = ruheX[i] + w[i] / 2, d = abs(maus - c) / weite
            let f = t[i].lupe && d < 1 ? (cos(.pi * d) + 1) / 2 : 0
            let n = w[i] * (1 + (faktor - 1) * f * staerke)
            b.append(n)
            if !gefunden {
                if u <= ruheX[i] + w[i] { vor = gesamt + (w[i] > 0 ? (u - ruheX[i]) / w[i] * n : 0); gefunden = true }
                else if u < ruheX[i] + w[i] + g[i] { vor = gesamt + n + (u - ruheX[i] - w[i]); gefunden = true }
            }
            gesamt += n + g[i]
        }
        gesamt -= t.isEmpty ? 0 : (g.last ?? 0)
        if !gefunden { vor = gesamt }
        links = u - vor; rechts = links + gesamt
        p = links
        for i in t.indices { x.append(p); p += b[i] + g[i] }
    }
    /// Kachelgröße, mit der alles auf den Bildschirm passt. Lupe und Ränder sind eingerechnet.
    static func passend(_ wunsch: CGFloat, einheiten: CGFloat, anzahl: Int, platz: CGFloat, faktor: CGFloat) -> CGFloat {
        let je = einheiten + CGFloat(max(anzahl - 1, 0)) * 0.13 + 0.32 + (faktor - 1) * 2.6
        return max(24, min(wunsch, platz / max(je, 1)))
    }
}
