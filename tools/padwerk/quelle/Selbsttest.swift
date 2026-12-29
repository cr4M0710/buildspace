// Padwerk – automatische Prüfung mit nachgespielten Fingern: Padwerk --selbsttest standard.json
import AppKit

enum Selbsttest {
    private static var fehler = 0, ok = 0
    private static func pruefe(_ b: Bool, _ was: String) {
        if b { ok += 1 } else { fehler += 1; print("FEHLER: \(was)") }
    }

    static func alles(_ pfad: String) -> Int32 {
        guard let d = FileManager.default.contents(atPath: pfad), let j = try? JSONSerialization.jsonObject(with: d) as? Dict else {
            print("Testdatei fehlt"); return 2
        }
        let k = Konfiguration(j)
        pruefe(k.belegungen.count == 1 && k.belegungen[0].app == nil, "Standardbelegung")
        pruefe(k.formen.count >= 8, "Formen geladen (\(k.formen.count))")
        guard let b = k.belegungen.first else { return 2 }
        pruefe(b.zone(0.05, 0.6) == .links && b.zone(0.95, 0.6) == .rechts, "Ränder")
        pruefe(b.zone(0.05, 0.05) == .oben(0) && b.zone(0.99, 0.05) == .oben(b.tasten.count - 1), "Tasten oben")
        pruefe(b.zone(0.5, 0.6) == .mitte, "Mitte")

        var log: [String] = []
        let g = Gestensteuerung(); g.belegung = b
        g.beginn = { log.append("beginn \($0.schluessel)") }
        var weg = 0.0
        g.schieben = { _, d in weg += d }
        g.tippen = { log.append("tipp \($0.schluessel)") }
        var striche = 0
        g.gezeichnet = { _ in striche += 1 }
        g.ende = { log.append($0 ? "ende" : "abbruch") }
        func f(_ x: Double, _ y: Double, _ id: Int = 1) -> [Finger] { [Finger(id: id, x: x, y: y)] }

        g.bild(f(0.95, 0.8)); g.bild([])
        pruefe(log.isEmpty, "ohne Taste passiert nichts")
        g.schaerfen()
        for i in 0...40 { g.bild(f(0.95, 0.9 - Double(i) * 0.01)) }
        g.bild([])
        pruefe(log == ["beginn right", "ende"] && abs(weg - 0.37) < 0.02, "Regler rechts: \(log) \(weg)")
        log = []; g.bild(f(0.1, 0.1)); g.bild([])
        pruefe(log == ["beginn top:0", "tipp top:0", "ende"], "Taste: \(log)")
        log = []; g.bild(f(0.1, 0.1)); g.bild(f(0.9, 0.1)); g.bild([])
        pruefe(log.contains("tipp top:\(b.tasten.count - 1)"), "Gleiten zur Nachbartaste: \(log)")
        log = []; g.bild(f(0.1, 0.1)); g.bild(f(0.4, 0.8)); g.bild([])
        pruefe(!log.contains { $0.hasPrefix("tipp") }, "Wegziehen bricht ab: \(log)")
        log = []; g.bild(f(0.5, 0.6)); pruefe(g.klickErlaubt, "Klick in der Mitte bleibt"); g.bild(f(0.5, 0.605)); g.bild([])
        pruefe(striche == 0, "Tipp ist kein Strich")
        log = []; g.bild(f(0.95, 0.8)); g.bild(f(0.95, 0.8) + f(0.5, 0.5, 2)); g.bild(f(0.95, 0.7)); g.bild([])
        pruefe(log == ["beginn right", "abbruch"], "Zwei Finger gehören macOS: \(log)")
        log = []; g.entschaerfen(); g.bild(f(0.95, 0.8)); g.schaerfen(); g.bild(f(0.95, 0.6)); g.bild([])
        pruefe(log.isEmpty, "aufliegender Finger wird ignoriert: \(log)")
        for i in 0...20 { g.bild(f(0.3 + Double(i) * 0.02, 0.6)) }
        g.entschaerfen()
        pruefe(striche == 1, "Form zählt auch, wenn die Taste zuerst losgelassen wird")

        formenTest(k)

        // Verbindung zum Mac
        pruefe(Trackpad.symboleDa, "MultitouchSupport geladen")
        pruefe(Ausfuehren.dockDa, "Mission Control ansprechbar")
        pruefe(Tastatur.taste("c") != nil && Tastatur.taste("+") != nil && Tastatur.taste("-") != nil, "Tastaturlayout lesbar")
        print("Taste c: \(String(describing: Tastatur.taste("c"))), z: \(String(describing: Tastatur.taste("z")))")
        for a in namenAusBelegung(j) {
            pruefe(NSImage(systemSymbolName: a, accessibilityDescription: nil) != nil, "Symbol fehlt: \(a)")
        }
        print("\(ok) Prüfungen in Ordnung, \(fehler) Fehler")
        return fehler == 0 ? 0 : 1
    }

    /// Alle Formen vielfach verwackelt nachzeichnen
    private static func formenTest(_ k: Konfiguration) {
        var zufall = SystemRandomNumberGenerator()
        func r(_ a: Double) -> Double { Double.random(in: -a...a, using: &zufall) }
        guard let roh = (k.formen.isEmpty ? nil : k.formen) else { return }
        var falsch = 0, richtig = 0, nichts = 0
        for f in roh {
            for _ in 0..<200 {
                let v = f.muster[0]
                let dreh = r(0.14), sx = 1 + r(0.15), sy = 1 + r(0.15)
                var p: [Punkt] = []
                for i in 0..<Formen.n {
                    let x = v[2 * i] * sx, y = v[2 * i + 1] * sy
                    p.append(Punkt(0.7 + 0.8 * (x * cos(dreh) - y * sin(dreh)) + r(0.006), 0.5 + 0.8 * (x * sin(dreh) + y * cos(dreh)) + r(0.006)))
                }
                switch Formen.erkenne(p, in: roh) {
                case .some(let t) where t.0.id == f.id: richtig += 1
                case .some: falsch += 1
                case .none: nichts += 1
                }
            }
        }
        print("Formen: \(richtig) richtig, \(nichts) nicht erkannt, \(falsch) verwechselt")
        pruefe(falsch * 200 <= richtig, "zu viele Verwechslungen")
        pruefe(nichts * 12 <= richtig, "zu viele nicht erkannt")
        var treffer = 0
        for _ in 0..<300 {       // Gekritzel darf nichts auslösen
            var q = Punkt(0.7, 0.5)
            let p = (0..<40).map { _ -> Punkt in q = Punkt(q.x + r(0.1), q.y + r(0.1)); return q }
            if Formen.erkenne(p, in: roh) != nil { treffer += 1 }
        }
        print("Gekritzel: \(treffer) von 300 lösen etwas aus")
        pruefe(treffer < 15, "Gekritzel löst zu oft aus")
    }

    private static func namenAusBelegung(_ j: Any) -> Set<String> {
        if let d = j as? Dict {
            var s = d.values.reduce(into: Set<String>()) { $0.formUnion(namenAusBelegung($1)) }
            if let n = d["s"] as? String { s.insert(n) }
            return s
        }
        if let a = j as? [Any] { return a.reduce(into: Set<String>()) { $0.formUnion(namenAusBelegung($1)) } }
        return []
    }
}
