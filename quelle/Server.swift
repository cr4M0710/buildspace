// Lichtsprung – kleiner Server für das iPhone im selben WLAN: Webseite, Leitung (WebSocket) und Dateiannahme.
import Foundation
import Network
import CryptoKit

enum Namen {
    /// Macht aus einem fremden Dateinamen einen harmlosen: kein Pfad, keine Steuerzeichen, nicht versteckt.
    static func sauber(_ s: String) -> String {
        var n = s.precomposedStringWithCanonicalMapping.replacingOccurrences(of: "\\", with: "/").components(separatedBy: "/").last ?? ""
        n = String(String.UnicodeScalarView(n.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) && $0 != ":" && !($0.value >= 0x202A && $0.value <= 0x202E) && !($0.value >= 0x2066 && $0.value <= 0x2069) }))
        n = n.trimmingCharacters(in: .whitespaces); while n.hasPrefix(".") { n.removeFirst() }
        let e = (n as NSString).pathExtension; var st = (n as NSString).deletingPathExtension
        while st.utf8.count > 180 { st.removeLast() }
        n = e.isEmpty || e.utf8.count > 20 ? st : st + "." + e
        return n.isEmpty ? "Foto.jpg" : n
    }
    /// Überschreibt nie etwas: „Bild.jpg“, „Bild 2.jpg“ …
    static func frei(_ n: String, in o: URL) -> URL {
        let e = (n as NSString).pathExtension, st = (n as NSString).deletingPathExtension; var u = o.appendingPathComponent(n), i = 2
        while FileManager.default.fileExists(atPath: u.path) { u = o.appendingPathComponent(e.isEmpty ? "\(st) \(i)" : "\(st) \(i).\(e)"); i += 1 }
        return u
    }
}

/// Alles läuft auf `Server.q`; Meldungen an die App gehen auf den Hauptfaden.
final class Server {
    static let q = DispatchQueue(label: "lichtsprung.server")
    private var horcher: NWListener?, leitungen: [ObjectIdentifier: Leitung] = [:]
    private(set) var port: UInt16 = 0
    private var _schluessel: String
    let seiten: [String: (Data, String)]
    var rechnername = "Mac", effekt = "regenbogen", ordner: URL, zwischen: URL
    /// Nachricht vom iPhone (Hauptfaden)
    var nachricht: ([String: Any]) -> Void = { _ in }
    var angekommen: (URL, String, Bool) -> Void = { _, _, _ in }
    var stand: (Int) -> Void = { _ in }
    var bereit: (UInt16?) -> Void = { _ in }

    init(schluessel: String, ordner: URL, zwischen: URL, seiten: [String: (Data, String)]) { _schluessel = schluessel; self.ordner = ordner; self.zwischen = zwischen; self.seiten = seiten }

    func start(ab: UInt16) {
        Server.q.async { self.versuche(ab, ab &+ 12) }
    }
    private func versuche(_ p: UInt16, _ bis: UInt16) {
        let par = NWParameters.tcp; par.allowLocalEndpointReuse = true
        if let t = par.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options { t.noDelay = true }
        guard p < bis, let l = try? NWListener(using: par, on: NWEndpoint.Port(rawValue: p)!) else { DispatchQueue.main.async { self.bereit(nil) }; return }
        l.stateUpdateHandler = { [weak self] s in
            guard let self else { return }
            switch s {
            case .ready: self.port = p; DispatchQueue.main.async { self.bereit(p) }
            case .failed: l.cancel(); if self.port == 0 { self.versuche(p + 1, bis) } else { self.port = 0; Server.q.asyncAfter(deadline: .now() + 1) { self.versuche(p, bis) } }
            default: break
            }
        }
        l.newConnectionHandler = { [weak self] c in guard let self else { return }; if self.leitungen.count > 60 { c.cancel(); return }; let x = Leitung(c, self); self.leitungen[ObjectIdentifier(x)] = x; x.los() }
        horcher = l; l.start(queue: Server.q)
    }
    func stopp() { Server.q.async { self.horcher?.cancel(); self.leitungen.values.forEach { $0.zu() } } }
    func neuerSchluessel(_ k: String) { Server.q.async { self._schluessel = k; self.leitungen.values.forEach { $0.zu() } } }
    func setze(ordner o: URL) { Server.q.async { self.ordner = o } }
    func setze(effekt e: String) { Server.q.async { self.effekt = e; self.anAlle(["t": "effekt", "effekt": e]) } }
    fileprivate func anAlle(_ m: [String: Any], ausser: Leitung? = nil) { for l in leitungen.values where l.istWS && l !== ausser { l.sende(m) } }
    fileprivate func weg(_ l: Leitung) { let war = l.istWS; leitungen[ObjectIdentifier(l)] = nil; if war { zaehle() } }
    fileprivate func zaehle() { let n = leitungen.values.filter(\.istWS).count; DispatchQueue.main.async { self.stand(n) } }
    fileprivate func passt(_ k: String?) -> Bool {
        let a = Array(SHA256.hash(data: Data((k ?? "").utf8))), b = Array(SHA256.hash(data: Data(_schluessel.utf8))); var x: UInt8 = 0
        for i in 0..<a.count { x |= a[i] ^ b[i] }; return x == 0
    }
}

final class Leitung {
    let c: NWConnection; unowned let s: Server
    private(set) var istWS = false
    private var puffer = Data(), geschlossen = false, kopfDa = false, stueck = Data(), puls: DispatchSourceTimer?, zuletzt = Date()
    private var datei: FileHandle?, pfad: URL?, soll = 0, ist = 0, ab: [String: String] = [:], gemeldet = 0.0
    init(_ c: NWConnection, _ s: Server) { self.c = c; self.s = s }

    func los() {
        c.stateUpdateHandler = { [weak self] z in switch z { case .failed, .cancelled: self?.ende(); default: break } }
        c.start(queue: Server.q); lies()
        Server.q.asyncAfter(deadline: .now() + 15) { [weak self] in if let self, !self.kopfDa { self.zu() } }
    }
    func zu() { c.cancel(); ende() }
    private func ende() { guard !geschlossen else { return }; geschlossen = true; puls?.cancel(); try? datei?.close(); if let p = pfad { try? FileManager.default.removeItem(at: p) }; s.weg(self) }
    private func lies() {
        c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 18) { [weak self] d, _, fertig, f in
            guard let self, !self.geschlossen else { return }
            if let d, !d.isEmpty { self.zuletzt = Date(); self.nimm(d) }
            if self.geschlossen { return }
            if fertig || f != nil { self.zu() } else { self.lies() }
        }
    }
    private func nimm(_ d: Data) {
        if istWS { puffer.append(d); rahmen(); return }
        if datei != nil { schreibe(d); return }
        if kopfDa { return }
        puffer.append(d)
        guard let r = puffer.range(of: Data("\r\n\r\n".utf8)) else { if puffer.count > 32768 { zu() }; return }
        kopfDa = true; let kopf = String(decoding: puffer[puffer.startIndex..<r.lowerBound], as: UTF8.self), rest = Data(puffer[r.upperBound...]); puffer = Data(); frage(kopf, rest)
    }

    private func frage(_ kopf: String, _ rest: Data) {
        let z = kopf.components(separatedBy: "\r\n"), e = z[0].split(separator: " "); guard e.count == 3, let u = URLComponents(string: String(e[1])) else { return antwort(400) }
        var k: [String: String] = [:]; for x in z.dropFirst() { if let i = x.firstIndex(of: ":") { k[x[..<i].lowercased()] = x[x.index(after: i)...].trimmingCharacters(in: .whitespaces) } }
        for q in u.queryItems ?? [] { ab[q.name] = q.value ?? "" }
        switch (e[0], u.path) {
        case ("GET", "/ws"):
            guard s.passt(ab["k"]), let w = k["sec-websocket-key"] else { return antwort(403) }
            let a = Data(Insecure.SHA1.hash(data: Data((w + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString()
            roh(Data("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: \(a)\r\n\r\n".utf8))
            istWS = true; sende(["t": "hallo", "name": s.rechnername, "effekt": s.effekt]); s.zaehle(); puffer = rest; if !rest.isEmpty { rahmen() }
            let t = DispatchSource.makeTimerSource(queue: Server.q); t.schedule(deadline: .now() + 10, repeating: 10); t.setEventHandler { [weak self] in guard let self else { return }; if Date().timeIntervalSince(self.zuletzt) > 28 { self.zu() } else { self.rahmenRaus(9, Data()) } }; t.resume(); puls = t
        case ("POST", "/datei"):
            guard s.passt(ab["k"]) else { return antwort(403) }
            guard let n = Int(k["content-length"] ?? ""), n >= 0 else { return antwort(411) }
            let frei = (try? s.zwischen.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage) ?? nil
            if let frei, frei > 0, Int64(n) > frei - 500_000_000 { return antwort(507) }
            let p = s.zwischen.appendingPathComponent(UUID().uuidString); guard FileManager.default.createFile(atPath: p.path, contents: nil), let h = try? FileHandle(forWritingTo: p) else { return antwort(500) }
            pfad = p; datei = h; soll = n; schreibe(rest)
        case ("GET", _):
            if let x = s.seiten[u.path] { antwort(200, x.0, x.1) } else { antwort(404) }
        default: antwort(405)
        }
    }
    private func schreibe(_ d: Data) {
        let t = d.prefix(soll - ist)
        do { try datei?.write(contentsOf: t) } catch { return antwort(507) }
        ist += t.count; let id = ab["id"] ?? "", i = Int(ab["i"] ?? "") ?? 0, n = max(1, Int(ab["n"] ?? "") ?? 1), f = (Double(i) + (soll > 0 ? Double(ist) / Double(soll) : 1)) / Double(n)
        if f - gemeldet > 0.02 { gemeldet = f; DispatchQueue.main.async { [s] in s.nachricht(["t": "teil", "id": id, "f": min(1, f)]) } }
        guard ist >= soll, let p = pfad else { return }
        try? datei?.close(); datei = nil
        do {
            let ziel = Namen.frei(Namen.sauber(ab["name"] ?? ""), in: s.ordner)
            // Herkunft vermerken, damit macOS bei Programmen und Dokumenten wie bei jedem Download nachfragt.
            let q = "0081;\(String(Int(Date().timeIntervalSince1970), radix: 16));Lichtsprung;\(UUID().uuidString)"; _ = q.withCString { setxattr(p.path, "com.apple.quarantine", $0, strlen($0), 0, 0) }
            try FileManager.default.moveItem(at: p, to: ziel); pfad = nil
            let letzte = i >= n - 1; DispatchQueue.main.async { [s] in s.angekommen(ziel, id, letzte) }; antwort(200, Data("ok".utf8), "text/plain")
        } catch { antwort(500) }
    }
    private func antwort(_ n: Int, _ d: Data = Data(), _ typ: String = "text/plain") {
        let w = [200: "OK", 400: "Bad Request", 403: "Forbidden", 404: "Not Found", 405: "Method Not Allowed", 411: "Length Required", 500: "Server Error", 507: "Insufficient Storage"][n] ?? "OK"
        var a = Data("HTTP/1.1 \(n) \(w)\r\nContent-Type: \(typ)\r\nContent-Length: \(d.count)\r\nCache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nX-Frame-Options: DENY\r\nReferrer-Policy: no-referrer\r\nConnection: close\r\n\r\n".utf8); a.append(d)
        c.send(content: a, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { [weak self] _ in Server.q.asyncAfter(deadline: .now() + 0.5) { self?.zu() } })
    }
    private func roh(_ d: Data) { c.send(content: d, completion: .contentProcessed { _ in }) }

    // WebSocket
    func sende(_ m: [String: Any]) { if let d = try? JSONSerialization.data(withJSONObject: m) { rahmenRaus(1, d) } }
    private func rahmenRaus(_ art: UInt8, _ d: Data) {
        var a = Data([0x80 | art]); let n = d.count
        if n < 126 { a.append(UInt8(n)) } else if n < 65536 { a.append(contentsOf: [126, UInt8(n >> 8), UInt8(n & 255)]) } else { a.append(127); for i in (0..<8).reversed() { a.append(UInt8((n >> (8 * i)) & 255)) } }
        a.append(d); roh(a)
    }
    private func rahmen() {
        while !geschlossen {
            let b = [UInt8](puffer.prefix(14)); guard b.count >= 2 else { return }
            var n = Int(b[1] & 127), o = 2; guard b[1] & 128 != 0 else { return zu() }
            if n == 126 { guard b.count >= 4 else { return }; n = Int(b[2]) << 8 | Int(b[3]); o = 4 } else if n == 127 { guard b.count >= 10 else { return }; if b[2] | b[3] | b[4] | b[5] != 0 { return zu() }; n = b[6...9].reduce(0) { $0 << 8 | Int($1) }; o = 10 }
            guard n <= 4_000_000 else { return zu() }; guard puffer.count >= o + 4 + n else { return }
            let m = Array(b[o..<o + 4]); var d = [UInt8](puffer.dropFirst(o + 4).prefix(n)); for i in 0..<n { d[i] ^= m[i & 3] }
            puffer = Data(puffer.dropFirst(o + 4 + n)); let art = b[0] & 15
            switch art {
            case 0, 1, 2: stueck.append(contentsOf: d); if stueck.count > 4_000_000 { return zu() }; if b[0] & 128 != 0 { let x = stueck; stueck = Data(); if let j = try? JSONSerialization.jsonObject(with: x) as? [String: Any] { empfangen(j) } }
            case 8: return zu()
            case 9: rahmenRaus(10, Data(d))
            default: break
            }
        }
    }
    private func empfangen(_ m: [String: Any]) {
        if m["t"] as? String == "effekt", let e = m["effekt"] as? String, EFFEKTE.contains(where: { $0.0 == e }) { s.effekt = e; s.anAlle(m, ausser: self) }
        DispatchQueue.main.async { [s] in s.nachricht(m) }
    }
}
let EFFEKTE = [("regenbogen", "Regenbogen"), ("portal", "Portal"), ("vulkan", "Vulkan"), ("handball", "Handball")]
