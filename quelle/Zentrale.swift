// Lichtsprung – Einstellungen und Ablauf: verbindet Server, Bühne und Ablageordner.
import AppKit
import SwiftUI
import SystemConfiguration
import ServiceManagement

@MainActor final class Zentrale: ObservableObject {
    static var s: Zentrale!
    @Published var verbunden = 0
    @Published var port: UInt16?
    @Published var startFehler = false
    @Published var mitIP = false
    @Published var effekt: String { didSet { d.set(effekt, forKey: "effekt"); if effekt != oldValue { server.setze(effekt: effekt) } } }
    @Published var ordner: URL { didSet { d.set(ordner.path, forKey: "ordner"); server.setze(ordner: ordner) } }
    @Published var kopieren: Bool { didSet { d.set(kopieren, forKey: "kopieren") } }
    @Published var autostart = SMAppService.mainApp.status == .enabled
    @Published var schluessel: String
    @Published var zuletzt: [URL] = []
    let server: Server, buehne: Buehne, d: UserDefaults
    private var stapel: [String: [URL]] = [:]

    init(defaults: UserDefaults, ordner o: URL?, zwischen: URL) {
        d = defaults
        let k = defaults.string(forKey: "schluessel") ?? Self.neuerCode(); defaults.set(k, forKey: "schluessel"); schluessel = k
        let e = defaults.string(forKey: "effekt") ?? "regenbogen"; effekt = e; kopieren = defaults.bool(forKey: "kopieren")
        let tisch = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
        var z = o ?? defaults.string(forKey: "ordner").map { URL(fileURLWithPath: $0, isDirectory: true) } ?? tisch
        if !FileManager.default.fileExists(atPath: z.path) { z = tisch }; ordner = z
        try? FileManager.default.removeItem(at: zwischen); try? FileManager.default.createDirectory(at: zwischen, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        func lies(_ n: String) -> Data { (try? Data(contentsOf: Bundle.main.resourceURL!.appendingPathComponent("web/" + n))) ?? Data() }
        let licht = String(decoding: lies("licht.js"), as: UTF8.self)
        func seite(_ n: String) -> String { String(decoding: lies(n), as: UTF8.self).replacingOccurrences(of: "/*LICHT*/", with: licht) }
        var s: [String: (Data, String)] = ["/": (Data(seite("handy.html").utf8), "text/html; charset=utf-8"), "/symbol.png": (lies("symbol.png"), "image/png")]
        for x in EFFEKTE { s["/vorschau/\(x.0).jpg"] = (lies("vorschau/\(x.0).jpg"), "image/jpeg") }
        server = Server(schluessel: k, ordner: z, zwischen: zwischen, seiten: s); server.effekt = e; server.rechnername = (SCDynamicStoreCopyComputerName(nil, nil) as String?) ?? "Mac"
        buehne = Buehne(html: seite("mac.html"))
        server.nachricht = { m in MainActor.assumeIsolated { [weak self] in self?.nimm(m) } }
        server.angekommen = { u, id, l in MainActor.assumeIsolated { [weak self] in self?.da(u, id, l) } }
        server.stand = { n in MainActor.assumeIsolated { [weak self] in guard let self else { return }; self.verbunden = n; if n == 0 { self.buehne.sag(["t": "zurueck"]) } } }
        server.bereit = { p in MainActor.assumeIsolated { [weak self] in guard let self else { return }; self.port = p; self.startFehler = p == nil; if let p { self.d.set(Int(p), forKey: "port") } } }
    }
    func los() { let p = d.integer(forKey: "port"); server.start(ab: p > 1024 && p < 65000 ? UInt16(p) : 47470) }

    private func nimm(_ m: [String: Any]) {
        guard let t = m["t"] as? String else { return }; var m = m
        switch t {
        case "effekt": if let e = m["effekt"] as? String, EFFEKTE.contains(where: { $0.0 == e }) { effekt = e }; return
        case "start": m["effekt"] = effekt; if let b = m["bild"] as? String, !b.hasPrefix("data:image/jpeg;base64,") { m["bild"] = "" }; buehne.zeige()
        case "los": let z = landeplatz(); m["ziel"] = ["x": z.x, "y": z.y]
        case "zieh", "zurueck", "teil", "fehler": break
        default: return
        }
        buehne.sag(m)
    }
    private func da(_ u: URL, _ id: String, _ letzte: Bool) {
        zuletzt.insert(u, at: 0); zuletzt = Array(zuletzt.prefix(6)); stapel[id, default: []].append(u); guard letzte else { return }
        let alle = stapel.removeValue(forKey: id) ?? [u]; buehne.sag(["t": "fertig", "id": id])
        if kopieren { let p = NSPasteboard.general; p.clearContents(); p.writeObjects(alle.map { $0 as NSURL }) }
    }
    /// Ungefähr dort, wo der Finder das nächste Symbol ablegt (oben rechts, dann nach unten); sonst beim Menüleistensymbol.
    private func landeplatz() -> CGPoint {
        let f = buehne.fenster.frame, tisch = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
        guard ordner.standardizedFileURL == tisch.standardizedFileURL else { return CGPoint(x: f.width - 220, y: 14) }
        let n = (try? FileManager.default.contentsOfDirectory(at: ordner, includingPropertiesForKeys: nil, options: .skipsHiddenFiles).count) ?? 0, reihen = max(1, Int((f.height - 150) / 112)), i = min(n, reihen * 6 - 1)
        return CGPoint(x: f.width - 62 - CGFloat(i / reihen) * 110, y: 84 + CGFloat(i % reihen) * 112)
    }

    /// Zeigt den gewählten Effekt ohne iPhone.
    func vorfuehren(_ e: String? = nil) {
        let id = "vor\(Date().timeIntervalSince1970)", b = (try? Data(contentsOf: Bundle.main.resourceURL!.appendingPathComponent("web/beispiel.jpg")))?.base64EncodedString() ?? ""
        nimm(["t": "start", "id": id, "n": 1, "seite": "r", "y": 0.45, "bild": "data:image/jpeg;base64," + b]); if let e { buehne.sag(["t": "start", "id": id, "n": 1, "seite": "r", "y": 0.45, "bild": "data:image/jpeg;base64," + b, "effekt": e]) }
        for i in 1...50 { DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.03) { MainActor.assumeIsolated { self.nimm(["t": "zieh", "p": min(1, Double(i) / 22), "y": 0.45, "seite": "r"]) } } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.9) { MainActor.assumeIsolated { self.nimm(["t": "los", "id": id]); self.buehne.sag(["t": "fertig", "id": id]) } }
    }

    // Adresse
    static func neuerCode() -> String { var b = [UInt8](repeating: 0, count: 16); precondition(SecRandomCopyBytes(kSecRandomDefault, 16, &b) == errSecSuccess); return Data(b).base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "") }
    func codeWechseln() { schluessel = Self.neuerCode(); d.set(schluessel, forKey: "schluessel"); server.neuerSchluessel(schluessel) }
    var ip: String? {
        var a: UnsafeMutablePointer<ifaddrs>?; guard getifaddrs(&a) == 0 else { return nil }; defer { freeifaddrs(a) }; var f: [(String, String)] = [], x = a
        while let i = x { defer { x = i.pointee.ifa_next }; guard let s = i.pointee.ifa_addr, s.pointee.sa_family == UInt8(AF_INET), i.pointee.ifa_flags & UInt32(IFF_LOOPBACK) == 0, i.pointee.ifa_flags & UInt32(IFF_UP) != 0 else { continue }; var h = [CChar](repeating: 0, count: 64); getnameinfo(s, socklen_t(s.pointee.sa_len), &h, 64, nil, 0, NI_NUMERICHOST); f.append((String(cString: i.pointee.ifa_name), String(cString: h))) }
        return (f.first { $0.0 == "en0" } ?? f.first { $0.0.hasPrefix("en") } ?? f.first { $0.0.hasPrefix("bridge") })?.1
    }
    var rechner: String { if mitIP, let ip { return ip }; return ((SCDynamicStoreCopyLocalHostName(nil) as String?) ?? "mac") + ".local" }
    var adresse: String? { port.map { "http://\(rechner):\($0)/?k=\(schluessel)" } }
    func setzeAutostart(_ an: Bool) { do { an ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister() } catch {}; autostart = SMAppService.mainApp.status == .enabled }
}
