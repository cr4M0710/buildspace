// Randnotiz – Kern: Notizen, Zeilen, Zeitangaben, Rechnen, Zusammenführen. Ohne Oberfläche, damit alles testbar ist.
import Foundation

let OFFEN = "\u{2610}\t", FERTIG = "\u{2611}\t", PUNKT = "\u{2022}\t"

struct Stil: Codable, Equatable { var o: Int; var l: Int; var fett: Bool; var kursiv: Bool }
struct Termin: Codable, Equatable { var o: Int; var l: Int; var wann: Date }
struct AufgabeStand: Codable, Equatable { var id: String; var fern: String; var titel: String; var fertig: Bool; var wann: Date? }

/// Stand des iPhone-Abgleichs einer Notiz.
struct Fern: Codable, Equatable {
    var notiz: String?          // Kennung in Apple Notizen
    var basisLokal: [String]?
    var basisFern: [String]?
    var datum: Double?
    var konflikt: [String]?     // Fassung vom iPhone, wenn beide Seiten geändert wurden
    var hinweis: String?
    var liste: String?          // Kennung der Liste in Apple Erinnerungen
    var aufgaben: [AufgabeStand]?
}

struct Notiz: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var name: String
    var farbe: Int
    var text = ""
    var stile: [Stil] = []
    var termine: [Termin] = []
    var ids: [String] = []      // Kennungen der Aufgabenzeilen, in Reihenfolge
    var erstellt = Date()
    var geaendert = Date()
    var archiviert = false
    var geloescht: Date?
    var timerEnde: Date?
    var timerFertig: Bool?
    var abgleich = true
    var fern = Fern()
    var rev = 0                 // steigt bei Änderungen von außen, damit der Editor neu lädt

    var aktiv: Bool { !archiviert && geloescht == nil }
}

struct Zeile: Equatable {
    enum Art { case text, punkt, offen, fertig }
    var art: Art
    var inhalt: String
    var stile: [Stil] = []      // Positionen relativ zum Inhalt
    var termin: Termin?
    var id: String?
    var istAufgabe: Bool { art == .offen || art == .fertig }
    var praefix: String { switch art { case .text: ""; case .punkt: PUNKT; case .offen: OFFEN; case .fertig: FERTIG } }

    /// Inhalt ohne Zeitangabe, so wie er in Apple Erinnerungen steht.
    var titel: String {
        guard let t = termin, t.o >= 0, t.o + t.l <= inhalt.utf16.count else { return inhalt.trimmingCharacters(in: .whitespaces) }
        let s = (inhalt as NSString).replacingCharacters(in: NSRange(location: t.o, length: t.l), with: "")
        return s.replacingOccurrences(of: "  ", with: " ").trimmingCharacters(in: .whitespaces)
    }
}

func artVon(_ s: String) -> Zeile.Art {
    s.hasPrefix(OFFEN) ? .offen : s.hasPrefix(FERTIG) ? .fertig : s.hasPrefix(PUNKT) ? .punkt : .text
}

extension Notiz {
    var zeilen: [Zeile] {
        var aus: [Zeile] = [], pos = 0, k = 0
        for roh in text.components(separatedBy: "\n") {
            let art = artVon(roh), pl = art == .text ? 0 : 2, ns = roh as NSString
            let von = pos + pl, bis = pos + ns.length
            var z = Zeile(art: art, inhalt: ns.substring(from: pl))
            for s in stile {
                let a = max(s.o, von), b = min(s.o + s.l, bis)
                if b > a { z.stile.append(Stil(o: a - von, l: b - a, fett: s.fett, kursiv: s.kursiv)) }
            }
            if let t = termine.first(where: { $0.o >= von && $0.o + $0.l <= bis }) { z.termin = Termin(o: t.o - von, l: t.l, wann: t.wann) }
            if z.istAufgabe { z.id = k < ids.count ? ids[k] : UUID().uuidString; k += 1 }
            aus.append(z); pos = bis + 1
        }
        return aus
    }
    mutating func setze(_ zs: [Zeile]) {
        var t = "", st: [Stil] = [], te: [Termin] = [], id: [String] = []
        for (i, z) in zs.enumerated() {
            if i > 0 { t += "\n" }
            t += z.praefix
            let o = t.utf16.count
            t += z.inhalt
            st += z.stile.map { Stil(o: $0.o + o, l: $0.l, fett: $0.fett, kursiv: $0.kursiv) }
            if let x = z.termin { te.append(Termin(o: x.o + o, l: x.l, wann: x.wann)) }
            if z.istAufgabe { id.append(z.id ?? UUID().uuidString) }
        }
        text = t; stile = st; termine = te; ids = id; rev += 1
    }
    /// Überfällige, noch offene Aufgabe oder abgelaufener Timer.
    func faellig(_ jetzt: Date) -> Bool {
        if timerFertig == true { return true }
        if termine.isEmpty { return false }
        return zeilen.contains { $0.art == .offen && ($0.termin?.wann ?? .distantFuture) <= jetzt }
    }
    var offeneAufgaben: Int { text.components(separatedBy: "\n").filter { $0.hasPrefix(OFFEN) }.count }
    var hatFertige: Bool { text.components(separatedBy: "\n").contains { $0.hasPrefix(FERTIG) } }
    var klartext: String { text.replacingOccurrences(of: "\t", with: " ") }
    var markdown: String {
        "# \(name)\n\n" + zeilen.map { z in
            var s = z.inhalt
            for x in z.stile.sorted(by: { $0.o > $1.o }) {
                let r = NSRange(location: x.o, length: x.l), m = (x.fett ? "**" : "") + (x.kursiv ? "*" : "")
                s = (s as NSString).replacingCharacters(in: r, with: m + (s as NSString).substring(with: r) + String(m.reversed()))
            }
            switch z.art { case .text: return s; case .punkt: return "- " + s; case .offen: return "- [ ] " + s; case .fertig: return "- [x] " + s }
        }.joined(separator: "\n") + "\n"
    }
}

// MARK: Zeitangaben („Mama anrufen morgen 17 Uhr“)

enum Zeitfinder {
    private static let tag = #"(heute|morgen|übermorgen|today|tomorrow|(?:(?:am|nächsten|kommenden|on)\s+)?(?:montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonnabend|sonntag|monday|tuesday|wednesday|thursday|friday|saturday|sunday|(?-i:Mo|Di|Mi|Do|Fr|Sa|So)\.?)|(?:am\s+)?\d{1,2}\.\s?\d{1,2}\.(?:\s?\d{4}|\d{2})?)"#
    private static let zeit = #"(?:(?:um|at|ab|gegen)\s+)?(?:(\d{1,2}):(\d{2})(?:\s*(uhr|am|pm)\b)?|(\d{1,2})\.(\d{2})\s*uhr\b|(\d{1,2})\s*(uhr|am|pm)\b(?:\s+(\d{2})\b)?)"#
    private static func re(_ s: String) -> NSRegularExpression { try! NSRegularExpression(pattern: s, options: .caseInsensitive) }
    private static let rel = re(#"\bin\s+(\d{1,3}|einer\s+halben|einer|einem|zwei|drei)\s*(minuten|minute|min|stunden|stunde|std|h|tagen|tag|wochen|woche)\b\.?"#)
    private static let tagZeit = re(#"(?<![\w.])"# + tag + #",?\s+"# + zeit)
    private static let zeitTag = re(#"(?<![\w.:,])"# + zeit + #",?\s+"# + tag + #"(?!\w)"#)
    private static let tagLage = re(#"(?<![\w.])"# + tag + #"\s+(früh|vormittag|mittag|nachmittag|abend)\b"#)
    private static let nurZeit = re(#"(?<![\w.:,])"# + zeit + #"(?![\w:])"#)
    private static let wochentage = ["so": 1, "su": 1, "mo": 2, "di": 3, "tu": 3, "mi": 4, "we": 4, "do": 5, "th": 5, "fr": 6, "sa": 7]

    static func finde(_ s: String, jetzt: Date = Date(), kal: Calendar = .current) -> (NSRange, Date)? {
        let ns = s as NSString, alles = NSRange(location: 0, length: ns.length)
        func g(_ m: NSTextCheckingResult, _ i: Int) -> String? { let r = m.range(at: i); return r.location == NSNotFound ? nil : ns.substring(with: r).lowercased() }
        func uhr(_ m: NSTextCheckingResult, _ i: Int) -> (Int, Int)? {
            var h = 0, min = 0, zusatz: String?
            if let a = g(m, i) { h = Int(a)!; min = Int(g(m, i + 1)!)!; zusatz = g(m, i + 2) }
            else if let a = g(m, i + 3) { h = Int(a)!; min = Int(g(m, i + 4)!)! }
            else if let a = g(m, i + 5) { h = Int(a)!; zusatz = g(m, i + 6); if zusatz == "uhr", let b = g(m, i + 7), let c = Int(b), c < 60 { min = c } }
            else { return nil }
            if zusatz == "pm", h < 12 { h += 12 }
            if zusatz == "am", h == 12 { h = 0 }
            if h == 24, min == 0 { h = 0 }
            return h < 24 && min < 60 ? (h, min) : nil
        }
        func bau(_ t: String, _ u: (Int, Int)) -> Date? {
            func um(_ d: Date) -> Date? { kal.date(bySettingHour: u.0, minute: u.1, second: 0, of: d) }
            func plus(_ n: Int) -> Date? { kal.date(byAdding: .day, value: n, to: jetzt).flatMap(um) }
            switch t { case "heute", "today": return um(jetzt); case "morgen", "tomorrow": return plus(1); case "übermorgen": return plus(2); default: break }
            let zahlen = t.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
            if zahlen.count >= 2 {
                var c = kal.dateComponents([.year], from: jetzt)
                c.day = zahlen[0]; c.month = zahlen[1]; c.hour = u.0; c.minute = u.1
                if zahlen.count > 2 { c.year = zahlen[2] < 100 ? 2000 + zahlen[2] : zahlen[2] }
                guard c.isValidDate(in: kal), let d = kal.date(from: c) else { return nil }
                if zahlen.count == 2, d < jetzt { c.year! += 1; return kal.date(from: c) }
                return d
            }
            let wort = t.split(separator: " ").last.map(String.init) ?? t
            guard let w = wochentage[String(wort.prefix(2))] else { return nil }
            let diff = (w - kal.component(.weekday, from: jetzt) + 7) % 7
            guard let d = plus(diff) else { return nil }
            return d > jetzt ? d : plus(diff + 7)
        }
        if let m = rel.firstMatch(in: s, range: alles) {
            let z = g(m, 1)!, e = g(m, 2)!
            var n = Double(z) ?? 1
            if z.contains("halben") { n = 0.5 } else if z == "zwei" { n = 2 } else if z == "drei" { n = 3 }
            let sek: Double = e.hasPrefix("m") ? 60 : e.hasPrefix("t") ? 86400 : e.hasPrefix("w") ? 604800 : 3600
            return (m.range, jetzt.addingTimeInterval(n * sek))
        }
        if let m = tagZeit.firstMatch(in: s, range: alles), let u = uhr(m, 2), let d = bau(g(m, 1)!, u) { return (m.range, d) }
        if let m = zeitTag.firstMatch(in: s, range: alles), let u = uhr(m, 1), let d = bau(g(m, 9)!, u) { return (m.range, d) }
        if let m = tagLage.firstMatch(in: s, range: alles) {
            let h = ["früh": 7, "vormittag": 10, "mittag": 12, "nachmittag": 15, "abend": 18][g(m, 2)!]!
            if let d = bau(g(m, 1)!, (h, 0)) { return (m.range, d) }
        }
        if let m = nurZeit.firstMatch(in: s, range: alles), let u = uhr(m, 1), let d = bau("heute", u) {
            return (m.range, d > jetzt ? d : kal.date(byAdding: .day, value: 1, to: d)!)
        }
        return nil
    }
    static func kurz(_ d: Date, jetzt: Date = Date(), kal: Calendar = .current) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "de_DE"); f.timeZone = kal.timeZone
        let tage = kal.dateComponents([.day], from: kal.startOfDay(for: jetzt), to: kal.startOfDay(for: d)).day ?? 0
        f.dateFormat = tage == 0 ? "HH:mm" : (1...6).contains(tage) ? "EE HH:mm" : "d.M. HH:mm"
        return f.string(from: d)
    }
    /// Feste Angabe, die sich eindeutig wieder einlesen lässt.
    static func fest(_ d: Date, kal: Calendar = .current) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "de_DE"); f.timeZone = kal.timeZone; f.dateFormat = "d.M.yyyy HH:mm"
        return f.string(from: d)
    }
}

// MARK: Rechnen („3*28=“)

struct Rechner {
    private var z: [Character], i = 0
    private init(_ s: String) { z = Array(s.filter { $0 != " " }) }

    /// Rechnet den Ausdruck am Ende des Textes aus. nil, wenn dort keiner steht.
    static func ergebnis(vor s: String) -> String? {
        let erlaubt = Set("0123456789.,+-−*/×÷·:()%^ ")
        var teil = String(s.reversed().prefix { erlaubt.contains($0) }.reversed())
        // „Klasse 7: 24-3“: Ein Doppelpunkt mit Abstand nur dahinter beschriftet, er teilt nicht.
        if let r = teil.range(of: #"(?<! ):\s"#, options: [.regularExpression, .backwards]) ?? teil.range(of: #"^\s*:"#, options: .regularExpression) { teil = String(teil[r.upperBound...]) }
        teil = teil.trimmingCharacters(in: .whitespaces)
        guard teil.contains(where: { $0.isNumber }), teil.dropFirst().contains(where: { "+-−*/×÷·:^%".contains($0) }) else { return nil }
        var r = Rechner(teil)
        guard let w = r.summe(), r.i == r.z.count, w.isFinite, abs(w) < 1e15 else { return nil }
        let f = NumberFormatter(); f.locale = Locale(identifier: "de_DE"); f.numberStyle = .decimal; f.usesGroupingSeparator = false
        f.maximumFractionDigits = 6; f.roundingMode = .halfEven
        return f.string(from: NSNumber(value: w == 0 ? 0 : w))
    }
    private mutating func nimm(_ c: String) -> Character? { if i < z.count, c.contains(z[i]) { i += 1; return z[i - 1] }; return nil }
    private mutating func summe() -> Double? {
        guard var a = produkt() else { return nil }
        while let op = nimm("+-−") { guard let b = produkt() else { return nil }; a = op == "+" ? a + b : a - b }
        return a
    }
    private mutating func produkt() -> Double? {
        guard var a = vorzeichen() else { return nil }
        while let op = nimm("*×·/÷:") {
            guard let b = vorzeichen() else { return nil }
            if "*×·".contains(op) { a *= b } else { if b == 0 { return nil }; a /= b }
        }
        return a
    }
    private mutating func vorzeichen() -> Double? { if nimm("-−") != nil { return vorzeichen().map { -$0 } }; return potenz() }
    private mutating func potenz() -> Double? {
        guard var a = atom() else { return nil }
        while nimm("%") != nil { a /= 100 }
        if nimm("^") != nil { guard let b = vorzeichen() else { return nil }; return pow(a, b) }
        return a
    }
    private mutating func atom() -> Double? {
        if nimm("(") != nil { guard let a = summe(), nimm(")") != nil else { return nil }; return a }
        var s = ""
        while i < z.count, z[i].isNumber || z[i] == "." || z[i] == "," { s.append(z[i]); i += 1 }
        if s.isEmpty { return nil }
        if s.contains(",") { s = s.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".") }
        else if s.range(of: #"^\d{1,3}(\.\d{3})+$"#, options: .regularExpression) != nil { s = s.replacingOccurrences(of: ".", with: "") }
        return Double(s)
    }
}

// MARK: Diktat – Zwischenstände zusammensetzen

/// Die Erkennung auf dem Gerät beginnt nach einer Sprechpause von vorn. Hier bleibt das bereits Gesagte erhalten.
struct Mitschrift {
    private var teile: [String] = [], letzt = ""
    mutating func neu(_ t: String) -> String {
        if !letzt.isEmpty, t.count * 2 < letzt.count, !letzt.lowercased().hasPrefix(t.lowercased().prefix(6)) { teile.append(letzt) }
        if !t.isEmpty { letzt = t }
        return (teile + [letzt]).joined(separator: " ")
    }
}

// MARK: Abgleich – Zusammenführen ohne Zugriff auf Apple-Apps

struct FernAufgabe: Equatable { var fern: String; var titel: String; var fertig: Bool; var wann: Date? }
struct AufgabenPlan {
    var zeilen: [Zeile]
    var anlegen: [Zeile] = []
    var aendern: [FernAufgabe] = []
    var loeschen: [String] = []
}

private func gleich(_ a: Date?, _ b: Date?) -> Bool {
    if let a, let b { return abs(a.timeIntervalSince(b)) < 60 }
    return a == nil && b == nil
}

/// Führt Aufgabenzeilen mit Apple Erinnerungen zusammen. `basis` ist der Stand nach dem letzten Abgleich.
func aufgabenZusammen(_ zeilen: [Zeile], basis: [AufgabeStand], fern: [FernAufgabe]) -> AufgabenPlan {
    var plan = AufgabenPlan(zeilen: [])
    let proID = Dictionary(basis.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    let proFern = Dictionary(fern.map { ($0.fern, $0) }, uniquingKeysWith: { a, _ in a })
    var gesehen = Set<String>()
    for z in zeilen {
        guard z.istAufgabe else { plan.zeilen.append(z); continue }
        guard let b = proID[z.id ?? ""] else {
            plan.zeilen.append(z)
            if !z.titel.isEmpty { plan.anlegen.append(z) }
            continue
        }
        gesehen.insert(b.fern)
        let fertig = z.art == .fertig
        let lokalNeu = z.titel != b.titel || fertig != b.fertig || !gleich(z.termin?.wann, b.wann)
        guard let f = proFern[b.fern] else {
            // Auf dem iPhone gelöscht: hier auch entfernen, außer sie wurde hier gerade geändert.
            if lokalNeu { plan.zeilen.append(z); if !z.titel.isEmpty { plan.anlegen.append(z) } }
            continue
        }
        let titel = z.titel != b.titel ? z.titel : f.titel
        let fert = fertig != b.fertig ? fertig : f.fertig
        let wann = !gleich(z.termin?.wann, b.wann) ? z.termin?.wann : f.wann
        var neu = z
        if titel != z.titel || !gleich(wann, z.termin?.wann) {
            var angabe: String?
            if let w = wann { angabe = gleich(w, z.termin?.wann) ? (z.inhalt as NSString).substring(with: NSRange(location: z.termin!.o, length: z.termin!.l)) : Zeitfinder.fest(w) }
            neu = Zeile(art: z.art, inhalt: titel, id: z.id)
            if let a = angabe, let w = wann {
                neu.inhalt = titel.isEmpty ? a : titel + " " + a
                neu.termin = Termin(o: neu.inhalt.utf16.count - a.utf16.count, l: a.utf16.count, wann: w)
            }
        }
        neu.art = fert ? .fertig : .offen
        plan.zeilen.append(neu)
        if titel != f.titel || fert != f.fertig || !gleich(wann, f.wann) { plan.aendern.append(FernAufgabe(fern: f.fern, titel: titel, fertig: fert, wann: wann)) }
    }
    for b in basis where !gesehen.contains(b.fern) && proFern[b.fern] != nil { plan.loeschen.append(b.fern) }
    let bekannt = Set(basis.map(\.fern))
    for f in fern where !bekannt.contains(f.fern) && !f.fertig {
        var z = Zeile(art: .offen, inhalt: f.titel, id: "neu:" + f.fern)
        if let w = f.wann { let a = Zeitfinder.fest(w); z.inhalt += " " + a; z.termin = Termin(o: z.inhalt.utf16.count - a.utf16.count, l: a.utf16.count, wann: w) }
        plan.zeilen.append(z)
    }
    return plan
}

/// Übernimmt geänderte Textzeilen vom iPhone, ohne die Aufgabenzeilen dazwischen zu verschieben.
func textUebernehmen(_ neu: [Zeile], in alt: [Zeile]) -> [Zeile] {
    let altText = alt.enumerated().filter { !$0.element.istAufgabe }
    let a = altText.map { Schreib.kodiert($0.element) }, b = neu.map { Schreib.kodiert($0) }
    let d = b.difference(from: a)
    let weg = Set(d.removals.map { c -> Int in if case .remove(let o, _, _) = c { return o }; return -1 })
    let dazu = Set(d.insertions.map { c -> Int in if case .insert(let o, _, _) = c { return o }; return -1 })
    let entfernt = Set(weg.map { altText[$0].offset })
    let bleibt = altText.indices.filter { !weg.contains($0) }.map { altText[$0].offset }
    var aus: [Zeile] = [], voll = 0, k = 0
    for j in neu.indices {
        if dazu.contains(j) {
            // An der Stelle einer gelöschten Zeile einfügen, damit eine Bearbeitung an ihrem Platz bleibt.
            var v = voll
            while v < alt.count, alt[v].istAufgabe { v += 1 }
            if v < alt.count, entfernt.contains(v) { aus += alt[voll..<v]; voll = v + 1 }
            aus.append(neu[j]); continue
        }
        let ziel = bleibt[k]; k += 1
        while voll < ziel { if !entfernt.contains(voll) { aus.append(alt[voll]) }; voll += 1 }
        aus.append(alt[ziel]); voll = ziel + 1
    }
    while voll < alt.count { if !entfernt.contains(voll) { aus.append(alt[voll]) }; voll += 1 }
    return aus
}

/// Übersetzung zwischen Textzeilen und dem HTML von Apple Notizen.
enum Schreib {
    static func sicher(_ s: String) -> String { s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;") }
    static func innen(_ z: Zeile) -> String {
        let ns = z.inhalt as NSString; var aus = "", p = 0
        for s in z.stile.sorted(by: { $0.o < $1.o }) where s.o >= p && s.o + s.l <= ns.length && (s.fett || s.kursiv) {
            aus += sicher(ns.substring(with: NSRange(location: p, length: s.o - p)))
            aus += (s.fett ? "<b>" : "") + (s.kursiv ? "<i>" : "") + sicher(ns.substring(with: NSRange(location: s.o, length: s.l))) + (s.kursiv ? "</i>" : "") + (s.fett ? "</b>" : "")
            p = s.o + s.l
        }
        return aus + sicher(ns.substring(from: p))
    }
    static func kodiert(_ z: Zeile) -> String { (z.art == .punkt ? "<li>" : "") + innen(z) }
    static func html(name: String, _ zs: [Zeile]) -> String {
        var s = "<div><h1>\(sicher(name))</h1></div>", liste = false
        for z in zs {
            if z.art == .punkt { if !liste { s += "<ul>"; liste = true }; s += "<li>\(innen(z))</li>"; continue }
            if liste { s += "</ul>"; liste = false }
            s += z.inhalt.isEmpty ? "<div><br></div>" : "<div>\(innen(z))</div>"
        }
        return s + (liste ? "</ul>" : "")
    }
    /// Erste Zeile ist der Name. nil, wenn die Notiz Inhalte hat, die hier nicht darstellbar sind.
    static func lies(_ html: String) -> [Zeile]? {
        let klein = html.lowercased()
        for x in ["<img", "<table", "<object", "<video", "<audio"] where klein.contains(x) { return nil }
        var zs: [Zeile] = [], text = "", stile: [Stil] = [], fett = 0, kursiv = 0, punkt = false, offen = false
        func ende(_ zwang: Bool = false) {
            if !offen && !zwang { return }
            var t = text, st = stile
            while t.hasSuffix(" ") { t.removeLast() }
            st = st.compactMap { let l = min($0.l, t.utf16.count - $0.o); return l > 0 ? Stil(o: $0.o, l: l, fett: $0.fett, kursiv: $0.kursiv) : nil }
            zs.append(Zeile(art: punkt ? .punkt : .text, inhalt: t, stile: st)); text = ""; stile = []; offen = false
        }
        var rest = Substring(html.replacingOccurrences(of: "\n", with: ""))
        while !rest.isEmpty {
            if rest.first == "<", let e = rest.firstIndex(of: ">") {
                let roh = rest[rest.index(after: rest.startIndex)..<e].lowercased()
                rest = rest[rest.index(after: e)...]
                let n = String(roh.split(whereSeparator: { $0 == " " || $0 == "/" }).first ?? ""), zu = roh.hasPrefix("/")
                switch n {
                case "b", "strong": fett = max(0, fett + (zu ? -1 : 1))
                case "i", "em": kursiv = max(0, kursiv + (zu ? -1 : 1))
                case "br": ende(true)
                case "li": ende(); punkt = !zu; if !zu { offen = true }
                case "div", "p", "h1", "h2", "h3", "ul", "ol": ende()
                default: break
                }
            } else {
                let e = rest.dropFirst().firstIndex(of: "<") ?? rest.endIndex
                var t = String(rest[..<e]); rest = rest[e...]
                for (a, b) in [("&nbsp;", " "), ("\u{a0}", " "), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&amp;", "&")] { t = t.replacingOccurrences(of: a, with: b) }
                if t.isEmpty { continue }
                if fett > 0 || kursiv > 0 {
                    let o = text.utf16.count
                    if let l = stile.last, l.o + l.l == o, l.fett == (fett > 0), l.kursiv == (kursiv > 0) { stile[stile.count - 1].l += t.utf16.count }
                    else { stile.append(Stil(o: o, l: t.utf16.count, fett: fett > 0, kursiv: kursiv > 0)) }
                }
                text += t; offen = true
            }
        }
        ende()
        if let e = zs.first { zs[0] = Zeile(art: .text, inhalt: e.inhalt) }
        return zs
    }
}

struct Vorlage: Identifiable { let id: String; let symbol: String; let text: String }
let VORLAGEN = [
    Vorlage(id: "Stunde", symbol: "book", text: "Klasse: \nThema: \n\n\(PUNKT)Einstieg: \n\(PUNKT)Erarbeitung: \n\(PUNKT)Sicherung: \n\n\(OFFEN)Material kopieren\n\(OFFEN)Hausaufgabe eintragen"),
    Vorlage(id: "Elterngespräch", symbol: "person.2", text: "Mit: \nWann: \n\n\(PUNKT)Stärken: \n\(PUNKT)Anliegen: \n\(PUNKT)Vereinbart: \n\n\(OFFEN)Gespräch dokumentieren"),
    Vorlage(id: "Konferenz", symbol: "text.bubble", text: "Thema: \n\n\(PUNKT)Punkt 1: \n\(PUNKT)Beschluss: \n\n\(OFFEN)Mein Auftrag: "),
    Vorlage(id: "Packliste", symbol: "bag", text: "\(OFFEN)Ladekabel\n\(OFFEN)Trinkflasche\n\(OFFEN)Schlüssel\n\(OFFEN)"),
    Vorlage(id: "Einkauf", symbol: "cart", text: "\(OFFEN)Milch\n\(OFFEN)Brot\n\(OFFEN)")
]
