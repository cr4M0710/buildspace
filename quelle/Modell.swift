// Dockwerk – was in der Leiste liegt, Räume, Einstellungen, Speichern.
import AppKit
import SwiftUI

enum Art: String, Codable, CaseIterable {
    case app, aktive, ordner, papierkorb, paket, trenner, uhr, datum, termine, aufgaben, wetter, musik, cpu, ram, netz, speicher, akku, fokus, stunde, countdown, klang, bild, raumwahl, minimiert
    /// Wird als scharfes Bild gezeichnet und von der Lupe vergrößert.
    var istSymbol: Bool { [.app, .aktive, .ordner, .papierkorb, .paket, .minimiert].contains(self) }
    var istWidget: Bool { !istSymbol && self != .trenner && self != .raumwahl }
    var titel: String {
        switch self {
        case .app: "App"; case .aktive: "Laufende Apps"; case .ordner: "Ordner"; case .papierkorb: "Papierkorb"; case .paket: "Startpaket"; case .trenner: "Trenner"
        case .uhr: "Uhr"; case .datum: "Datum"; case .termine: "Termine"; case .aufgaben: "Erinnerungen"; case .wetter: "Wetter"; case .musik: "Musik"
        case .cpu: "Prozessor"; case .ram: "Arbeitsspeicher"; case .netz: "Netzwerk"; case .speicher: "Speicherplatz"; case .akku: "Akku"
        case .fokus: "Fokus-Timer"; case .stunde: "Schulstunde"; case .countdown: "Countdown"; case .klang: "Klänge"; case .bild: "Bild oder GIF"; case .raumwahl: "Räume"; case .minimiert: "Minimiertes Fenster"
        }
    }
    var groessen: [Int] {
        switch self {
        case .uhr, .termine, .wetter, .musik: self == .termine ? [2, 3] : self == .uhr ? [1, 2] : [1, 2, 3]
        case .aufgaben: [1, 2]
        case .cpu, .ram, .netz, .speicher, .akku, .fokus, .stunde, .countdown, .klang: [1, 2]
        case .bild: [1, 2]
        default: [1]
        }
    }
    var stile: [String] {
        switch self {
        case .uhr: ["Zeiger", "Digital", "Klappkarten"]
        case .aktive: ["Einzeln in der Leiste", "Zusammen in einer Kachel"]
        case .wetter: ["Himmel", "Schlicht"]
        default: []
        }
    }
}

struct Ding: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var art: Art
    var groesse = 1
    var stil = 0
    var pfad: String? = nil
    var name: String? = nil
    var ziele: [String]? = nil
    var datum: Date? = nil
    var symbol: String? = nil          // SF-Symbol eines Startpakets
    var eigenesBild: String? = nil
    var farbe: Int? = nil

    /// Breite in Kacheleinheiten.
    var breite: CGFloat {
        switch art { case .trenner: 0.22; case .raumwahl: 0.26; default: art.istSymbol ? 1 : (art == .musik && groesse == 3 ? 4.5 : [1, 1, 2.2, 3.75][min(max(groesse, 1), 3)]) }
    }
    var anzeige: String { name ?? (pfad.map { FileManager.default.displayName(atPath: $0) } ?? art.titel) }
}

/// Knopfflächen in einem Widget, in Kacheleinheiten von oben links. Zeichnung und Mausklick benutzen dieselben Werte.
struct Zone: Equatable { let id: String; let r: CGRect }
func zonen(_ d: Ding) -> [Zone] {
    let b = d.breite
    func k(_ id: String, _ rechts: CGFloat, _ g: CGFloat = 0.46) -> Zone { Zone(id: id, r: CGRect(x: b - rechts - g, y: (1 - g) / 2, width: g, height: g)) }
    switch (d.art, d.groesse) {
    case (.musik, 2): return [k("spiel", 0.16)]
    case (.musik, 3): return [k("zurueck", 1.02, 0.4), k("spiel", 0.56, 0.46), k("weiter", 0.12, 0.4)]
    case (.fokus, 2), (.klang, 2): return [k("spiel", 0.18)]
    default: return []
    }
}

struct Plan: Codable, Equatable {
    var an = false, tage: [Int] = [2, 3, 4, 5, 6], von = 450, bis = 840      // Wochentage wie Calendar (1 = So), Minuten seit Mitternacht
    func gilt(_ d: Date, _ k: Calendar = .current) -> Bool {
        guard an else { return false }
        let m = k.component(.hour, from: d) * 60 + k.component(.minute, from: d), t = k.component(.weekday, from: d)
        if von <= bis { return tage.contains(t) && m >= von && m < bis }
        return (tage.contains(t) && m >= von) || (tage.contains(t == 1 ? 7 : t - 1) && m < bis)
    }
}
struct Raum: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var name: String
    var symbol = "square.grid.2x2"
    var dinge: [Ding] = []
    var grund = 0        // 0 Glas, 1 klares Glas, 2 Nacht, 3 Papier, 4 Farbe
    var kachel = 0       // 0 Glas, 1 Dunkel, 2 Hell, 3 Farbig
    var farbe = 0
    var plan: Plan? = nil
}
struct Schulstunde: Codable, Equatable, Identifiable { var id = UUID().uuidString; var name: String; var von: Int; var bis: Int }
struct Ort: Codable, Equatable { var name: String; var lat: Double; var lon: Double }

struct Einst: Codable, Equatable {
    var raeume: [Raum] = []
    var aktiv: [String: String] = [:]          // Bildschirm → Raum
    var groesse: Double = 54
    var lupe: Double = 1.45
    var rand: Double = 8
    var verhalten = 1                          // 0 immer da, 1 ausweichen, 2 automatisch ausblenden
    var alleBildschirme = false
    var raumwahl = true
    var zaehler = false
    var ersetzen = false
    var beimAnmelden = false
    var haptik = true
    var ort = Ort(name: "Wettenberg", lat: 50.627, lon: 8.643)
    var fokusMin = 25, pauseMin = 5
    var stunden: [Schulstunde] = [("1. Stunde", 470, 515), ("2. Stunde", 515, 560), ("Pause", 560, 580), ("3. Stunde", 580, 625), ("4. Stunde", 625, 670), ("Pause", 670, 690), ("5. Stunde", 690, 735), ("6. Stunde", 735, 780)].map { Schulstunde(name: $0.0, von: $0.1, bis: $0.2) }
    var begruesst = false
    var oben: [Ding] = []                      // Widgets in der Menüleiste
    var minis = true                           // minimierte Fenster zeigen
    var minisGefragt = false
    var ordnerFrei: [String] = []              // Ordner, die schon einmal geöffnet wurden (vorher keine Vorschau, sonst fragt macOS ungebeten)

    /// Fehlende Felder aus älteren Versionen bekommen die Vorgabe, statt dass die ganze Datei verworfen wird.
    static func lies(_ d: Data) -> Einst? {
        guard let alt = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let vd = try? JSONEncoder().encode(Einst()), var neu = try? JSONSerialization.jsonObject(with: vd) as? [String: Any] else { return nil }
        for (k, v) in alt { neu[k] = v }
        guard let z = try? JSONSerialization.data(withJSONObject: neu) else { return nil }
        return try? JSONDecoder().decode(Einst.self, from: z)
    }
}

let PALETTE: [(name: String, a: UInt32, b: UInt32)] = [
    ("Tinte", 0x2E6099, 0x14304F), ("Bernstein", 0xE79A2F, 0x8A4B08), ("Moos", 0x4F8A5B, 0x1E3E2A), ("Beere", 0xB6457A, 0x4F1738),
    ("Petrol", 0x1F8A8C, 0x0C3A44), ("Ziegel", 0xD05A3C, 0x5E1F14), ("Flieder", 0x8C7AD6, 0x3A2D74), ("Schiefer", 0x6B7685, 0x272D36)]
extension Color {
    init(hex: UInt32, _ o: Double = 1) { self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, opacity: o) }
}
extension NSColor {
    convenience init(hex: UInt32, _ a: CGFloat = 1) { self.init(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a) }
}
func uhrzeit(_ m: Int) -> String { String(format: "%d:%02d", m / 60, m % 60) }

@MainActor final class Speicher: ObservableObject {
    static var s: Speicher!
    let ordner: URL, defaults: UserDefaults
    @Published var e: Einst { didSet { if e != oldValue { spaeter() } } }
    private var frueher: [[Raum]] = []
    private var warten: DispatchWorkItem?
    var datei: URL { ordner.appendingPathComponent("einstellungen.json") }

    init(ordner: URL, defaults: UserDefaults) {
        self.ordner = ordner; self.defaults = defaults
        try? FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        let f = ordner.appendingPathComponent("einstellungen.json")
        if let d = try? Data(contentsOf: f) {
            if let x = Einst.lies(d), !x.raeume.isEmpty { e = x }
            else { try? FileManager.default.removeItem(at: f.appendingPathExtension("defekt")); try? FileManager.default.moveItem(at: f, to: f.appendingPathExtension("defekt")); e = Einst() }
        } else { e = Einst() }
        if e.raeume.isEmpty { e.raeume = Vorlage.erste(AppleDock.apps()) }
    }
    private func spaeter() { warten?.cancel(); let w = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.sichern() } }; warten = w; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: w) }
    func sichern() { let c = JSONEncoder(); c.outputFormatting = [.prettyPrinted, .sortedKeys]; if let d = try? c.encode(e) { try? d.write(to: datei, options: .atomic) } }

    func raum(_ bildschirm: String) -> Raum { e.raeume.first { $0.id == e.aktiv[bildschirm] } ?? e.raeume[0] }
    func merken() { frueher.append(e.raeume); if frueher.count > 30 { frueher.removeFirst() } }
    var kannZurueck: Bool { !frueher.isEmpty }
    func zurueck() { if let r = frueher.popLast() { e.raeume = r } }
    func aendere(_ raum: String, _ f: (inout Raum) -> Void) { if let i = e.raeume.firstIndex(where: { $0.id == raum }) { f(&e.raeume[i]) } }
    func aendereDing(_ id: String, _ f: (inout Ding) -> Void) { for r in e.raeume.indices { if let i = e.raeume[r].dinge.firstIndex(where: { $0.id == id }) { f(&e.raeume[r].dinge[i]) } }; if let i = e.oben.firstIndex(where: { $0.id == id }) { f(&e.oben[i]) } }
    func obenDazu(_ d: Ding) { var d = d; d.id = UUID().uuidString; d.groesse = min(d.groesse, 2); d.stil = 0; e.oben.append(d) }
    func entferne(_ id: String) { if e.oben.contains(where: { $0.id == id }) { e.oben.removeAll { $0.id == id }; return }; merken(); for r in e.raeume.indices { e.raeume[r].dinge.removeAll { $0.id == id } } }
    /// Neue Widgets kommen links neben die Apps, Apps und Ordner nach rechts.
    func dazu(_ d: Ding, raum: String, bei: Int? = nil) {
        merken()
        aendere(raum) { r in
            let i = bei ?? (d.art.istWidget ? (r.dinge.firstIndex { !$0.art.istWidget } ?? r.dinge.count) : (r.dinge.lastIndex { $0.art == .app }.map { $0 + 1 } ?? r.dinge.count))
            r.dinge.insert(d, at: min(max(i, 0), r.dinge.count))
        }
    }
}

struct Vorlage: Identifiable {
    let name: String, text: String, grund: Int, kachel: Int, farbe: Int, vorn: [Ding], hinten: [Ding]
    var id: String { name }
    static let alle: [Vorlage] = [
        Vorlage(name: "Alltag", text: "Uhr, Wetter, nächster Termin", grund: 0, kachel: 0, farbe: 0, vorn: [Ding(art: .uhr), Ding(art: .wetter, groesse: 2), Ding(art: .termine, groesse: 2)], hinten: [Ding(art: .trenner), downloads, Ding(art: .papierkorb)]),
        Vorlage(name: "Schule", text: "Schulstunde mit Restzeit, Termine, Erinnerungen", grund: 4, kachel: 1, farbe: 0, vorn: [Ding(art: .datum), Ding(art: .stunde, groesse: 2), Ding(art: .termine, groesse: 3), Ding(art: .aufgaben)], hinten: [Ding(art: .trenner), downloads]),
        Vorlage(name: "Fokus", text: "Timer, Klänge und Musik, sonst nichts", grund: 2, kachel: 1, farbe: 6, vorn: [Ding(art: .uhr, groesse: 2, stil: 2), Ding(art: .fokus, groesse: 2), Ding(art: .klang, groesse: 2), Ding(art: .musik, groesse: 3)], hinten: []),
        Vorlage(name: "Technik", text: "Prozessor, Speicher, Netzwerk, Akku", grund: 2, kachel: 1, farbe: 4, vorn: [Ding(art: .cpu, groesse: 2), Ding(art: .ram), Ding(art: .netz, groesse: 2), Ding(art: .speicher), Ding(art: .akku)], hinten: [Ding(art: .trenner), downloads, Ding(art: .papierkorb)]),
        Vorlage(name: "Bernstein", text: "Warme Farbe, große Uhr, Musik", grund: 4, kachel: 3, farbe: 1, vorn: [Ding(art: .uhr, groesse: 2, stil: 1), Ding(art: .datum), Ding(art: .musik, groesse: 3)], hinten: [Ding(art: .trenner), downloads, Ding(art: .papierkorb)]),
        Vorlage(name: "Papier", text: "Hell und ruhig", grund: 3, kachel: 2, farbe: 7, vorn: [Ding(art: .datum), Ding(art: .wetter, groesse: 1, stil: 1)], hinten: [Ding(art: .trenner), downloads, Ding(art: .papierkorb)])
    ]
    static var downloads: Ding { Ding(art: .ordner, pfad: NSHomeDirectory() + "/Downloads") }
    static func frisch(_ d: [Ding]) -> [Ding] { d.map { var x = $0; x.id = UUID().uuidString; return x } }
    func raum(_ apps: [Ding], symbol: String) -> Raum { Raum(name: name, symbol: symbol, dinge: Self.frisch(vorn + apps + [Ding(art: .aktive)] + hinten), grund: grund, kachel: kachel, farbe: farbe) }
    static func erste(_ apps: [String]) -> [Raum] {
        let a = apps.map { Ding(art: .app, pfad: $0) }
        var s = alle[1].raum(Array(a.prefix(6)), symbol: "graduationcap"); s.plan = Plan()
        return [alle[0].raum(a, symbol: "house"), s, alle[2].raum(Array(a.prefix(2)), symbol: "moon")]
    }
    /// Tauscht Widgets und Aussehen, die Apps bleiben.
    func anwenden(_ r: inout Raum) {
        let apps = r.dinge.filter { [.app, .paket, .aktive].contains($0.art) }
        r.dinge = Self.frisch(vorn) + apps + Self.frisch(hinten); r.grund = grund; r.kachel = kachel; r.farbe = farbe
    }
}
