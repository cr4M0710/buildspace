// Dockwerk – Prüfungen ohne Oberfläche.
import AppKit
@MainActor enum Selbsttest {
    static var gut = 0, schlecht = 0
    static func pruef(_ n: String, _ ok: Bool, _ x: Any = "") { if ok { gut += 1 } else { schlecht += 1; print("FEHLER \(n) \(x)") } }
    static func los() -> Bool {
        // Lupe: Der Punkt unter der Maus bleibt fest, nichts überlappt, alles fließt stetig
        for _ in 0..<400 {
            let t = (0..<Int.random(in: 1...18)).map { _ in Anordnung.Teil(breite: [1, 2.2, 3.75, 0.22].randomElement()!, da: Bool.random() ? 1 : .random(in: 0...1), lupe: Bool.random()) }
            let k = CGFloat.random(in: 30...90), f = CGFloat.random(in: 1...2); var vor: Anordnung?
            for s in stride(from: CGFloat(0), through: 1400, by: 2) { let a = Anordnung(t, kachel: k, luecke: k * 0.13, mitte: 700, maus: s, staerke: 1, faktor: f)
                for i in 1..<max(1, t.count) where t.count > 1 { if a.x[i] < a.x[i - 1] + a.b[i - 1] - 0.01 { pruef("Überlappung", false, i) } }
                if let v = vor, zip(v.x, a.x).contains(where: { abs($0 - $1) > 9 }) { pruef("Sprung", false, s) }; vor = a }
            let r = Anordnung(t, kachel: k, luecke: k * 0.13, mitte: 700, maus: 700, staerke: 0, faktor: f); pruef("ohne Lupe mittig", abs((r.links + r.rechts) / 2 - 700) < 0.6 && abs(r.x[0] - r.ruheX[0]) < 0.01, r.links)
        }
        // Federn: gleicher Verlauf bei 60 und 120 Hz, kommt an
        var a = Feder(0, 1), b = Feder(0, 1); for i in 0..<240 { b.schritt(1 / 120); if i % 2 == 1 { a.schritt(1 / 60) }; if i == 23 { pruef("60 = 120 Hz", abs(a.x - b.x) < 0.0001, a.x - b.x) } }; pruef("Feder ruht", a.ruht && a.x == 1, a.x)
        for g in [36.0, 54, 92] { for n in [5, 20, 45] { let T = Anordnung.passend(g, einheiten: CGFloat(n), anzahl: n, platz: 1488, faktor: 1.45); pruef("passt", T == 24 || T * (CGFloat(n) * 1.13 + 0.19 + 1.17) <= 1489, T) } }
        // Speichern, alte Dateien
        var e = Einst(); e.raeume = Vorlage.erste(["/System/Applications/Mail.app"]); e.lupe = 1.7
        pruef("hin und zurück", (try? JSONEncoder().encode(e)).flatMap(Einst.lies) == e)
        pruef("alte Datei", Einst.lies(Data(#"{"lupe":1.3,"raeume":[]}"#.utf8))?.lupe == 1.3 && Einst.lies(Data(#"{"lupe":1.3}"#.utf8))?.stunden.count == 8); pruef("1.0-Datei bekommt neue Felder", Einst.lies(Data(#"{"lupe":1.3}"#.utf8)).map { $0.minis && $0.oben.isEmpty } == true); pruef("kaputte Datei", Einst.lies(Data("quatsch".utf8)) == nil)
        for v in Vorlage.alle { var r = e.raeume[0]; v.anwenden(&r); pruef("Vorlage \(v.name)", Set(r.dinge.map(\.id)).count == r.dinge.count && r.dinge.contains { $0.art == .app }) }
        // Zeiten
        var k = Calendar(identifier: .gregorian); k.timeZone = TimeZone(identifier: "Europe/Berlin")!; func d(_ t: Int, _ h: Int, _ m: Int) -> Date { k.date(from: DateComponents(year: 2027, month: 1, day: t, hour: h, minute: m))! }      // 4.1.2027 = Montag
        let st = Einst().stunden; var l = StundenLage(st, d(4, 8, 0), k); pruef("1. Stunde", l.jetzt?.name == "1. Stunde" && l.rest == 35 && l.naechste?.name == "2. Stunde", l); l = StundenLage(st, d(4, 7, 0), k); pruef("vor der Schule", l.jetzt == nil && l.rest == 50); l = StundenLage(st, d(4, 20, 0), k); pruef("abends", l.jetzt == nil && l.naechste == nil); pruef("Samstag", StundenLage(st, d(9, 9, 0), k).jetzt == nil)
        var p = Plan(); p.an = true; pruef("Plan", p.gilt(d(4, 8, 0), k) && !p.gilt(d(4, 14, 0), k) && !p.gilt(d(9, 9, 0), k)); p.von = 1320; p.bis = 360; pruef("Plan über Nacht", p.gilt(d(4, 23, 0), k) && p.gilt(d(9, 5, 0), k) && !p.gilt(d(4, 5, 0), k))
        for a in Art.allCases { for g in a.groessen { let x = Ding(art: a, groesse: g); for z in zonen(x) { pruef("Knopf liegt im Widget", z.r.minX >= 0 && z.r.maxX <= x.breite && z.r.minY >= 0 && z.r.maxY <= 1, a) } } }
        pruef("Dauer", dauer(1500) == "25:00" && dauer(59.2) == "01:00" && uhrzeit(470) == "7:50"); pruef("Tempo", tempo(999) == "999 B/s" && tempo(2_500_000) == "2,5 MB/s")
        // Klang bleibt im Rahmen und wird wieder still
        for i in 0..<KLAENGE.count { let r = Rauschen(); r.art.pointee = i; r.ziel.pointee = 1; var m: Float = 0, s: Float = 0; for _ in 0..<96000 { let x = r.naechster(48000); m = max(m, abs(x)); s += x * x }; pruef("Klang \(i)", m <= 0.95 && sqrt(s / 96000) > 0.015, "\(m) \(sqrt(s / 96000))"); print("Klang \(i): Pegel \(sqrt(s / 96000))"); r.ziel.pointee = 0; var z: Float = 0; for j in 0..<240000 { let x = r.naechster(48000); if j > 239000 { z = max(z, abs(x)) } }; pruef("still \(i)", z < 0.001, z) }
        // Echte Messung
        System.s.messen(); usleep(700_000); System.s.messen(); pruef("CPU, RAM, Platz", (0...1).contains(System.s.cpu) && System.s.ram > 0.02 && System.s.ram <= 1 && System.s.frei > 0, "\(System.s.cpu) \(System.s.ram) \(System.s.frei)"); pruef("Apple-Dock lesbar", !AppleDock.apps().isEmpty)
        print("Selbsttest: \(gut) gut, \(schlecht) schlecht"); return schlecht == 0
    }
}
