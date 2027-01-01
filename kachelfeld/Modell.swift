// Kachelfeld – Apps finden, Seiten und Ordner, automatisches Ordnen, Rechnen.
import AppKit
import SwiftUI
import Carbon.HIToolbox

struct Programm: Equatable { let pfad: String, name: String, kennung: String, art: String, zeichen: String?, dazu: Date? }
struct Platz: Codable, Equatable, Identifiable { var id: String; var name = ""; var apps: [String]? = nil
    var istOrdner: Bool { apps != nil }; static func ordner(_ n: String, _ a: [String]) -> Platz { Platz(id: "o:" + UUID().uuidString, name: n, apps: a) } }

struct Einst: Codable, Equatable {
    var seiten: [[Platz]] = [], dichte = 1, namen = 0, symbole = 0, symbolFarbe: UInt32 = 0x23508A
    var grund = 0, grundFarbe: UInt32 = 0x14161B, dunkel = 0.28, zaehler = false, zuletztAn = true
    var zuletzt: [String] = [], versteckt: [String] = []
    var ecke = 0, geste = true, taste = 0, begruesst = false
    var frueher: [[Platz]]? = nil            // Anordnung vor dem automatischen Ordnen
    static let raster = [(9, 6), (7, 5), (6, 4)]
    var spalten: Int { Self.raster[min(max(dichte, 0), 2)].0 }; var zeilen: Int { Self.raster[min(max(dichte, 0), 2)].1 }; var fach: Int { spalten * zeilen }
}
let TASTEN: [(String, Int?, Int)] = [("⌃⌥K", kVK_ANSI_K, controlKey | optionKey), ("⌥ Leertaste", kVK_Space, optionKey), ("⌃⌥ Leertaste", kVK_Space, controlKey | optionKey), ("F4", kVK_F4, 0), ("Keine", nil, 0)]
let ECKEN = ["Keine", "Oben links", "Oben rechts", "Unten links", "Unten rechts"]

@MainActor enum Lager {
    static var s: Ablage<Einst>!; static var bestand: [String: Programm] = [:]; static var fertig: () -> Void = {}
    static func los(probe: Bool) { s = Ablage("Kachelfeld", probe: probe, vorgabe: Einst()); einlesen() }
    static func name(_ p: String) -> String { bestand[p]?.name ?? anzeigeName(p) }

    /// Sucht alle Apps. Läuft nebenher, damit das Öffnen nie wartet.
    static func einlesen(_ danach: @escaping @MainActor () -> Void = {}) {
        DispatchQueue.global(qos: .userInitiated).async { let l = suche(); DispatchQueue.main.async { MainActor.assumeIsolated { let n = Dictionary(l.map { ($0.pfad, $0) }, uniquingKeysWith: { a, _ in a }); if n != bestand { bestand = n; abgleich(); fertig() }; danach() } } }
    }
    nonisolated static func suche() -> [Programm] {
        let f = FileManager.default; var l: [String] = ["/System/Library/CoreServices/Finder.app", "/Applications/Safari.app"].filter { f.fileExists(atPath: $0) }
        func geh(_ o: String, _ tief: Int) { for n in (try? f.contentsOfDirectory(atPath: o)) ?? [] where !n.hasPrefix(".") { let p = o + "/" + n; if n.hasSuffix(".app") { if !l.contains(p) { l.append(p) } } else if tief > 0 { var d: ObjCBool = false; if f.fileExists(atPath: p, isDirectory: &d), d.boolValue { geh(p, tief - 1) } } } }
        for o in ["/Applications", "/System/Applications", NSHomeDirectory() + "/Applications"] { geh(o, 2) }
        var da = Set<String>(), z: [Programm] = []
        for p in l { let u = URL(fileURLWithPath: p).resolvingSymlinksInPath(), b = Bundle(url: u), k = b?.bundleIdentifier ?? p; guard da.insert(k).inserted, k != Bundle.main.bundleIdentifier, b?.object(forInfoDictionaryKey: "LSUIElement") as? Bool != true || p.hasPrefix("/Applications") else { continue }
            let n = anzeigeName(p); z.append(Programm(pfad: p, name: n, kennung: k, art: Ordnung.art(k, n, b?.object(forInfoDictionaryKey: "LSApplicationCategoryType") as? String ?? "", p), zeichen: Symbolstil.zeichen[k], dazu: (try? f.attributesOfItem(atPath: u.path)[.creationDate]) as? Date)) }
        return z.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
    /// Neue Apps kommen ans Ende, gelöschte fallen heraus. Die eigene Reihenfolge bleibt.
    static func abgleich() {
        var e = s.e; let weg = Set(e.versteckt); var da = Set<String>()
        e.seiten = e.seiten.map { $0.compactMap { p in var p = p
            if let a = p.apps { p.apps = a.filter { bestand[$0] != nil && !weg.contains($0) && da.insert($0).inserted }; return p.apps!.isEmpty ? nil : p }
            return bestand[p.id] != nil && !weg.contains(p.id) && da.insert(p.id).inserted ? p : nil } }
        let neu = bestand.values.filter { !da.contains($0.pfad) && !weg.contains($0.pfad) }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }.map { Platz(id: $0.pfad) }
        if e.seiten.isEmpty { e.seiten = [neu] } else { e.seiten[e.seiten.count - 1] += neu }
        e.seiten = fuelle(e.seiten, e.fach); s.e = e
    }
    /// Was nicht auf eine Seite passt, rückt auf die nächste.
    static func fuelle(_ s: [[Platz]], _ n: Int) -> [[Platz]] { var z: [[Platz]] = [], rest: [Platz] = []; for x in s { var a = rest + x; rest = []; if a.count > n { rest = Array(a[n...]); a = Array(a[..<n]) }; if !a.isEmpty { z.append(a) } }; while !rest.isEmpty { z.append(Array(rest.prefix(n))); rest = Array(rest.dropFirst(n)) }; return z.isEmpty ? [[]] : z }
    static func dichte(_ d: Int) { var e = s.e; e.dichte = d; e.seiten = fuelle([e.seiten.flatMap { $0 }], e.fach); s.e = e }
    static func benutzt(_ p: String) { guard bestand[p] != nil, p != "/System/Library/CoreServices/Finder.app" else { return }; var z = s.e.zuletzt.filter { $0 != p }; z.insert(p, at: 0); s.e.zuletzt = Array(z.prefix(14)) }
    static func finde(_ t: String) -> [String] {
        let q = glatt(t); guard !q.isEmpty else { return [] }; let z = s.e.zuletzt
        return bestand.values.compactMap { a -> (String, Int)? in let n = glatt(a.name), w = n.split { !$0.isLetter && !$0.isNumber }; var p = 0
            if n == q { p = 100 } else if n.hasPrefix(q) { p = 80 } else if w.contains(where: { $0.hasPrefix(q) }) { p = 60 } else if String(w.compactMap(\.first)).hasPrefix(q), q.count > 1 { p = 50 } else if n.contains(q), q.count > 1 { p = 40 } else if glatt((a.pfad as NSString).lastPathComponent).hasPrefix(q) { p = 30 } else { return nil }
            if let i = z.firstIndex(of: a.pfad) { p += 14 - i }; return (a.pfad, p) }.sorted { $0.1 != $1.1 ? $0.1 > $1.1 : name($0.0) < name($1.0) }.map(\.0)
    }
    private static func glatt(_ t: String) -> String { t.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: .current).trimmingCharacters(in: .whitespaces) }
    /// Vorschlag fürs Ordnen: nach Zweck gruppiert, zuletzt benutzte Apps bleiben auf Wunsch frei.
    static func vorschlag(frei: Bool) -> (lose: [String], gruppen: [Platz]) {
        let weg = Set(s.e.versteckt), lose = frei ? Array(s.e.zuletzt.filter { bestand[$0] != nil && !weg.contains($0) }.prefix(s.e.spalten)) : [], rest = bestand.values.filter { !lose.contains($0.pfad) && !weg.contains($0.pfad) }
        let g = Dictionary(grouping: rest, by: \.art).map { ($0.key, $0.value.map(\.pfad).sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending }) }.sorted { (Ordnung.reihe.firstIndex(of: $0.0) ?? 99) < (Ordnung.reihe.firstIndex(of: $1.0) ?? 99) }
        return (lose + g.filter { $0.1.count == 1 }.flatMap(\.1), g.filter { $0.1.count > 1 }.map { Platz.ordner($0.0, $0.1) })
    }
    static func ordne(_ v: (lose: [String], gruppen: [Platz])) { var e = s.e; e.frueher = e.seiten; e.seiten = fuelle([v.lose.map { Platz(id: $0) } + v.gruppen], e.fach); s.e = e }
    static func ordnenZurueck() { guard let f = s.e.frueher else { return }; s.e.seiten = f; s.e.frueher = nil; abgleich() }
}

enum Ordnung {
    static let reihe = ["Produktivität", "Kommunikation", "Kreativ", "Medien", "Lernen und Lesen", "Alltag", "Spiele", "Entwicklung", "Dienstprogramme", "Weitere"]
    private static let fest: [String: String] = ["com.apple.mail": "Kommunikation", "com.apple.MobileSMS": "Kommunikation", "com.apple.FaceTime": "Kommunikation", "com.apple.AddressBook": "Kommunikation", "com.apple.mobilephone": "Kommunikation", "com.microsoft.teams2": "Kommunikation", "com.microsoft.Outlook": "Kommunikation", "us.zoom.xos": "Kommunikation", "com.apple.Safari": "Produktivität", "com.google.Chrome": "Produktivität", "org.mozilla.firefox": "Produktivität", "com.apple.finder": "Dienstprogramme", "com.apple.systempreferences": "Dienstprogramme", "com.apple.AppStore": "Dienstprogramme", "com.apple.Photos": "Kreativ", "com.apple.PhotoBooth": "Kreativ", "com.apple.freeform": "Kreativ", "com.apple.iMovieApp": "Kreativ", "com.apple.garageband10": "Kreativ", "com.apple.Preview": "Produktivität", "com.apple.TextEdit": "Produktivität", "com.apple.Home": "Alltag", "com.apple.Maps": "Alltag", "com.apple.weather": "Alltag", "com.apple.clock": "Alltag", "com.apple.findmy": "Alltag", "com.apple.stocks": "Alltag", "com.apple.journal": "Alltag", "com.apple.calculator": "Dienstprogramme", "com.apple.Dictionary": "Lernen und Lesen", "com.apple.iBooksX": "Lernen und Lesen", "com.apple.Chess": "Spiele", "com.apple.games": "Spiele", "com.apple.VoiceMemos": "Medien", "com.apple.QuickTimePlayerX": "Medien", "com.goodnotesapp.x": "Lernen und Lesen", "com.spotify.client": "Medien", "com.apple.dt.Xcode": "Entwicklung", "com.apple.Passwords": "Dienstprogramme", "com.apple.ScreenContinuity": "Dienstprogramme", "com.apple.podcasts": "Medien", "com.apple.Music": "Medien", "com.apple.TV": "Medien", "com.microsoft.edgemac": "Produktivität"]
    private static let klasse: [(String, String)] = [("games", "Spiele"), ("productivity", "Produktivität"), ("business", "Produktivität"), ("finance", "Produktivität"), ("graphics", "Kreativ"), ("photography", "Kreativ"), ("video", "Medien"), ("music", "Medien"), ("entertainment", "Medien"), ("social", "Kommunikation"), ("developer", "Entwicklung"), ("education", "Lernen und Lesen"), ("reference", "Lernen und Lesen"), ("news", "Lernen und Lesen"), ("books", "Lernen und Lesen"), ("utilities", "Dienstprogramme"), ("travel", "Alltag"), ("weather", "Alltag"), ("lifestyle", "Alltag"), ("food", "Alltag"), ("health", "Alltag"), ("medical", "Alltag"), ("sports", "Alltag")]
    private static let worte: [(String, String)] = [("chrome", "Produktivität"), ("python", "Entwicklung"), ("idle", "Entwicklung"), ("shell", "Entwicklung"), ("arduino", "Entwicklung"), ("chat", "Kommunikation"), ("messenger", "Kommunikation"), ("whatsapp", "Kommunikation"), ("signal", "Kommunikation"), ("mail", "Kommunikation"), ("code", "Entwicklung"), ("git", "Entwicklung"), ("terminal", "Entwicklung"), ("studio", "Kreativ"), ("design", "Kreativ"), ("photo", "Kreativ"), ("foto", "Kreativ"), ("slicer", "Kreativ"), ("laser", "Kreativ"), ("player", "Medien"), ("vlc", "Medien"), ("musik", "Medien"), ("browser", "Produktivität"), ("office", "Produktivität"), ("word", "Produktivität"), ("excel", "Produktivität"), ("note", "Produktivität"), ("claude", "Produktivität"), ("gpt", "Produktivität"), ("steam", "Spiele"), ("game", "Spiele")]
    static func art(_ k: String, _ n: String, _ t: String, _ p: String) -> String {
        if let f = fest[k] { return f }; if p.contains("/Utilities/") { return "Dienstprogramme" }
        let c = t.replacingOccurrences(of: "public.app-category.", with: ""); if !c.isEmpty, let x = klasse.first(where: { c.contains($0.0) }) { return x.1 }
        let l = n.lowercased(); return worte.first { l.contains($0.0) }?.1 ?? "Weitere"
    }
}

/// Kleiner Rechner für das Suchfeld: + − × ÷ ^ %, Klammern, deutsches Komma.
struct Rechner {
    private var z: [Character], i = 0, tiefe = 0
    private init(_ t: String) { z = Array(t) }
    static func rechne(_ t: String) -> String? {
        let s = t.lowercased().replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "×", with: "*").replacingOccurrences(of: "·", with: "*").replacingOccurrences(of: "÷", with: "/").replacingOccurrences(of: ":", with: "/").replacingOccurrences(of: "−", with: "-").replacingOccurrences(of: "x", with: "*").replacingOccurrences(of: ",", with: ".").replacingOccurrences(of: "²", with: "^2").replacingOccurrences(of: "³", with: "^3")
        guard s.count < 200, s.dropFirst().contains(where: { "+-*/^%".contains($0) }) || s.hasPrefix("√"), s.allSatisfy({ "0123456789.+-*/^%()√π".contains($0) }) else { return nil }
        var r = Rechner(s); guard let w = r.summe(), r.i == r.z.count, w.isFinite else { return nil }
        let f = NumberFormatter(); f.locale = Locale(identifier: "de_DE"); f.numberStyle = abs(w) >= 1e15 || (w != 0 && abs(w) < 1e-9) ? .scientific : .decimal; f.maximumFractionDigits = 10; return f.string(from: NSNumber(value: (w * 1e12).rounded().isFinite && abs(w) < 1e3 ? (w * 1e12).rounded() / 1e12 : w))
    }
    private mutating func nimm(_ c: Character) -> Bool { if i < z.count, z[i] == c { i += 1; return true }; return false }
    private mutating func summe() -> Double? { guard var a = produkt() else { return nil }; while true { if nimm("+") { guard let b = produkt() else { return nil }; a += b } else if nimm("-") { guard let b = produkt() else { return nil }; a -= b } else { return a } } }
    private mutating func produkt() -> Double? { guard var a = vorzeichen() else { return nil }; while true { if nimm("*") { guard let b = vorzeichen() else { return nil }; a *= b } else if nimm("/") { guard let b = vorzeichen(), b != 0 else { return nil }; a /= b } else { return a } } }
    private mutating func vorzeichen() -> Double? { if nimm("-") { return vorzeichen().map { -$0 } }; _ = nimm("+"); return potenz() }
    private mutating func potenz() -> Double? { guard let a = wert() else { return nil }; if nimm("^") { guard let b = vorzeichen() else { return nil }; return pow(a, b) }; return a }
    private mutating func wert() -> Double? { tiefe += 1; defer { tiefe -= 1 }; guard tiefe < 60 else { return nil }; var v: Double
        if nimm("√") { guard let a = wert(), a >= 0 else { return nil }; return a.squareRoot() }
        if nimm("π") { v = .pi } else if nimm("(") { guard let a = summe(), nimm(")") else { return nil }; v = a }
        else { let a = i; while i < z.count, z[i].isNumber || z[i] == "." { i += 1 }; guard let d = Double(String(z[a..<i])) else { return nil }; v = d }
        while nimm("%") { v /= 100 }; return v }
}
