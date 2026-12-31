// Lichtsprung – prüft die laufende App: echte Übertragung über den Server, iPhone-Seite in WebKit, Bildschirmfotos.
import AppKit
import WebKit

@MainActor enum Probelauf {
    static var fehler = 0
    static func pruef(_ n: String, _ ok: Bool, _ x: Any = "") { print((ok ? "ok      " : "FEHLER  ") + n + (ok ? "" : " \(x)")); fflush(stdout); if !ok { fehler += 1 } }
    static func warte(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
    static func foto(_ o: String, _ n: String) async { let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); p.arguments = ["-x", "\(o)/\(n).png"]; try? p.run(); await warte(0.7) }
    static func post(_ basis: String, _ k: String, _ name: String, _ d: Data, id: String = "x", i: Int = 0, n: Int = 1) async -> Int {
        var c = URLComponents(string: basis + "/datei")!; c.queryItems = [.init(name: "k", value: k), .init(name: "id", value: id), .init(name: "i", value: "\(i)"), .init(name: "n", value: "\(n)"), .init(name: "name", value: name)]
        var r = URLRequest(url: c.url!); r.httpMethod = "POST"; let a = try? await URLSession.shared.upload(for: r, from: d); return (a?.1 as? HTTPURLResponse)?.statusCode ?? -1
    }
    static func los(_ o: String) {
        Task { @MainActor in
            let z = Zentrale.s!, fm = FileManager.default, ziel = z.ordner; await warte(2.5)
            guard let port = z.port else { pruef("Server läuft", false); exit(1) }; let basis = "http://127.0.0.1:\(port)", k = z.schluessel
            pruef("Server läuft", true); pruef("Adresse", z.adresse?.contains(".local:\(port)/?k=") == true, z.adresse ?? "")
            // Dateien
            var gross = Data(count: 30_000_000); gross.withUnsafeMutableBytes { arc4random_buf($0.baseAddress!, 30_000_000) }
            pruef("große Datei angenommen", await post(basis, k, "Film.mov", gross) == 200); pruef("Inhalt gleich", (try? Data(contentsOf: ziel.appendingPathComponent("Film.mov"))) == gross)
            pruef("leere Datei", await post(basis, k, "leer.txt", Data()) == 200)
            pruef("falscher Code abgelehnt", await post(basis, "falsch", "boese.jpg", Data([1])) == 403 && !fm.fileExists(atPath: ziel.appendingPathComponent("boese.jpg").path))
            _ = await post(basis, k, "../../ausbruch.txt", Data([1])); pruef("Pfad entschärft", fm.fileExists(atPath: ziel.appendingPathComponent("ausbruch.txt").path) && !fm.fileExists(atPath: ziel.deletingLastPathComponent().appendingPathComponent("ausbruch.txt").path))
            _ = await post(basis, k, "Film.mov", Data([7])); pruef("nichts überschrieben", fm.fileExists(atPath: ziel.appendingPathComponent("Film 2.mov").path) && (try? Data(contentsOf: ziel.appendingPathComponent("Film.mov")))?.count == 30_000_000)
            pruef("Namen", Namen.sauber(".versteckt.jpg") == "versteckt.jpg" && Namen.sauber("a\\b/c:d.png") == "cd.png" && Namen.sauber("..") == "Foto.jpg" && Namen.sauber("Größe ä.HEIC") == "Größe ä.HEIC", [Namen.sauber(".versteckt.jpg"), Namen.sauber("a\\b/c:d.png"), Namen.sauber("..")])
            pruef("nichts liegen geblieben", (try? fm.contentsOfDirectory(atPath: z.server.zwischen.path).count) == 0); await warte(0.5)
            // iPhone-Seite in WebKit: verbinden, Foto auswählen, ziehen, loslassen
            Fenster.s.zeigen(); await warte(1); await foto(o, "1-fenster")
            let w = NSWindow(contentRect: NSRect(x: 60, y: 120, width: 390, height: 640), styleMask: [.titled], backing: .buffered, defer: false), v = WKWebView(frame: NSRect(x: 0, y: 0, width: 390, height: 640)); w.isReleasedWhenClosed = false; w.contentView = v
            Fenster.s.win?.orderOut(nil); w.makeKeyAndOrderFront(nil); v.load(URLRequest(url: URL(string: "\(basis)/?k=\(k)")!)); await warte(2.5); pruef("iPhone-Seite verbunden", z.verbunden == 1, z.verbunden)
            let js = """
            (async()=>{const r=await fetch('/vorschau/portal.jpg'),b=await r.blob();const t=new DataTransfer();for(const n of ['Foto A.jpg','Foto B.jpg'])t.items.add(new File([b],n,{type:'image/jpeg'}));const i=document.getElementById('fotos');i.files=t.files;i.dispatchEvent(new Event('change'))})();0
            """
            _ = try? await v.evaluateJavaScript(js); await warte(1.5)
            _ = try? await v.evaluateJavaScript("B.still=false;0"); _ = try? await z.buehne.web.evaluateJavaScript("B.still=false;0")   // die Bau-Maschine hat „Bewegung reduzieren“ an
            for (i, e) in EFFEKTE.enumerated() {
                z.effekt = e.0; await warte(0.4)
                _ = try? await v.evaluateJavaScript("window.F=(t,x,y)=>(t==='mousedown'?document.querySelector('.b'):window).dispatchEvent(new MouseEvent(t,{clientX:x,clientY:y,bubbles:true}));window.R=document.querySelector('.b').getBoundingClientRect();F('mousedown',R.x+50,R.y+50);0")
                for s in 1...14 { _ = try? await v.evaluateJavaScript("F('mousemove',\(70 - s * 3)+R.x,R.y+50+\(s * 6));0"); await warte(0.03) }
                await warte(0.9); pruef("\(e.1): Bühne sichtbar", z.buehne.sichtbar); await foto(o, "2-\(i)-\(e.0)-a"); _ = try? await v.evaluateJavaScript("F('mouseup',30,200);0"); await warte([0.1, 0.35, 0.9, 0.5][i]); await foto(o, "2-\(i)-\(e.0)-b"); await warte(4.5)
                pruef("\(e.1): angekommen", fm.fileExists(atPath: ziel.appendingPathComponent(i == 0 ? "Foto A.jpg" : "Foto A \(i + 1).jpg").path), (try? fm.contentsOfDirectory(atPath: ziel.path)) ?? []); pruef("\(e.1): Bühne wieder weg", !z.buehne.sichtbar)
            }
            if let r = try? await z.buehne.web.evaluateJavaScript("[!!B.licht.gl,innerWidth,innerHeight,devicePixelRatio].join()") { print("Bühne:", r) }
            let q = ziel.appendingPathComponent("Foto A.jpg"); pruef("Herkunft vermerkt", getxattr(q.path, "com.apple.quarantine", nil, 0, 0, 0) > 0)
            let alt = z.schluessel; z.codeWechseln(); await warte(1); pruef("neuer Code trennt", z.verbunden == 0 && z.schluessel != alt); pruef("alter Code ungültig", await post(basis, alt, "alt.jpg", Data([1])) == 403)
            w.orderOut(nil); print("Probelauf: \(fehler) Fehler"); fflush(stdout); exit(fehler == 0 ? 0 : 1)
        }
    }
}
