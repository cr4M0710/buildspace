// Padwerk – Kern: Belegung lesen, Zonen, Gesten, Formen erkennen.
// Bewusst ohne AppKit, damit sich alles automatisch testen lässt (--selbsttest).
import Foundation

typealias Dict = [String: Any]

func num(_ v: Any?, _ d: Double) -> Double { (v as? NSNumber)?.doubleValue ?? d }
func flag(_ v: Any?, _ d: Bool) -> Bool { (v as? NSNumber)?.boolValue ?? d }
func clamp(_ v: Double, _ a: Double, _ b: Double) -> Double { min(b, max(a, v)) }

struct Aktion {
    var art: String          // z. B. "playpause", "tasten", "app"
    var name: String
    var symbol: String       // SF Symbol für die Anzeige
    var wert: Dict           // Zusatzangaben (Taste, Pfad, Text …)
    init(_ d: Dict?) {
        let d = d ?? [:]
        art = d["k"] as? String ?? "nichts"
        name = d["n"] as? String ?? "Nichts"
        symbol = d["s"] as? String ?? "circle.dashed"
        wert = d
    }
    var leer: Bool { art == "nichts" }
}

struct Regler {
    var an: Bool, funktion: String, name: String, symbol: String
    var breite: Double, tempo: Double, umkehren: Bool
    var plus: Aktion, minus: Aktion
    init(_ d: Dict?, breite b: Double) {
        let d = d ?? [:]
        an = flag(d["on"], false)
        funktion = d["f"] as? String ?? "volume"
        name = d["n"] as? String ?? "Regler"
        symbol = d["s"] as? String ?? "slider.vertical.3"
        breite = clamp(num(d["w"], b), 0.05, 0.3)
        tempo = clamp(num(d["sens"], 1), 0.25, 3)
        umkehren = flag(d["inv"], false)
        plus = Aktion(d["a"] as? Dict)
        minus = Aktion(d["b"] as? Dict)
    }
}

struct Taste { var aktion: Aktion; var breite: Double }

struct Belegung {
    var id: String, name: String, app: String?
    var links: Regler, rechts: Regler, unten: Regler
    var obenAn: Bool, obenHoehe: Double, tasten: [Taste]
    var mitte: String        // "aus" | "zeichnen" | "raster"
    var zeilen: Int, spalten: Int, raster: [Aktion]
    var formen: [String: Aktion]

    init(_ d: Dict) {
        id = d["id"] as? String ?? "standard"
        name = d["name"] as? String ?? "Belegung"
        app = (d["app"] as? Dict)?["bundle"] as? String
        links = Regler(d["left"] as? Dict, breite: 0.12)
        rechts = Regler(d["right"] as? Dict, breite: 0.12)
        unten = Regler(d["bottom"] as? Dict, breite: 0.16)
        let o = d["top"] as? Dict ?? [:]
        obenHoehe = clamp(num(o["h"], 0.24), 0.1, 0.45)
        tasten = (o["buttons"] as? [Dict] ?? []).prefix(8).map {
            Taste(aktion: Aktion($0["act"] as? Dict), breite: max(0.05, num($0["w"], 1)))
        }
        obenAn = flag(o["on"], false) && !tasten.isEmpty
        let m = d["middle"] as? Dict ?? [:]
        mitte = m["mode"] as? String ?? "aus"
        zeilen = Int(clamp(num(m["rows"], 2), 1, 4))
        spalten = Int(clamp(num(m["cols"], 3), 1, 5))
        raster = (m["cells"] as? [Dict] ?? []).map { Aktion($0) }
        var f: [String: Aktion] = [:]
        for (k, v) in m["shapes"] as? [String: Dict] ?? [:] { f[k] = Aktion(v) }
        formen = f
    }

    /// x: 0 links … 1 rechts, y: 0 oben … 1 unten
    func zone(_ x: Double, _ y: Double) -> Zone {
        if obenAn && y < obenHoehe { return .oben(tasteBei(x)) }
        if links.an && x < links.breite { return .links }
        if rechts.an && x > 1 - rechts.breite { return .rechts }
        if unten.an && y > 1 - unten.breite { return .unten }
        switch mitte {
        case "zeichnen": return .mitte
        case "raster": return .raster(zelleBei(x, y))
        default: return .frei
        }
    }

    func tasteBei(_ x: Double) -> Int {
        let summe = tasten.reduce(0) { $0 + $1.breite }
        var bis = 0.0
        for (i, t) in tasten.enumerated() {
            bis += t.breite / summe
            if x < bis { return i }
        }
        return tasten.count - 1
    }

    /// Feld der Mitte: (x0, y0, x1, y1)
    var mittelfeld: (Double, Double, Double, Double) {
        (links.an ? links.breite : 0, obenAn ? obenHoehe : 0,
         rechts.an ? 1 - rechts.breite : 1, unten.an ? 1 - unten.breite : 1)
    }

    func zelleBei(_ x: Double, _ y: Double) -> Int {
        let (x0, y0, x1, y1) = mittelfeld
        let s = Int(clamp((x - x0) / (x1 - x0) * Double(spalten), 0, Double(spalten) - 0.001))
        let z = Int(clamp((y - y0) / (y1 - y0) * Double(zeilen), 0, Double(zeilen) - 0.001))
        return z * spalten + s
    }

    func aktion(_ z: Zone) -> Aktion? {
        switch z {
        case .oben(let i): return tasten.indices.contains(i) ? tasten[i].aktion : nil
        case .raster(let i): return raster.indices.contains(i) ? raster[i] : nil
        default: return nil
        }
    }

    func regler(_ z: Zone) -> Regler? {
        switch z {
        case .links: return links
        case .rechts: return rechts
        case .unten: return unten
        default: return nil
        }
    }
}

enum Zone: Equatable {
    case links, rechts, unten, mitte, frei
    case oben(Int), raster(Int)
    var schluessel: String {
        switch self {
        case .links: return "left"
        case .rechts: return "right"
        case .unten: return "bottom"
        case .mitte: return "middle"
        case .frei: return ""
        case .oben(let i): return "top:\(i)"
        case .raster(let i): return "cell:\(i)"
        }
    }
    var istTaste: Bool {
        switch self { case .oben, .raster: return true; default: return false }
    }
    var istRegler: Bool { self == .links || self == .rechts || self == .unten }
}

struct Form {
    var id: String, name: String
    var muster: [[Double]]   // normierte Vektoren (2 × 32 Werte)
    var geschlossen: Bool
}

struct Konfiguration {
    var an = false
    var tasten: [String] = ["rcmd"]
    var modus = "halten"     // "halten" | "doppelt"
    var haptik = true
    var haptikStaerke = 2
    var anzeige = "element"  // "element" | "pad" | "aus"
    var ort = "unten"        // "unten" | "zeiger"
    var belegungen: [Belegung] = []
    var formen: [Form] = []

    init() {}
    init(_ d: Dict) {
        an = flag(d["enabled"], true)
        let t = d["trigger"] as? Dict ?? [:]
        tasten = t["keys"] as? [String] ?? ["rcmd"]
        modus = t["mode"] as? String ?? "halten"
        let f = d["feedback"] as? Dict ?? [:]
        haptik = flag(f["haptic"], true)
        haptikStaerke = Int(num(f["strength"], 2))
        anzeige = f["hud"] as? String ?? "element"
        ort = f["position"] as? String ?? "unten"
        belegungen = (d["layouts"] as? [Dict] ?? []).map(Belegung.init)
        formen = (d["shapes"] as? [Dict] ?? []).compactMap { s in
            guard let id = s["id"] as? String, let roh = s["samples"] as? [[[NSNumber]]] else { return nil }
            let linien = roh.map { $0.compactMap { $0.count == 2 ? Punkt($0[0].doubleValue, $0[1].doubleValue) : nil } }
                .filter { $0.count > 3 }
            let zu = !linien.isEmpty && linien.allSatisfy(Formen.istGeschlossen)
            return Form(id: id, name: s["name"] as? String ?? "Form",
                        muster: linien.compactMap(Formen.vektor), geschlossen: zu)
        }
    }

    func belegung(fuer bundle: String?) -> Belegung? {
        if let b = bundle, let treffer = belegungen.first(where: { $0.app == b }) { return treffer }
        return belegungen.first { $0.app == nil }
    }
}

struct Punkt { var x: Double, y: Double; init(_ x: Double, _ y: Double) { self.x = x; self.y = y } }

/// Formerkennung: Linie auf 32 Punkte bringen, zentrieren, normieren, Kosinus-Ähnlichkeit.
/// Richtung und Lage zählen mit (ein Strich nach rechts ist etwas anderes als einer nach oben).
enum Formen {
    static let n = 32
    static let mindest = 0.935, abstand = 0.025

    static func laenge(_ p: [Punkt]) -> Double {
        zip(p, p.dropFirst()).reduce(0) { $0 + hypot($1.1.x - $1.0.x, $1.1.y - $1.0.y) }
    }

    static func gleichmaessig(_ p: [Punkt]) -> [Punkt]? {
        let ges = laenge(p)
        guard p.count > 1, ges > 0.0001 else { return nil }
        let schritt = ges / Double(n - 1)
        var aus = [p[0]], rest = 0.0, vor = p[0], i = 1
        while i < p.count {
            let d = hypot(p[i].x - vor.x, p[i].y - vor.y)
            if d > 0, rest + d >= schritt {
                let t = (schritt - rest) / d
                let q = Punkt(vor.x + t * (p[i].x - vor.x), vor.y + t * (p[i].y - vor.y))
                aus.append(q); vor = q; rest = 0
                if aus.count == n { break }
            } else { rest += d; vor = p[i]; i += 1 }
        }
        while aus.count < n { aus.append(p[p.count - 1]) }
        return aus
    }

    static func normiert(_ p: [Punkt]) -> [Double] {
        let mx = p.reduce(0) { $0 + $1.x } / Double(p.count)
        let my = p.reduce(0) { $0 + $1.y } / Double(p.count)
        let v = p.flatMap { [$0.x - mx, $0.y - my] }
        let l = sqrt(v.reduce(0) { $0 + $1 * $1 })
        return l > 0 ? v.map { $0 / l } : v
    }

    static func vektor(_ p: [Punkt]) -> [Double]? { gleichmaessig(p).map(normiert) }

    static func istGeschlossen(_ p: [Punkt]) -> Bool {
        guard let a = p.first, let b = p.last else { return false }
        let l = laenge(p)
        return l > 0 && hypot(a.x - b.x, a.y - b.y) < 0.16 * l
    }

    static func aehnlich(_ a: [Double], _ b: [Double], geschlossen: Bool) -> Double {
        func punkt(_ v: Int) -> Double {
            var s = 0.0
            for i in 0..<a.count { s += a[i] * b[(i + 2 * v) % b.count] }
            return s
        }
        return geschlossen ? (0..<n).map(punkt).max() ?? 0 : punkt(0)
    }

    /// Nur eindeutige Treffer zählen. Sonst passiert nichts.
    static func erkenne(_ linie: [Punkt], in formen: [Form]) -> (Form, Double)? {
        guard let v = vektor(linie) else { return nil }
        let zu = istGeschlossen(linie)
        let werte = formen.compactMap { f -> (Form, Double)? in
            f.muster.map { aehnlich($0, v, geschlossen: f.geschlossen && zu) }.max().map { (f, $0) }
        }.sorted { $0.1 > $1.1 }
        guard let beste = werte.first, beste.1 >= mindest else { return nil }
        if werte.count > 1, beste.1 - werte[1].1 < abstand { return nil }
        return beste
    }
}

struct Finger { var id: Int, x: Double, y: Double }

/// Setzt Fingerbewegungen in Ereignisse um. Kennt weder Mac noch Aktionen.
final class Gestensteuerung {
    struct Sitzung {
        var finger: Int, zone: Zone, start: Punkt, letzter: Punkt
        var bewegt = false, aktuell: Zone?, linie: [Punkt]
    }
    var belegung: Belegung?
    var seitenverhaeltnis = 1.55
    private(set) var scharf = false
    private(set) var sitzung: Sitzung?
    private var gesperrt = false
    private var ignorieren = Set<Int>()
    private var aktive: [Finger] = []

    var beginn: (Zone) -> Void = { _ in }
    var schieben: (Zone, Double) -> Void = { _, _ in }
    var ueber: (Zone?) -> Void = { _ in }
    var tippen: (Zone) -> Void = { _ in }
    var zeichnet: ([Punkt]) -> Void = { _ in }
    var gezeichnet: ([Punkt]) -> Void = { _ in }
    /// true = regulär beendet, false = abgebrochen
    var ende: (Bool) -> Void = { _ in }

    /// Ein ruhiger Finger in der Mitte darf weiter ganz normal klicken.
    var klickErlaubt: Bool {
        guard let s = sitzung else { return true }
        return s.zone == .mitte && !s.bewegt
    }

    func schaerfen() {
        guard !scharf else { return }
        scharf = true; gesperrt = false
        ignorieren = Set(aktive.map(\.id))   // liegt schon ein Finger auf: erst abheben
    }

    func entschaerfen() {
        guard scharf else { return }
        if let s = sitzung { abschliessen(s, abbruch: s.zone.istTaste) }
        scharf = false
    }

    func abbrechen() {
        if sitzung != nil { sitzung = nil; ende(false) }
        gesperrt = true
    }

    func bild(_ finger: [Finger]) {
        aktive = finger
        ignorieren.formIntersection(finger.map(\.id))
        guard scharf else { return }
        if finger.count >= 2 {               // Mehrfingergesten gehören macOS
            if sitzung != nil || !gesperrt { abbrechen() }
            return
        }
        guard let f = finger.first else {
            if let s = sitzung { abschliessen(s, abbruch: false) }
            gesperrt = false
            return
        }
        if gesperrt || ignorieren.contains(f.id) { return }
        if let s = sitzung {
            if s.finger == f.id { bewegen(f) } else { abbrechen() }
        } else { starten(f) }
    }

    private func starten(_ f: Finger) {
        guard let b = belegung else { return }
        let z = b.zone(f.x, f.y)
        if z == .frei { gesperrt = true; return }
        let p = Punkt(f.x, f.y)
        sitzung = Sitzung(finger: f.id, zone: z, start: p, letzter: p,
                          aktuell: z.istTaste ? z : nil, linie: [Punkt(f.x * seitenverhaeltnis, f.y)])
        beginn(z)
        if z.istTaste { ueber(z) }
    }

    private func bewegen(_ f: Finger) {
        guard var s = sitzung, let b = belegung else { return }
        let p = Punkt(f.x, f.y)
        let weg = hypot((p.x - s.start.x) * seitenverhaeltnis, p.y - s.start.y)
        if s.zone.istRegler {
            if !s.bewegt {
                if weg > 0.02 { s.bewegt = true; s.letzter = p }
            } else {
                let d = s.zone == .unten ? (p.x - s.letzter.x) : (s.letzter.y - p.y)
                s.letzter = p
                sitzung = s
                if d != 0 { schieben(s.zone, d) }
                return
            }
        } else if s.zone.istTaste {
            // Finger darf zur Nachbartaste gleiten. Weit daneben = doch nicht.
            let hier = b.zone(p.x, p.y)
            var neu: Zone? = nil
            switch (s.zone, hier) {
            case (.oben, .oben), (.raster, .raster): neu = hier
            case (.oben, _): neu = p.y < b.obenHoehe + 0.06 ? s.aktuell : nil
            default: neu = nil
            }
            if neu != s.aktuell { s.aktuell = neu; sitzung = s; ueber(neu) }
        } else {
            if weg > 0.035 { s.bewegt = true }
            let q = Punkt(p.x * seitenverhaeltnis, p.y)
            if let l = s.linie.last, hypot(q.x - l.x, q.y - l.y) > 0.004 { s.linie.append(q) }
            sitzung = s
            if s.bewegt { zeichnet(s.linie) }
            return
        }
        sitzung = s
    }

    private func abschliessen(_ s: Sitzung, abbruch: Bool) {
        sitzung = nil
        if !abbruch {
            if s.zone.istTaste, let z = s.aktuell { tippen(z) }
            if s.zone == .mitte, s.bewegt, Formen.laenge(s.linie) > 0.12 { gezeichnet(s.linie) }
        }
        ende(!abbruch)
    }
}
