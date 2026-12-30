// Randnotiz – automatische Prüfungen ohne Oberfläche.
import AppKit
import CryptoKit

@MainActor enum Selbsttest {
    static var gut = 0, schlecht = 0
    static func pruef(_ n: String, _ ok: Bool, _ x: Any = "") { if ok { gut += 1 } else { schlecht += 1; print("FEHLER \(n) \(x)") } }

    static func los() -> Bool {
        zeiten(); rechnen(); zeilen(); aufgaben(); text(); html(); editor(); ablage(); geometrie(); diktat()
        print("Selbsttest: \(gut) gut, \(schlecht) schlecht"); return schlecht == 0
    }
    static func zeiten() {
        var k = Calendar(identifier: .gregorian); k.timeZone = TimeZone(identifier: "Europe/Berlin")!; k.locale = Locale(identifier: "de_DE")
        let f = DateFormatter(); f.timeZone = k.timeZone; f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH:mm"
        let j = f.date(from: "2026-12-30 15:08")!      // ein Mittwoch
        for (t, e, a) in [("Mama anrufen morgen 17 Uhr", "2026-12-31 17:00", "morgen 17 Uhr"), ("heute um 15:30 Tee", "2026-12-30 15:30", "heute um 15:30"), ("Call mom tomorrow 5pm", "2026-12-31 17:00", "tomorrow 5pm"),
                          ("Freitag 8:00 Kopien", "2027-01-01 08:00", "Freitag 8:00"), ("am Mittwoch um 14 Uhr", "2027-01-06 14:00", "am Mittwoch um 14 Uhr"), ("Mittwoch 18:00", "2026-12-30 18:00", "Mittwoch 18:00"),
                          ("in 20 min Pizza", "2026-12-30 15:28", "in 20 min"), ("in einer halben Stunde", "2026-12-30 15:38", "in einer halben Stunde"), ("in 2 Tagen", "2027-01-01 15:08", "in 2 Tagen"),
                          ("Abgabe 12.1. 9 Uhr", "2027-01-12 09:00", "12.1. 9 Uhr"), ("Abgabe 31.12.2026 23:59", "2026-12-31 23:59", "31.12.2026 23:59"), ("17:00 Training", "2026-12-30 17:00", "17:00"), ("8:15 Bus", "2026-12-31 08:15", "8:15"),
                          ("übermorgen früh los", "2027-01-01 07:00", "übermorgen früh"), ("um 7.45 Uhr Aufsicht", "2026-12-31 07:45", "um 7.45 Uhr"), ("Fr 8:00 Mathe", "2027-01-01 08:00", "Fr 8:00"), ("17 Uhr morgen", "2026-12-31 17:00", "17 Uhr morgen"), ("heute Abend", "2026-12-30 18:00", "heute Abend")] {
            let r = Zeitfinder.finde(t, jetzt: j, kal: k)
            pruef("Zeit „\(t)“", r.map { f.string(from: $0.1) == e && (t as NSString).substring(with: $0.0) == a } ?? false, r.map { "\(f.string(from: $0.1)) „\((t as NSString).substring(with: $0.0))“" } ?? "nichts")
        }
        for t in ["Milch", "28:24 gewonnen", "Kapitel 3.4", "morgen", "3 Äpfel", "12:345", "Klasse 7 Uhrzeit üben", "99.99.2026 8:00x", "Version 1.10.2", "so 5 Leute"] { let r = Zeitfinder.finde(t, jetzt: j, kal: k); pruef("keine Zeit in „\(t)“", r == nil, r.map { (t as NSString).substring(with: $0.0) } ?? "") }
        for s in stride(from: 0.0, to: 400 * 86400, by: 86400 * 3 + 3660) {
            let d = k.date(bySetting: .second, value: 0, of: j.addingTimeInterval(s + 60))!, t = "x " + Zeitfinder.fest(d, kal: k), r = Zeitfinder.finde(t, jetzt: j, kal: k)
            pruef("fest hin und zurück", r?.1 == d && r?.0.length == t.utf16.count - 2, t)
        }
    }
    static func rechnen() {
        for (t, e) in [("3*28", "84"), ("Summe: 12,50+7,5", "20"), ("1.250:5", "250"), ("(2+3)*4", "20"), ("2^3^2", "512"), ("-2^2", "-4"), ("80*19%", "15,2"), ("10/4", "2,5"), ("Klasse 7: 24-3", "21"), ("7", nil), ("5/0", nil), ("a+b", nil), ("2 × 3 + 1", "7"), ("1/3", "0,333333"), ("0,1+0,2", "0,3")] as [(String, String?)] {
            let r = Rechner.ergebnis(vor: t); pruef("Rechnen \(t)", r == e, r ?? "nichts")
        }
        for _ in 0..<500 { let a = Int.random(in: 0...99), b = Int.random(in: 1...99), c = Int.random(in: 0...99); let r = Rechner.ergebnis(vor: "\(a)+\(b)*\(c)-\(b)"); pruef("Zufall", r == "\(a + b * c - b)", r ?? "") }
    }
    static func notiz(_ t: String) -> Notiz { var n = Notiz(name: "T", farbe: 0); n.text = t; n.ids = (0..<20).map { "i\($0)" }; return n }
    static func zeilen() {
        var n = notiz("Hallo Welt\n\(OFFEN)Tee kaufen\n\n\(PUNKT)Punkt\n\(FERTIG)alt"); n.ids = ["a", "b"]
        n.stile = [Stil(o: 6, l: 4, fett: true, kursiv: false)]
        let z = n.zeilen, vor = n; n.setze(z)
        pruef("Zeilen", z.map(\.art) == [.text, .offen, .text, .punkt, .fertig] && z[1].id == "a" && z[4].id == "b"); pruef("hin und zurück", n.text == vor.text && n.stile == vor.stile && n.ids == vor.ids)
        pruef("Markdown", n.markdown.contains("Hallo **Welt**\n- [ ] Tee kaufen\n\n- Punkt\n- [x] alt"), n.markdown)
        pruef("fällig", { var x = notiz("\(OFFEN)Tee 8:00"); x.termine = [Termin(o: 6, l: 4, wann: Date(timeIntervalSinceNow: -5))]; let a = x.faellig(Date()); x.text = "\(FERTIG)Tee 8:00"; return a && !x.faellig(Date()) }())
    }
    static func aufgaben() {
        let z = [Zeile(art: .offen, inhalt: "A", id: "a"), Zeile(art: .text, inhalt: "Text"), Zeile(art: .offen, inhalt: "B", id: "b")]
        let b = [AufgabeStand(id: "a", fern: "1", titel: "A", fertig: false), AufgabeStand(id: "b", fern: "2", titel: "B", fertig: false)]
        let f = [FernAufgabe(fern: "1", titel: "A", fertig: false), FernAufgabe(fern: "2", titel: "B", fertig: false)]
        var p = aufgabenZusammen(z, basis: b, fern: f); pruef("nichts zu tun", p.zeilen == z && p.anlegen.isEmpty && p.aendern.isEmpty && p.loeschen.isEmpty)
        p = aufgabenZusammen(z, basis: [], fern: []); pruef("anlegen", p.anlegen.count == 2)
        p = aufgabenZusammen(z, basis: b, fern: [FernAufgabe(fern: "1", titel: "A", fertig: true), f[1]]); pruef("am iPhone abgehakt", p.zeilen[0].art == .fertig && p.aendern.isEmpty)
        var l = z; l[2].art = .fertig; l[2].inhalt = "B2"; p = aufgabenZusammen(l, basis: b, fern: f); pruef("am Mac geändert", p.aendern == [FernAufgabe(fern: "2", titel: "B2", fertig: true)] && p.zeilen == l)
        p = aufgabenZusammen(z, basis: b, fern: [f[0]]); pruef("am iPhone gelöscht", p.zeilen.map(\.inhalt) == ["A", "Text"])
        p = aufgabenZusammen(l, basis: b, fern: [f[0]]); pruef("gelöscht, aber hier geändert", p.zeilen.count == 3 && p.anlegen.count == 1)
        p = aufgabenZusammen([z[0]], basis: b, fern: f); pruef("am Mac gelöscht", p.loeschen == ["2"])
        p = aufgabenZusammen(z, basis: b, fern: f + [FernAufgabe(fern: "3", titel: "Neu", fertig: false), FernAufgabe(fern: "4", titel: "alt", fertig: true)]); pruef("neu vom iPhone", p.zeilen.last?.id == "neu:3" && p.zeilen.count == 4)
        let w = Date(timeIntervalSince1970: 1_900_000_020)
        p = aufgabenZusammen(z, basis: b, fern: [FernAufgabe(fern: "1", titel: "A", fertig: false, wann: w), f[1]]); let t = p.zeilen[0]
        pruef("Zeit vom iPhone", t.termin?.wann == w && t.titel == "A" && Zeitfinder.finde(t.inhalt) != nil, t)
        p = aufgabenZusammen([Zeile(art: .fertig, inhalt: "A", id: "a"), z[2]], basis: b, fern: [FernAufgabe(fern: "1", titel: "A neu", fertig: false), f[1]]); pruef("beide Seiten", p.zeilen[0].inhalt == "A neu" && p.zeilen[0].art == .fertig && p.aendern == [FernAufgabe(fern: "1", titel: "A neu", fertig: true)])
    }
    static func text() {
        func z(_ s: String) -> [Zeile] { s.split(separator: "|", omittingEmptySubsequences: false).map { $0.hasPrefix("#") ? Zeile(art: .offen, inhalt: String($0.dropFirst()), id: "x") : Zeile(art: .text, inhalt: String($0)) } }
        func s(_ l: [Zeile]) -> String { l.map { ($0.istAufgabe ? "#" : "") + $0.inhalt }.joined(separator: "|") }
        for (alt, neu, soll) in [("a|#1|b|#2", "a|b", "a|#1|b|#2"), ("a|#1|b|#2", "a|x|b", nil), ("a|#1|b", "A|b", "A|#1|b"), ("#1|a|#2", "", nil), ("a|b|c", "c", "c"), ("#1", "neu", nil)] as [(String, String, String?)] {
            let r = textUebernehmen(neu.isEmpty ? [] : z(neu), in: z(alt)); pruef("Text \(alt) ← \(neu)", (soll == nil || s(r) == soll) && r.filter(\.istAufgabe).count == z(alt).filter(\.istAufgabe).count, s(r))
        }
        for _ in 0..<800 {
            let alt = (0..<Int.random(in: 0...7)).map { i in Bool.random() ? Zeile(art: .offen, inhalt: "\(i)", id: "\(i)") : Zeile(art: .text, inhalt: String("abcd".randomElement()!)) }, neu = (0..<Int.random(in: 0...6)).map { _ in Zeile(art: .text, inhalt: String("abcde".randomElement()!)) }
            let r = textUebernehmen(neu, in: alt); pruef("Text zufällig", r.filter { !$0.istAufgabe }.map(\.inhalt) == neu.map(\.inhalt) && r.filter(\.istAufgabe) == alt.filter(\.istAufgabe), "\(s(alt)) ← \(s(neu)) = \(s(r))")
        }
    }
    static func html() {
        let zs = [Zeile(art: .text, inhalt: "a < b & c", stile: [Stil(o: 0, l: 1, fett: true, kursiv: true)]), Zeile(art: .text, inhalt: ""), Zeile(art: .punkt, inhalt: "eins"), Zeile(art: .punkt, inhalt: "zwei"), Zeile(art: .text, inhalt: "Ende")]
        let r = Schreib.lies(Schreib.html(name: "Titel & mehr", zs)); pruef("HTML hin und zurück", r?.first?.inhalt == "Titel & mehr" && r.map { Array($0.dropFirst()) } == zs, r ?? [])
        let apple = "<div><b><span style=\"font-size: 24px\">Einkauf</span></b><br></div>\n<div>Hallo <b>Welt</b><br></div>\n<div><br></div>\n<ul>\n<li>Milch</li>\n<li>Brot</li>\n</ul>\n<div>x&nbsp;y</div>\n"
        pruef("HTML von Apple", Schreib.lies(apple)?.map(Schreib.kodiert) == ["Einkauf", "Hallo <b>Welt</b>", "", "<li>Milch", "<li>Brot", "x y"], Schreib.lies(apple)?.map(Schreib.kodiert) ?? [])
        pruef("Bild erkannt", Schreib.lies("<div>a</div><img src=x>") == nil)
    }
    static func editor() {
        let t = NotizText.bauen(), w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 400), styleMask: .borderless, backing: .buffered, defer: false); w.isReleasedWhenClosed = false; w.contentView = t
        func leer() { t.laden(Notiz(name: "x", farbe: 0)) }
        func tipp(_ s: String) { for c in s { if c == "\n" { t.insertNewline(nil) } else { t.insertText(String(c), replacementRange: NSRange(location: NSNotFound, length: 0)) } } }
        leer(); tipp("[]Milch\nEier\n\nText"); pruef("Liste tippen", t.string == "\(OFFEN)Milch\n\(OFFEN)Eier\nText", t.string.debugDescription)
        t.abhaken(NSRange(location: 0, length: 8)); pruef("abhaken", t.string.hasPrefix(FERTIG + "Milch"))
        t.verschiebe(0, vor: 3); pruef("Zeile ziehen", t.string == "\(OFFEN)Eier\nText\n\(FERTIG)Milch", t.string.debugDescription)
        t.fertigeEntfernen(); pruef("Erledigte weg", t.string == "\(OFFEN)Eier\nText", t.string.debugDescription)
        leer(); tipp("- a\nb"); pruef("Punkte", t.string == "\(PUNKT)a\n\(PUNKT)b"); t.setSelectedRange(NSRange(location: 2, length: 0)); t.deleteBackward(nil); pruef("Punkt löschen", t.string == "a\n\(PUNKT)b", t.string.debugDescription)
        leer(); tipp("3*28="); pruef("Rechnen im Text", t.string == "3*28= 84", t.string)
        leer(); tipp("[]Tee morgen 17 Uhr"); var n = Notiz(name: "x", farbe: 0); t.auslesen(&n); pruef("Termin im Text", n.termine.count == 1 && n.ids.count == 1 && n.zeilen[0].titel == "Tee", n)
        let alt = Date(timeIntervalSince1970: 1_700_000_000); n.termine[0].wann = alt; t.laden(n); t.setSelectedRange(NSRange(location: 2, length: 0)); tipp("Schwarzer "); t.auslesen(&n); pruef("Termin bleibt fest", n.termine.first?.wann == alt && n.zeilen[0].titel == "Schwarzer Tee", n.termine)
        leer(); tipp("ab"); t.setSelectedRange(NSRange(location: 0, length: 1)); t.schriftschnitt(.rnFett); t.auslesen(&n); pruef("fett", n.stile == [Stil(o: 0, l: 1, fett: true, kursiv: false)], n.stile)
        t.schriftschnitt(.rnFett); t.auslesen(&n); pruef("nicht mehr fett", n.stile.isEmpty)
        leer(); t.neueAufgabe(); tipp("x"); t.neueAufgabe(); tipp("y"); pruef("Knopf Aufgabe", t.string == "\(OFFEN)x\n\(OFFEN)y", t.string.debugDescription)
        t.setSelectedRange(NSRange(location: 2, length: 0)); t.erinnere(Date().addingTimeInterval(86400)); t.auslesen(&n); pruef("Knopf Erinnerung", n.zeilen[0].titel == "x" && n.termine.count == 1, t.string.debugDescription)
        leer(); t.erinnere(Date().addingTimeInterval(7200)); tipp("Tee"); t.auslesen(&n); pruef("Erinnerung in leerer Notiz", n.zeilen[0].titel == "Tee" && n.termine.count == 1, t.string.debugDescription)
        var v = Notiz(name: "x", farbe: 0); v.text = "\(OFFEN)a\nb"; v.ids = ["id1"]; t.laden(v); t.setSelectedRange(NSRange(location: 3, length: 0)); tipp("\nc"); t.auslesen(&n); pruef("neue Zeile, neue Kennung", n.ids.count == 2 && n.ids[0] == "id1" && n.ids[1] != "id1", n.ids)
        w.close()
        var lang = Notiz(name: "x", farbe: 0); lang.text = String(repeating: "Wort ", count: 60)
        let r = Rolle(frame: .zero); r.documentView = t; r.setFrameSize(NSSize(width: 340, height: 400)); r.tile(); t.laden(lang); pruef("Umbruch", t.frame.width == r.contentSize.width && t.textContainer!.size.width < 340, t.frame)
    }
    static func ablage() {
        let o = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), d = UserDefaults(suiteName: "rn-test-\(getpid())")!, k = Tresor(key: SymmetricKey(size: .bits256))
        do {
            let a = try Ablage(ordner: o, defaults: d, tresor: k); let n = a.neu(name: "Geheim", text: "Streng vertraulich"); a.e.seite = .links; a.sichern()
            let roh = try Data(contentsOf: o.appendingPathComponent("notizen.verschluesselt")); pruef("verschlüsselt", roh.range(of: Data("vertraulich".utf8)) == nil)
            let b = try Ablage(ordner: o, defaults: d, tresor: k); pruef("wieder geladen", b[n.id]?.text == "Streng vertraulich" && b.e.seite == .links)
            var f = false; do { _ = try Ablage(ordner: o, defaults: d, tresor: Tresor(key: SymmetricKey(size: .bits256))) } catch { f = true }
            pruef("falscher Schlüssel lässt Datei in Ruhe", try f && Data(contentsOf: o.appendingPathComponent("notizen.verschluesselt")) == roh)
            pruef("alte Einstellungen", Einst.laden(Data("{\"groesse\":18}".utf8)).groesse == 18)
        } catch { pruef("Ablage", false, error) }
        try? FileManager.default.removeItem(at: o); d.removePersistentDomain(forName: "rn-test-\(getpid())")
    }
    static func geometrie() {
        let v = NSRect(x: 0, y: 80, width: 1470, height: 840)
        for s in Seite.allCases { for n in [0, 1, 3, 12, 40] { for p in [0.0, 0.4, 1.0] {
            let g = Geo(seite: s, sicht: v, anzahl: n, pos: p, pille: 130)
            for i in 0..<g.n { let k = g.global(g.klein(i)); pruef("Reiter im Bild \(s) \(n) \(p)", v.insetBy(dx: -1, dy: -1).contains(k), k); pruef("Treffer \(s)", g.index(NSPoint(x: k.midX, y: k.midY), gross: false) == i); let q = g.global(g.gross(i)); pruef("Pille", g.index(NSPoint(x: q.midX, y: q.midY), gross: true) == i) }
        } } }
        pruef("nächste Seite", Geo.naechste(NSPoint(x: 5, y: 500), v).0 == .links && Geo.naechste(NSPoint(x: 700, y: 900), v).0 == .oben)
    }
    static func diktat() {
        var m = Mitschrift(); _ = m.neu("Hallo"); _ = m.neu("Hallo zusammen heute"); pruef("Diktat Pause", m.neu("Wir") == "Hallo zusammen heute Wir"); pruef("Diktat weiter", m.neu("Wir gehen") == "Hallo zusammen heute Wir gehen")
    }
}
