// Dockinseln – was in den Inseln liegt und wie sie aussehen.
import AppKit
import SwiftUI

enum Art: String, Codable { case app, datei, web, trenner, uhr, pfeil, griff
    var gross: Bool { [.app, .datei, .web, .uhr].contains(self) }
    var breite: CGFloat { switch self { case .trenner: 0.2; case .pfeil: 0.42; case .griff: 0.46; default: 1 } } }
struct Ding: Codable, Equatable, Identifiable { var id = UUID().uuidString; var art: Art; var pfad = ""; var name = ""
    @MainActor var anzeige: String { !name.isEmpty ? name : art == .web ? (URL(string: pfad)?.host?.replacingOccurrences(of: "www.", with: "") ?? pfad) : art == .uhr ? Date().formatted(.dateTime.weekday(.wide).day().month(.wide)) : art == .trenner ? "Trenner" : anzeigeName(pfad) }
    static func aus(_ u: URL) -> Ding { Ding(art: u.isFileURL ? (u.pathExtension == "app" ? .app : .datei) : .web, pfad: u.isFileURL ? u.path : u.absoluteString) } }

struct Insel: Codable, Equatable, Identifiable {
    var id = UUID().uuidString, name = "Neue Insel", dinge: [Ding] = []
    var sichtbar = true, senkrecht = false
    var x = 0.5, y = 0.5                       // Mitte, Anteil am Bildschirm
    var schirme: [String] = []                 // leer = Hauptbildschirm, „*“ = alle
    // Stil
    var groesse: Double = 46, lupe: Double = 1.6
    var stil = 0                               // 0 Liquid Glass, 1 Unschärfe, 2 Fläche, 3 ohne
    var dunkel = true, tonAn = false, ton: UInt32 = 0x23508A, tonStaerke = 0.45
    var rand = true, randBreite = 1, randFarbe: UInt32 = 0xF4F5F2, randDeckung = 0.3
    var symbole = 0, symbolFarbe: UInt32 = 0x23508A
    var schnee = false, strahlen = false, feuerwerk = false, effekt = 1
    // Verhalten
    var ebene = 0                              // 0 über Fenstern, 1 auf dem Schreibtisch, 2 am Rand versteckt
    var klappbar = true, zu = false, griff = true, fest = false, namen = true, punkte = true
    var effekte: Bool { schnee || strahlen || feuerwerk }
    var beschreibung: String { (senkrecht ? "Senkrecht" : "Waagerecht") + " · " + (ebene == 0 ? "über Fenstern" : ebene == 1 ? "auf dem Schreibtisch" : "versteckt sich") }
}
struct Einst: Codable, Equatable { var inseln: [Insel] = []; var begruesst = false; var haptik = true }

@MainActor enum Lager {
    static var s: Ablage<Einst>!
    private static var frueher: [[Insel]] = []
    static func los(probe: Bool) {
        let m = (try? JSONEncoder().encode(Insel())).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
        s = Ablage("Dockinseln", probe: probe, vorgabe: Einst(), listen: ["inseln": m]); if s.neu { s.e.inseln = erste() }
    }
    static func erste() -> [Insel] {
        let apps = appsAusAppleDock(), h = NSHomeDirectory()
        var a = Insel(name: "Meine Apps"); a.dinge = apps.prefix(6).map { Ding(art: .app, pfad: $0) }; a.x = 0.5; a.y = 0.16
        var b = Insel(name: "Ordner"); b.senkrecht = true; b.dinge = ["Desktop", "Documents", "Downloads"].map { Ding(art: .datei, pfad: h + "/" + $0) }; b.x = 0.0; b.y = 0.5
        var c = Insel(name: "Medien"); c.senkrecht = true; c.dinge = [Ding(art: .uhr)] + ["/Applications/Spotify.app", "/System/Applications/Music.app", "/System/Applications/Photos.app", "/System/Applications/Podcasts.app"].filter { FileManager.default.fileExists(atPath: $0) }.prefix(3).map { Ding(art: .app, pfad: $0) }; c.x = 1.0; c.y = 0.5
        return [a, b, c]
    }
    static func merken() { frueher.append(s.e.inseln); if frueher.count > 40 { frueher.removeFirst() } }
    static var kannZurueck: Bool { !frueher.isEmpty }
    static func zurueck() { if let f = frueher.popLast() { s.e.inseln = f } }
    static func insel(_ id: String) -> Insel? { s.e.inseln.first { $0.id == id } }
    static func aendere(_ id: String, _ f: (inout Insel) -> Void) { if let i = s.e.inseln.firstIndex(where: { $0.id == id }) { var x = s.e.inseln[i]; f(&x); s.e.inseln[i] = x } }
    static func dazu(_ d: [Ding], _ id: String, bei: Int? = nil) { merken(); aendere(id) { i in let da = Set(i.dinge.filter { !$0.pfad.isEmpty }.map(\.pfad)); i.dinge.insert(contentsOf: d.filter { $0.pfad.isEmpty || !da.contains($0.pfad) }, at: min(max(bei ?? i.dinge.count, 0), i.dinge.count)) } }
    @discardableResult static func neue(wie v: Insel? = nil) -> String {
        merken(); var n = v ?? Insel(); n.id = UUID().uuidString; n.sichtbar = true; n.zu = false
        if let v { n.name = v.name + " Kopie"; n.dinge = v.dinge.map { var d = $0; d.id = UUID().uuidString; return d }; n.x = min(0.95, max(0.05, v.x + (v.senkrecht ? (v.x > 0.5 ? -0.07 : 0.07) : 0))); n.y = min(0.95, max(0.05, v.y + (v.senkrecht ? 0 : 0.12))) }
        else { var k = 2; n.name = "Insel \(s.e.inseln.count + 1)"; while s.e.inseln.contains(where: { $0.name == n.name }) { k += 1; n.name = "Insel \(s.e.inseln.count + k)" }; n.dinge = [Ding(art: .app, pfad: "/System/Library/CoreServices/Finder.app")] }
        s.e.inseln.append(n); return n.id
    }
    static func loesche(_ id: String) { merken(); s.e.inseln.removeAll { $0.id == id } }
}
