// Klassentresor – Datenmodell und Notenrechnung. Alles hier ist normaler Code, keine KI.
import Foundation

func neueId() -> String { UUID().uuidString }
enum Art: String, Codable, CaseIterable { case schriftlich, muendlich; var name: String { self == .schriftlich ? "Schriftlich" : "Mündlich" } }
struct Aufgabe: Codable, Equatable, Identifiable { var id = neueId(); var titel: String; var max: Double }
struct Wert: Codable, Equatable { var note: Double?; var punkte: [String: Double] = [:] }
struct Spalte: Codable, Equatable, Identifiable {
    var id = neueId(); var titel: String; var art: Art; var datum = Date(); var hj = 1; var gewicht = 1.0
    var aufgaben: [Aufgabe] = []; var werte: [String: Wert] = [:]
    var mitPunkten: Bool { !aufgaben.isEmpty }; var max: Double { aufgaben.reduce(0) { $0 + $1.max } }
}
struct Rueckmeldung: Codable, Equatable, Identifiable { var id = neueId(); var titel: String; var text: String; var datum = Date(); var mitKI: Bool; var spalte: String? }
struct Schueler: Codable, Equatable, Identifiable {
    var id = neueId(); var vor: String; var nach: String; var nr: Int; var notiz = ""; var fest: [String: Int] = [:]; var texte: [Rueckmeldung] = []
    var name: String { nach.isEmpty ? vor : "\(nach), \(vor)" }; var schoen: String { nach.isEmpty ? vor : "\(vor) \(nach)" }
    var kuerzel: String { "S" + String(format: "%02d", nr) }; var deckname: String { "Schüler " + String(format: "%02d", nr) }
}
struct Fehlzeit: Codable, Equatable, Identifiable { var id = neueId(); var wer: String; var datum = Date(); var stunden = 1; var entschuldigt = false }
struct Klasse: Codable, Equatable, Identifiable {
    var id = neueId(); var name: String; var fach: String; var kurs = ""; var jahr: Int; var farbe = 0
    var schueler: [Schueler] = []; var spalten: [Spalte] = []; var fehlzeiten: [Fehlzeit] = []; var anteil = 0.5; var schluessel = Klasse.standard
    static let standard: [Double] = [95, 80, 65, 50, 25]
    var titel: String { kurs.isEmpty ? name : "\(name) · \(kurs)-Kurs" }; var schuljahr: String { "\(jahr)/" + String(format: "%02d", (jahr + 1) % 100) }
    /// Hessen: spätestens ein Jahr nach Ende des Schuljahres (31. Juli) löschen.
    var loeschenBis: Date { Calendar.current.date(from: DateComponents(year: jahr + 2, month: 7, day: 31))! }
    var tageBisLoeschen: Int { Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: loeschenBis).day ?? 0 }
    var sortiert: [Schueler] { schueler.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending } }
    static func aktuellesJahr(_ d: Date = Date()) -> Int { let c = Calendar.current.dateComponents([.year, .month], from: d); return c.month! >= 8 ? c.year! : c.year! - 1 }

    func punkte(_ s: Spalte, _ wer: String) -> Double? { guard let w = s.werte[wer], !w.punkte.isEmpty else { return nil }; return s.aufgaben.reduce(0) { $0 + (w.punkte[$1.id] ?? 0) } }
    func fertig(_ s: Spalte, _ wer: String) -> Bool { s.aufgaben.allSatisfy { s.werte[wer]?.punkte[$0.id] != nil } }
    func prozent(_ s: Spalte, _ wer: String) -> Double? { guard s.max > 0, fertig(s, wer), let p = punkte(s, wer) else { return nil }; return p / s.max * 100 }
    func note(_ s: Spalte, _ wer: String) -> Double? { s.mitPunkten ? prozent(s, wer).map { Double(Noten.ausProzent($0, schluessel)) } : s.werte[wer]?.note }
    func schnitt(_ wer: String, _ art: Art, _ hj: Int) -> Double? {
        var su = 0.0, g = 0.0; for s in spalten where s.art == art && (hj == 0 || s.hj == hj) && s.gewicht > 0 { if let n = note(s, wer) { su += n * s.gewicht; g += s.gewicht } }; return g > 0 ? su / g : nil
    }
    func gesamt(_ wer: String, _ hj: Int) -> Double? { switch (schnitt(wer, .schriftlich, hj), schnitt(wer, .muendlich, hj)) { case let (s?, m?): return s * anteil + m * (1 - anteil); case let (s?, nil): return s; case let (nil, m?): return m; default: return nil } }
    func spiegel(_ s: Spalte) -> [Int] { var a = [0, 0, 0, 0, 0, 0]; for x in schueler { if let n = note(s, x.id) { a[Noten.runde(n) - 1] += 1 } }; return a }
    func mittel(_ s: Spalte) -> Double? { let n = schueler.compactMap { note(s, $0.id) }; return n.isEmpty ? nil : n.reduce(0, +) / Double(n.count) }
    func mittel(_ hj: Int) -> Double? { let n = schueler.compactMap { gesamt($0.id, hj) }; return n.isEmpty ? nil : n.reduce(0, +) / Double(n.count) }
    mutating func dazu(_ vor: String, _ nach: String) { schueler.append(Schueler(vor: vor, nach: nach, nr: (schueler.map(\.nr).max() ?? 0) + 1)) }
    mutating func entferne(_ wer: String) { schueler.removeAll { $0.id == wer }; fehlzeiten.removeAll { $0.wer == wer }; for i in spalten.indices { spalten[i].werte[wer] = nil } }
}
struct Tresor: Codable, Equatable { var klassen: [Klasse] = []; var minuten = 5; var modell = "" }

enum Noten {
    static func ausProzent(_ p: Double, _ k: [Double]) -> Int { for (i, g) in k.enumerated() where p + 1e-9 >= g { return i + 1 }; return 6 }
    static func runde(_ x: Double) -> Int { min(6, max(1, Int(((x * 100).rounded() / 100 + 0.5).rounded(.down)))) }
    static func lies(_ s: String) -> Double? {
        let t = s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".").replacingOccurrences(of: "−", with: "-").replacingOccurrences(of: "–", with: "-")
        if t.count == 2, let n = Double(t.prefix(1)), (1...6).contains(n), "+-".contains(t.last!) { return t.last == "+" ? n - 0.3 : (n == 6 ? nil : n + 0.3) }
        guard let x = Double(t), x.isFinite, (1...6).contains(x) else { return nil }; return x
    }
    static func text(_ x: Double) -> String { let r = (x * 100).rounded() / 100, n = r.rounded(); if abs(r - n) < 0.001 { return String(Int(n)) }; if abs(r - (n - 0.3)) < 0.001 { return "\(Int(n))+" }; if abs(r - (n + 0.3)) < 0.001 { return "\(Int(n))−" }; return zahl(r) }
    static func zahl(_ x: Double, _ stellen: Int = 2) -> String { let f = NumberFormatter(); f.locale = Locale(identifier: "de_DE"); f.minimumFractionDigits = 0; f.maximumFractionDigits = stellen; f.usesGroupingSeparator = false; return f.string(from: NSNumber(value: x)) ?? "" }
    static func schnitt(_ x: Double) -> String { String(format: "%.2f", x).replacingOccurrences(of: ".", with: ",") }
}
extension Date { var kurz: String { let f = DateFormatter(); f.locale = Locale(identifier: "de_DE"); f.dateFormat = "dd.MM.yyyy"; return f.string(from: self) }; var tagMonat: String { let f = DateFormatter(); f.dateFormat = "dd.MM."; return f.string(from: self) } }

enum Liste {
    /// Liest „Nachname, Vorname“, „Vorname Nachname“ oder CSV mit Kopfzeile (z. B. aus iDoceo).
    static func lies(_ t: String) -> [(vor: String, nach: String)] {
        var z = t.replacingOccurrences(of: "\u{FEFF}", with: "").components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard let k = z.first else { return [] }
        let tr: Character = k.contains(";") ? ";" : k.contains("\t") ? "\t" : ","
        func teile(_ s: String) -> [String] { var a = [""], q = false; for c in s { if c == "\"" { q.toggle() } else if c == tr && !q { a.append("") } else { a[a.count - 1].append(c) } }; return a.map { $0.trimmingCharacters(in: .whitespaces) } }
        let kopf = teile(k).map { $0.lowercased() }; var iv: Int?, ino: Int?
        iv = kopf.firstIndex { ["vorname", "rufname", "first name", "firstname"].contains($0) }; ino = kopf.firstIndex { ["nachname", "familienname", "last name", "lastname"].contains($0) }
        if iv != nil || ino != nil { z.removeFirst() } else if kopf.first == "name" || kopf.first == "schüler" { z.removeFirst() }
        return z.compactMap { s in let p = teile(s); var v = "", n = ""
            if iv != nil || ino != nil { v = iv.flatMap { $0 < p.count ? p[$0] : nil } ?? ""; n = ino.flatMap { $0 < p.count ? p[$0] : nil } ?? "" }
            else if p.count >= 2, !p[1].isEmpty { n = p[0]; v = p[1] }
            else if p[0].contains(",") { let q = p[0].split(separator: ",", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }; n = q[0]; v = q.count > 1 ? q[1] : "" }
            else { let w = p[0].split(separator: " "); v = String(w.first ?? ""); n = w.dropFirst().joined(separator: " ") }
            if v.isEmpty { swap(&v, &n) }; return v.isEmpty ? nil : (v, n) }
    }
}
enum Beispiel {
    static func klasse() -> Klasse {
        var k = Klasse(name: "7c (Beispiel)", fach: "Mathematik", kurs: "B", jahr: Klasse.aktuellesJahr())
        for (v, n) in [("Mila", "Ahrens"), ("Jonte", "Birkner"), ("Elif", "Cemal"), ("Tarek", "Dahlem"), ("Lotte", "Engelhard"), ("Oskar", "Fabri"), ("Samira", "Gerlach"), ("Bennet", "Hollmann"), ("Ida", "Jansky"), ("Kian", "Kestner"), ("Nele", "Lorenzen"), ("Yusuf", "Mertin"), ("Frieda", "Nowitz"), ("Pavel", "Oster"), ("Zoe", "Quandt"), ("Leander", "Rehbein")] { k.dazu(v, n) }
        let c = Calendar.current; func tag(_ m: Int, _ d: Int) -> Date { c.date(from: DateComponents(year: k.jahr, month: m, day: d))! }
        var a = Spalte(titel: "Arbeit 1: Prozentrechnung", art: .schriftlich, datum: tag(10, 2), gewicht: 1); a.aufgaben = [Aufgabe(titel: "Anteile bestimmen", max: 6), Aufgabe(titel: "Prozentwert berechnen", max: 8), Aufgabe(titel: "Grundwert berechnen", max: 8), Aufgabe(titel: "Sachaufgabe Rabatt", max: 10)]
        var b = Spalte(titel: "Arbeit 2: Zuordnungen", art: .schriftlich, datum: tag(12, 4), gewicht: 1); b.aufgaben = [Aufgabe(titel: "Tabellen ergänzen", max: 6), Aufgabe(titel: "Graphen lesen", max: 8), Aufgabe(titel: "Dreisatz", max: 10)]
        var m1 = Spalte(titel: "Mitarbeit Herbst", art: .muendlich, datum: tag(10, 16)), m2 = Spalte(titel: "Mitarbeit Winter", art: .muendlich, datum: tag(12, 11)), r = Spalte(titel: "Heftführung", art: .muendlich, datum: tag(11, 20), gewicht: 0.5)
        let q: [Double] = [0.97, 0.72, 0.84, 0.55, 0.9, 0.42, 0.78, 0.66, 0.98, 0.3, 0.81, 0.7, 0.88, 0.51, 0.62, 0.76], n: [Double] = [1, 3, 2, 3.3, 1.7, 4, 2, 3, 1.3, 4.3, 2, 2.3, 2, 4, 3, 2.7]
        for (i, s) in k.schueler.enumerated() {
            for (j, x) in a.aufgaben.enumerated() { let f = min(1, max(0, q[i] + [0.12, 0, -0.14, 0.03][j])); a.werte[s.id, default: Wert()].punkte[x.id] = (f * x.max * 2).rounded() / 2 }
            if i != 9 { for (j, x) in b.aufgaben.enumerated() { let f = min(1, max(0, q[(i * 5 + 3) % 16] * 0.5 + q[i] * 0.5 + [0.1, -0.05, 0][j])); b.werte[s.id, default: Wert()].punkte[x.id] = (f * x.max * 2).rounded() / 2 } }
            m1.werte[s.id] = Wert(note: n[i]); m2.werte[s.id] = Wert(note: n[(i + 1) % 16] * 0.0 + max(1, n[i] - (i % 3 == 0 ? 0.3 : 0))); r.werte[s.id] = Wert(note: Double(1 + i % 4))
        }
        k.spalten = [a, m1, r, b, m2]
        k.fehlzeiten = [(5, 11, 3, 2, true), (9, 12, 4, 2, false), (9, 11, 17, 4, true), (13, 9, 22, 1, true)].map { Fehlzeit(wer: k.schueler[$0.0].id, datum: tag($0.1, $0.2), stunden: $0.3, entschuldigt: $0.4) }
        return k
    }
}
