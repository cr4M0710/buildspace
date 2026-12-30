// Randnotiz – Ablage: verschlüsselt speichern, Einstellungen.
import AppKit
import CryptoKit
import Security
import Combine

enum Seite: Int, Codable, CaseIterable { case rechts, links, oben, unten
    var name: String { ["Rechts", "Links", "Oben", "Unten"][rawValue] }
    var hochkant: Bool { self == .rechts || self == .links }
}
struct Kuerzel: Codable, Equatable { var code: UInt32; var mods: UInt32 }

struct Einst: Codable, Equatable {
    var seite = Seite.rechts
    var pos = 0.42
    var schirm: UInt32 = 0              // 0 = Hauptbildschirm
    var thema = 2                       // 0 automatisch, 1 hell, 2 dunkel
    var groesse = 14.0
    var schrift = 0
    var breite = 340.0
    var hoehe = 500.0
    var warten = 0.18
    var unsichtbar = false
    var verstecktBeiAufnahme = true
    var beamerSchutz = true
    var rechnen = true
    var ton = true
    var abgleich = false
    var aufIgnoriert: [String] = []
    var sprache = "de-DE"
    var kNeu = Kuerzel(code: 45, mods: 0x1800)
    var kDiktat = Kuerzel(code: 49, mods: 0x1800)
    var kWeg = Kuerzel(code: 4, mods: 0x1800)
    var kSuche = Kuerzel(code: 3, mods: 0x1800)
    var kAblage = Kuerzel(code: 9, mods: 0x1800)
    var begruesst = false

    static func laden(_ d: Data?) -> Einst {
        let std = Einst(), enc = JSONEncoder()
        guard let d, let neu = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              var alt = try? JSONSerialization.jsonObject(with: enc.encode(std)) as? [String: Any] else { return std }
        alt.merge(neu) { _, b in b }                // neue Felder späterer Versionen behalten ihren Standard
        return (try? JSONDecoder().decode(Einst.self, from: JSONSerialization.data(withJSONObject: alt))) ?? std
    }
}

enum Fehler: LocalizedError {
    case schluessel(OSStatus), datei
    var errorDescription: String? {
        switch self {
        case .schluessel(let s): "Der Schlüssel im Schlüsselbund ist nicht erreichbar (\(s))."
        case .datei: "Die Notizdatei lässt sich nicht entschlüsseln."
        }
    }
}

/// AES-GCM. Der Schlüssel liegt im Schlüsselbund.
struct Tresor {
    let key: SymmetricKey
    static func oeffnen(neuErlaubt: Bool) throws -> Tresor {
        let q: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: "Randnotiz", kSecAttrAccount: "notizen"]
        var r: CFTypeRef?
        let st = SecItemCopyMatching(q.merging([kSecReturnData: true]) { a, _ in a } as CFDictionary, &r)
        if st == errSecSuccess, let d = r as? Data, d.count == 32 { return Tresor(key: SymmetricKey(data: d)) }
        guard st == errSecItemNotFound, neuErlaubt else { throw Fehler.schluessel(st) }
        let k = SymmetricKey(size: .bits256), d = k.withUnsafeBytes { Data($0) }
        let a = SecItemAdd(q.merging([kSecValueData: d, kSecAttrLabel: "Randnotiz – Schlüssel für deine Notizen"]) { a, _ in a } as CFDictionary, nil)
        guard a == errSecSuccess else { throw Fehler.schluessel(a) }
        return Tresor(key: k)
    }
    func zu(_ d: Data) throws -> Data { try AES.GCM.seal(d, using: key).combined! }
    func auf(_ d: Data) throws -> Data { try AES.GCM.open(AES.GCM.SealedBox(combined: d), using: key) }
}

@MainActor final class Ablage: ObservableObject {
    static var s: Ablage!
    @Published private(set) var notizen: [Notiz] = []
    @Published var e: Einst { didSet { if e != oldValue, let d = try? JSONEncoder().encode(e) { defaults.set(d, forKey: "einst") } } }
    @Published var speicherFehler: String?
    let geaendert = PassthroughSubject<String, Never>()
    private let defaults: UserDefaults, ordner: URL, tresor: Tresor
    private var arbeit: DispatchWorkItem?
    private var datei: URL { ordner.appendingPathComponent("notizen.verschluesselt") }

    init(ordner: URL, defaults: UserDefaults, tresor fest: Tresor? = nil) throws {
        self.ordner = ordner; self.defaults = defaults
        e = Einst.laden(defaults.data(forKey: "einst"))
        try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        let f = ordner.appendingPathComponent("notizen.verschluesselt"), da = FileManager.default.fileExists(atPath: f.path)
        // Gibt es schon Notizen, wird nie ein neuer Schlüssel erzeugt. Sonst wären sie verloren.
        tresor = try fest ?? Tresor.oeffnen(neuErlaubt: !da)
        if da {
            guard let klar = try? tresor.auf(Data(contentsOf: f)), let n = try? JSONDecoder().decode([Notiz].self, from: klar) else { throw Fehler.datei }
            notizen = n
            sicherungskopie(f)
        } else {
            var a = Notiz(name: "Schnell", farbe: 0), b = Notiz(name: "To-dos", farbe: 1), c = Notiz(name: "Ideen", farbe: 2)
            a.text = "Maus an den Rand, schreiben, fertig.\nGespeichert wird von selbst."
            b.text = "\(OFFEN)Diese Aufgabe abhaken\n\(OFFEN)Mit [] eine neue anlegen\n\(OFFEN)Zeit dazuschreiben, z. B. morgen 17 Uhr"
            b.setze(b.zeilen.map { z in var z = z; if let (r, d) = Zeitfinder.finde(z.inhalt) { z.termin = Termin(o: r.location, l: r.length, wann: d) }; return z })
            c.text = ""
            notizen = [a, b, c]
            sichern()
        }
        let grenze = Date().addingTimeInterval(-30 * 86400)
        if notizen.contains(where: { ($0.geloescht ?? .distantFuture) < grenze }) { notizen.removeAll { ($0.geloescht ?? .distantFuture) < grenze }; sichern() }
    }

    var aktive: [Notiz] { notizen.filter(\.aktiv) }
    subscript(id: String) -> Notiz? { notizen.first { $0.id == id } }

    /// Einziger Weg, eine Notiz zu ändern. `still`: Änderung kommt vom Abgleich.
    func aendere(_ id: String, zeit: Bool = true, still: Bool = false, _ f: (inout Notiz) -> Void) {
        guard let i = notizen.firstIndex(where: { $0.id == id }) else { return }
        var n = notizen[i]; f(&n)
        if n == notizen[i] { return }
        if zeit { n.geaendert = Date() }
        notizen[i] = n
        spaeterSichern()
        if !still { geaendert.send(id) }
    }
    @discardableResult func neu(name: String? = nil, text: String = "", nach: String? = nil) -> Notiz {
        let benutzt = aktive.map(\.farbe)
        let farbe = (0..<FARBEN.count).min { a, b in benutzt.filter { $0 == a }.count < benutzt.filter { $0 == b }.count } ?? 0
        var nr = aktive.count + 1
        while aktive.contains(where: { $0.name == "Notiz \(nr)" }) { nr += 1 }
        var n = Notiz(name: name ?? "Notiz \(nr)", farbe: farbe); n.text = text
        einfuegen(n); return n
    }
    func einfuegen(_ n: Notiz) { notizen.append(n); spaeterSichern(); geaendert.send(n.id) }
    func loeschenEndgueltig(_ id: String) {
        if let f = self[id]?.fern.notiz { e.aufIgnoriert.append(f) }
        notizen.removeAll { $0.id == id }; sichern()
    }
    func verschiebe(_ id: String, vor ziel: String?) {
        guard id != ziel, let i = notizen.firstIndex(where: { $0.id == id }) else { return }
        let n = notizen.remove(at: i)
        notizen.insert(n, at: ziel.flatMap { z in notizen.firstIndex { $0.id == z } } ?? notizen.count)
        spaeterSichern()
    }
    private func spaeterSichern() {
        arbeit?.cancel()
        let w = DispatchWorkItem { MainActor.assumeIsolated { Ablage.s?.sichern() } }
        arbeit = w; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: w)
    }
    func sichern() {
        arbeit?.cancel(); arbeit = nil
        do { try tresor.zu(JSONEncoder().encode(notizen)).write(to: datei, options: .atomic); if speicherFehler != nil { speicherFehler = nil } }
        catch { speicherFehler = "Speichern nicht möglich: \(error.localizedDescription)" }
    }
    private func sicherungskopie(_ f: URL) {
        let fm = FileManager.default, o = ordner.appendingPathComponent("Sicherungen")
        try? fm.createDirectory(at: o, withIntermediateDirectories: true)
        let df = DateFormatter(); df.locale = Locale(identifier: "en_US_POSIX"); df.dateFormat = "yyyy-MM-dd"
        let z = o.appendingPathComponent(df.string(from: Date()) + ".verschluesselt")
        if !fm.fileExists(atPath: z.path) { try? fm.copyItem(at: f, to: z) }
        let alle = ((try? fm.contentsOfDirectory(atPath: o.path)) ?? []).filter { $0.hasSuffix(".verschluesselt") }.sorted()
        for x in alle.dropLast(7) { try? fm.removeItem(at: o.appendingPathComponent(x)) }
    }
}

struct Farbe { let name: String; let hex: UInt32
    var ns: NSColor { NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1) } }
let FARBEN = [Farbe(name: "Gelb", hex: 0xF2B53C), Farbe(name: "Blau", hex: 0x4F9CF0), Farbe(name: "Grün", hex: 0x43B97B), Farbe(name: "Koralle", hex: 0xEE7653),
              Farbe(name: "Violett", hex: 0xA57BF2), Farbe(name: "Pink", hex: 0xE76AA5), Farbe(name: "Türkis", hex: 0x36B5C2), Farbe(name: "Grau", hex: 0x98A2AE)]
func farbton(_ i: Int) -> NSColor { FARBEN[((i % FARBEN.count) + FARBEN.count) % FARBEN.count].ns }
