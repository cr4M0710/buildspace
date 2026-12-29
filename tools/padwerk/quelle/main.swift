// Padwerk – App: Menüleiste, Einstellungsfenster, Zusammenspiel aller Teile.
import AppKit
import SwiftUI
import WebKit
import ServiceManagement
import UniformTypeIdentifiers

final class Padwerk: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate, NSWindowDelegate, NSMenuDelegate {
    static let ordner = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Padwerk")
    static var datei: URL { ordner.appendingPathComponent("belegung.json") }

    var konfig = Konfiguration()
    var roh: Dict?
    let gesten = Gestensteuerung()
    lazy var waechter = Waechter(gesten)
    let anzeige = Anzeige()
    var lauf: Reglerlauf?
    var symbol: NSStatusItem?
    var fenster: NSWindow?
    var web: WKWebView?
    var bereit = false
    var vorschau: String?          // im Einstellungsfenster gerade bearbeitete Belegung
    var lernen = false             // Form wird gerade beigebracht
    var aufnahme: Any?
    var erlaubt = false
    var letztesLive = 0.0
    let fotoOrdner: String?

    init(fotos: String? = nil) { fotoOrdner = fotos; super.init() }

    // MARK: Start

    func applicationDidFinishLaunching(_ n: Notification) {
        menueBauen()
        laden()
        verdrahten()
        symbol = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        symbol?.button?.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left.filled", accessibilityDescription: "Padwerk")
        let m = NSMenu(); m.delegate = self
        symbol?.menu = m
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { Trackpad.geteilt.starten() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.waechter.ausschalten()
        }
        rechtePruefen()
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.rechtePruefen() }
        Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in Trackpad.geteilt.pruefen() }
        Trackpad.geteilt.pruefen()
        if roh == nil || !erlaubt || fotoOrdner != nil { oeffnen() }
    }

    func applicationWillTerminate(_ n: Notification) {
        waechter.beenden()
        CGAssociateMouseAndMouseCursorPosition(1)
        Trackpad.geteilt.anhalten()
    }

    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { oeffnen(); return true }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }

    func rechtePruefen() {
        let neu = AXIsProcessTrusted()
        if neu != erlaubt { erlaubt = neu; if !neu { waechter.beenden() }; melden(statusDaten()) }
        anwenden()
    }

    func laden() {
        guard let d = try? Data(contentsOf: Self.datei) else { return }
        guard let j = try? JSONSerialization.jsonObject(with: d) as? Dict else {
            // Unlesbare Datei nicht überschreiben, sondern beiseitelegen
            let ziel = Self.ordner.appendingPathComponent("belegung-defekt-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: Self.datei, to: ziel)
            return
        }
        roh = j
        konfig = Konfiguration(j)
    }

    func sichern(_ j: Dict) {
        roh = j
        konfig = Konfiguration(j)
        do {
            try FileManager.default.createDirectory(at: Self.ordner, withIntermediateDirectories: true)
            try JSONSerialization.data(withJSONObject: j, options: [.prettyPrinted, .sortedKeys]).write(to: Self.datei, options: .atomic)
        } catch { melden(["t": "fehler", "text": "Speichern hat nicht geklappt: \(error.localizedDescription)"]) }
        waechter.ausschalten()
        anwenden()
    }

    func anwenden() {
        waechter.tasten = konfig.tasten
        waechter.modus = konfig.modus
        anzeige.ort = konfig.ort
        if konfig.an && erlaubt { waechter.starten() } else if waechter.laeuft { waechter.beenden() }
    }

    // MARK: Gesten → Aktionen

    func verdrahten() {
        Trackpad.geteilt.empfaenger = { [weak self] finger, verhaeltnis in
            guard let self else { return }
            self.gesten.seitenverhaeltnis = verhaeltnis
            self.gesten.bild(finger)
            if self.gesten.sitzung != nil, let f = finger.first, self.konfig.anzeige == "pad" { self.anzeige.stand.finger = Punkt(f.x, f.y) }
            self.live(finger)
        }
        waechter.scharf = { [weak self] an in
            guard let self else { return }
            if an { self.belegungWaehlen() }
            if self.konfig.anzeige == "pad" {
                if an {
                    self.anzeige.leeren()
                    self.anzeige.stand.belegung = self.gesten.belegung
                    self.anzeige.stand.ganzesPad = true
                    // Kurzer Moment Geduld, damit normale Tastenkürzel nichts aufblitzen lassen
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { if self.gesten.scharf { self.anzeige.zeigen() } }
                } else { self.anzeige.weg(nach: 0.35) }
            }
            self.melden(["t": "scharf", "an": an, "layout": self.gesten.belegung?.id ?? ""])
        }
        gesten.beginn = { [weak self] z in
            guard let self else { return }
            self.waechter.festhalten()
            self.waechter.nachlaufSchluckt = z != .mitte
            self.anzeige.leeren()
            self.anzeige.stand.zone = z
            self.anzeige.stand.ganzesPad = self.konfig.anzeige == "pad"
            if let r = self.gesten.belegung?.regler(z) {
                let l = Reglerlauf(r)
                l.tick = { [weak self] stark in self?.ticken(stark) }
                self.lauf = l
                self.zeige(r.name, r.symbol)
                self.anzeige.stand.fuellung = l.fuellung
            }
        }
        gesten.schieben = { [weak self] z, d in
            guard let self, let l = self.lauf else { return }
            l.schiebe(d)
            self.anzeige.stand.fuellung = l.fuellung
            self.anzeige.stand.richtung = l.richtung
            self.melden(["t": "wert", "zone": z.schluessel, "fuellung": l.fuellung as Any? ?? NSNull(), "richtung": l.richtung])
        }
        gesten.ueber = { [weak self] z in
            guard let self else { return }
            self.anzeige.stand.zone = z
            if let z, let a = self.gesten.belegung?.aktion(z) {
                self.ticken()
                self.zeige(a.name, a.symbol)
                self.anzeige.stand.gedimmt = a.leer
            } else { self.zeige("Abgebrochen", "xmark"); self.anzeige.stand.gedimmt = true }
        }
        gesten.tippen = { [weak self] z in
            guard let self, let a = self.gesten.belegung?.aktion(z) else { return }
            self.ausfuehren(a, zone: z.schluessel)
        }
        gesten.zeichnet = { [weak self] l in
            guard let self else { return }
            self.waechter.nachlaufSchluckt = true
            if self.anzeige.stand.titel.isEmpty { self.zeige(self.lernen ? "Form lernen" : "Zeichnen", "scribble") }
            self.anzeige.stand.linie = l
        }
        gesten.gezeichnet = { [weak self] l in
            guard let self else { return }
            let p = l.map { [($0.x * 1000).rounded() / 1000, ($0.y * 1000).rounded() / 1000] }
            if self.lernen { self.ticken(true); self.melden(["t": "strich", "punkte": p]); return }
            let nutzbar = self.konfig.formen.filter { self.gesten.belegung?.formen[$0.id]?.leer == false }
            if let (f, _) = Formen.erkenne(l, in: nutzbar), let a = self.gesten.belegung?.formen[f.id] {
                self.zeige(a.name, a.symbol)
                self.melden(["t": "form", "id": f.id])
                self.ausfuehren(a, zone: "middle")
            } else {
                self.zeige("Nicht erkannt", "questionmark"); self.anzeige.stand.gedimmt = true
                self.melden(["t": "form", "id": NSNull()])
            }
        }
        gesten.ende = { [weak self] _ in
            guard let self else { return }
            self.lauf?.beenden(); self.lauf = nil
            self.waechter.loslassen()
            self.anzeige.stand.finger = nil
            if self.konfig.anzeige == "pad" && self.gesten.scharf {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { if self.gesten.sitzung == nil { self.anzeige.leeren() } }
            } else { self.anzeige.weg(nach: 0.7) }
        }
    }

    func belegungWaehlen() {
        let vorn = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        if vorn == Bundle.main.bundleIdentifier, let v = vorschau, let b = konfig.belegungen.first(where: { $0.id == v }) { gesten.belegung = b }
        else { gesten.belegung = konfig.belegung(fuer: vorn) }
        if lernen, var b = gesten.belegung {      // beim Lernen ist das ganze Pad Zeichenfläche
            b.links.an = false; b.rechts.an = false; b.unten.an = false; b.obenAn = false; b.mitte = "zeichnen"
            gesten.belegung = b
        }
    }

    func zeige(_ titel: String, _ symbol: String) {
        guard konfig.anzeige != "aus" else { return }
        anzeige.stand.titel = titel
        anzeige.stand.symbol = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) == nil ? "command" : symbol
        anzeige.zeigen()
    }

    func ticken(_ stark: Bool = false) { if konfig.haptik { Trackpad.geteilt.ticken(konfig.haptikStaerke, kraeftig: stark) } }

    func ausfuehren(_ a: Aktion, zone: String) {
        guard !a.leer else { return }
        ticken(true)
        melden(["t": "ausgeloest", "zone": zone])
        Ausfuehren.los(a)
    }

    func live(_ finger: [Finger]) {
        guard fenster?.isVisible == true else { return }
        let jetzt = ProcessInfo.processInfo.systemUptime
        guard finger.isEmpty || jetzt - letztesLive > 1.0 / 60 else { return }
        letztesLive = jetzt
        melden(["t": "finger", "f": finger.map { [$0.x, $0.y] }, "zone": gesten.sitzung.map { ($0.aktuell ?? $0.zone).schluessel } ?? ""])
    }

    // MARK: Menüleiste

    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        let zeile = { (t: String, s: Selector?, k: String) -> NSMenuItem in
            let i = NSMenuItem(title: t, action: s, keyEquivalent: k); i.target = self; m.addItem(i); return i
        }
        if !erlaubt { _ = zeile("Freigabe fehlt – jetzt einrichten …", #selector(oeffnen), "") ; m.addItem(.separator()) }
        let an = zeile("Padwerk ist an", #selector(umschalten), ""); an.state = konfig.an ? .on : .off
        let vorn = NSWorkspace.shared.frontmostApplication
        if let b = konfig.belegung(fuer: vorn?.bundleIdentifier) { zeile("Belegung: \(b.name)", nil, "").isEnabled = false }
        m.addItem(.separator())
        _ = zeile("Einstellungen …", #selector(oeffnen), ",")
        _ = zeile("Padwerk beenden", #selector(schluss), "q")
    }

    @objc func umschalten() {
        guard var j = roh else { oeffnen(); return }
        j["enabled"] = !konfig.an
        sichern(j)
        melden(["t": "config", "config": j])
    }
    @objc func schluss() { NSApp.terminate(nil) }

    /// Ohne „Bearbeiten“-Menü gäbe es im Fenster kein ⌘C/⌘V.
    func menueBauen() {
        let haupt = NSMenu()
        let app = NSMenuItem(); haupt.addItem(app)
        app.submenu = NSMenu()
        app.submenu?.addItem(withTitle: "Padwerk beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let bearbeiten = NSMenuItem(); haupt.addItem(bearbeiten)
        let b = NSMenu(title: "Bearbeiten"); bearbeiten.submenu = b
        b.addItem(withTitle: "Widerrufen", action: Selector(("undo:")), keyEquivalent: "z")
        b.addItem(withTitle: "Wiederholen", action: Selector(("redo:")), keyEquivalent: "Z")
        b.addItem(withTitle: "Ausschneiden", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        b.addItem(withTitle: "Kopieren", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        b.addItem(withTitle: "Einsetzen", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        b.addItem(withTitle: "Alles auswählen", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        let fensterMenue = NSMenuItem(); haupt.addItem(fensterMenue)
        fensterMenue.submenu = NSMenu(title: "Fenster")
        fensterMenue.submenu?.addItem(withTitle: "Schließen", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        NSApp.mainMenu = haupt
    }

    // MARK: Einstellungsfenster

    @objc func oeffnen() {
        if fenster == nil {
            let k = WKWebViewConfiguration()
            k.userContentController.add(self, name: "pad")
            let w = WKWebView(frame: .zero, configuration: k)
            w.navigationDelegate = self
            web = w
            let f = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1240, height: 820),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            f.title = "Padwerk"
            f.minSize = NSSize(width: 980, height: 660)
            f.isReleasedWhenClosed = false
            f.delegate = self
            f.contentView = w
            f.center()
            f.setFrameAutosaveName("PadwerkFenster")
            fenster = f
            if let u = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "ui") {
                w.loadFileURL(u, allowingReadAccessTo: u.deletingLastPathComponent())
            }
        }
        NSApp.setActivationPolicy(.regular)
        fenster?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        melden(statusDaten())
    }

    func windowWillClose(_ n: Notification) {
        lernen = false
        aufnahmeStoppen()
        melden(["t": "zu"])
        NSApp.setActivationPolicy(.accessory)
    }

    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let u = a.request.url, !u.isFileURL {
            if u.scheme == "https" { NSWorkspace.shared.open(u) }
            decisionHandler(.cancel)
        } else { decisionHandler(.allow) }
    }

    func melden(_ d: Dict) {
        guard bereit, let w = web, let j = try? JSONSerialization.data(withJSONObject: d), let s = String(data: j, encoding: .utf8) else { return }
        w.evaluateJavaScript("window.padwerk&&window.padwerk(\(s))")
    }

    func statusDaten() -> Dict {
        ["t": "status", "erlaubt": erlaubt, "pads": Trackpad.geteilt.anzahl, "login": SMAppService.mainApp.status == .enabled,
         "ort": Bundle.main.bundlePath.hasPrefix("/Applications/") || Bundle.main.bundlePath.contains("/Applications/"),
         "version": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"]
    }

    func userContentController(_ c: WKUserContentController, didReceive n: WKScriptMessage) {
        guard let d = n.body as? Dict, let t = d["t"] as? String else { return }
        switch t {
        case "bereit":
            bereit = true
            melden(["t": "config", "config": roh as Any? ?? NSNull()])
            melden(statusDaten())
            if fotoOrdner != nil { fotografieren() }
        case "sichern": if let j = d["config"] as? Dict { sichern(j) }
        case "vorschau": vorschau = d["id"] as? String
        case "lernen": lernen = flag(d["an"], false); waechter.ausschalten()
        case "apps": appsSenden()
        case "waehlen": dateiWaehlen(ordner: flag(d["ordner"], false))
        case "kurzbefehle": kurzbefehleSenden()
        case "aufnahme": flag(d["an"], false) ? aufnahmeStarten() : aufnahmeStoppen()
        case "recht":
            _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
            if let u = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") { NSWorkspace.shared.open(u) }
        case "rechtNeu":     // nach einem Update hält macOS die alte Freigabe fest
            Ausfuehren.starte("/usr/bin/tccutil", ["reset", "Accessibility", Bundle.main.bundleIdentifier ?? "de.buildspaceos.padwerk"])
        case "login":
            do { if flag(d["an"], false) { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
            catch { melden(["t": "fehler", "text": "Autostart ließ sich nicht ändern. Liegt Padwerk im Ordner Programme?"]) }
            melden(statusDaten())
        case "export": exportieren(d["text"] as? String ?? "", name: d["name"] as? String ?? "Belegung")
        case "import": importieren()
        case "ticken": Trackpad.geteilt.ticken(Int(num(d["staerke"], 2)))
        default: break
        }
    }

    func appsSenden() {
        DispatchQueue.global(qos: .userInitiated).async {
            let fm = FileManager.default
            var liste: [String: Dict] = [:]
            let orte = ["/Applications", "/Applications/Utilities", "/System/Applications", "/System/Applications/Utilities",
                        "/System/Cryptexes/App/System/Applications", NSHomeDirectory() + "/Applications"]
            var pfade = orte.flatMap { o in (try? fm.contentsOfDirectory(atPath: o))?.map { o + "/" + $0 } ?? [] }
            for p in pfade where !p.hasSuffix(".app") && !p.hasSuffix("/Utilities") {   // Unterordner wie „Microsoft Office“
                pfade += (try? fm.contentsOfDirectory(atPath: p))?.map { p + "/" + $0 } ?? []
            }
            pfade.append("/System/Library/CoreServices/Finder.app")
            for p in pfade where p.hasSuffix(".app") {
                guard let b = Bundle(path: p), let id = b.bundleIdentifier, liste[id] == nil else { continue }
                let name = fm.displayName(atPath: p).replacingOccurrences(of: ".app", with: "")
                let bild = NSWorkspace.shared.icon(forFile: p)
                liste[id] = ["bundle": id, "name": name, "icon": Self.png(bild, 64)]
            }
            let fertig = liste.values.sorted { ($0["name"] as! String).localizedCaseInsensitiveCompare($1["name"] as! String) == .orderedAscending }
            DispatchQueue.main.async { self.melden(["t": "apps", "apps": fertig]) }
        }
    }

    static func png(_ b: NSImage, _ px: Int) -> String {
        guard let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                                       hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return "" }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
        b.draw(in: NSRect(x: 0, y: 0, width: px, height: px))
        NSGraphicsContext.restoreGraphicsState()
        guard let d = r.representation(using: .png, properties: [:]) else { return "" }
        return "data:image/png;base64," + d.base64EncodedString()
    }

    func dateiWaehlen(ordner: Bool) {
        let p = NSOpenPanel()
        p.canChooseFiles = !ordner; p.canChooseDirectories = ordner
        p.prompt = "Auswählen"
        guard let f = fenster else { return }
        p.beginSheetModal(for: f) { [weak self] r in
            guard r == .OK, let u = p.url else { return }
            self?.melden(["t": "gewaehlt", "path": u.path, "name": FileManager.default.displayName(atPath: u.path)])
        }
    }

    func kurzbefehleSenden() {
        DispatchQueue.global(qos: .userInitiated).async {
            let p = Process(), rohr = Pipe()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts"); p.arguments = ["list"]
            p.standardOutput = rohr; p.standardError = FileHandle.nullDevice
            var namen: [String] = []
            if (try? p.run()) != nil {
                let d = rohr.fileHandleForReading.readDataToEndOfFile()
                p.waitUntilExit()
                namen = String(decoding: d, as: UTF8.self).split(separator: "\n").map(String.init)
            }
            DispatchQueue.main.async { self.melden(["t": "kurzbefehle", "namen": namen]) }
        }
    }

    func aufnahmeStarten() {
        aufnahmeStoppen()
        aufnahme = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self else { return e }
            var m: [String] = []
            if e.modifierFlags.contains(.control) { m.append("ctrl") }
            if e.modifierFlags.contains(.option) { m.append("alt") }
            if e.modifierFlags.contains(.shift) { m.append("shift") }
            if e.modifierFlags.contains(.command) { m.append("cmd") }
            self.aufnahmeStoppen()
            self.melden(["t": "taste", "code": Int(e.keyCode), "m": m, "name": Tastatur.name(Int(e.keyCode))])
            return nil
        }
    }
    func aufnahmeStoppen() { if let a = aufnahme { NSEvent.removeMonitor(a); aufnahme = nil } }

    func exportieren(_ text: String, name: String) {
        let p = NSSavePanel()
        p.nameFieldStringValue = name + ".padwerk"
        guard let f = fenster else { return }
        p.beginSheetModal(for: f) { [weak self] r in
            guard r == .OK, let u = p.url else { return }
            do { try text.write(to: u, atomically: true, encoding: .utf8); self?.melden(["t": "hinweis", "text": "Gespeichert: \(u.lastPathComponent)"]) }
            catch { self?.melden(["t": "fehler", "text": "Speichern hat nicht geklappt: \(error.localizedDescription)"]) }
        }
    }

    func importieren() {
        let p = NSOpenPanel()
        p.allowedContentTypes = [UTType(filenameExtension: "padwerk") ?? .json, .json]
        guard let f = fenster else { return }
        p.beginSheetModal(for: f) { [weak self] r in
            guard r == .OK, let u = p.url else { return }
            guard let d = try? Data(contentsOf: u), d.count < 2_000_000, let s = String(data: d, encoding: .utf8) else {
                self?.melden(["t": "fehler", "text": "Diese Datei lässt sich nicht lesen."]); return
            }
            self?.melden(["t": "import", "text": s])
        }
    }

    // MARK: Fotos für die automatische Prüfung

    func fotografieren() {
        guard let o = fotoOrdner, let w = web else { return }
        func sichernBild(_ b: NSImage?, _ n: String) {
            guard let t = b?.tiffRepresentation, let r = NSBitmapImageRep(data: t), let d = r.representation(using: .png, properties: [:]) else { print("kein Bild: \(n)"); return }
            try? d.write(to: URL(fileURLWithPath: o + "/" + n + ".png"))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            w.takeSnapshot(with: nil) { b, f in
                if let f { print("Schnappschuss: \(f)") }
                sichernBild(b, "fenster")
                print("Belegungen nach Start: \(self.konfig.belegungen.count), Formen: \(self.konfig.formen.count)")
                // Anzeige mit echter Belegung
                self.anzeige.leeren()
                self.zeige("Lautstärke", "speaker.wave.2.fill")
                self.anzeige.stand.fuellung = 0.62
                func rendern(_ n: String) {
                    let h = NSHostingView(rootView: AnzeigeBild(s: self.anzeige.stand).background(Color(white: 0.55)))
                    h.frame = NSRect(origin: .zero, size: h.fittingSize)
                    let fw = NSWindow(contentRect: h.frame, styleMask: .borderless, backing: .buffered, defer: false)
                    fw.contentView = h; h.layoutSubtreeIfNeeded()
                    if let r = h.bitmapImageRepForCachingDisplay(in: h.bounds) {
                        h.cacheDisplay(in: h.bounds, to: r)
                        let b = NSImage(size: h.bounds.size); b.addRepresentation(r); sichernBild(b, n)
                    }
                }
                rendern("anzeige-regler")
                self.anzeige.stand.belegung = self.konfig.belegungen.first
                self.anzeige.stand.ganzesPad = true
                self.anzeige.stand.zone = .rechts
                rendern("anzeige-pad")
                exit(self.konfig.belegungen.isEmpty ? 3 : 0)
            }
        }
    }
}

let args = CommandLine.arguments
if args.count > 2, args[1] == "--selbsttest" { exit(Selbsttest.alles(args[2])) }
let anwendung = NSApplication.shared
if args.count > 2, args[1] == "--probelauf", let d = FileManager.default.contents(atPath: args[2]),
   let j = try? JSONSerialization.jsonObject(with: d) as? Dict {
    let p = Padwerk(fotos: nil)
    anwendung.delegate = p
    anwendung.setActivationPolicy(.accessory)
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { p.roh = j; p.konfig = Konfiguration(j); Probelauf(p).los() }
    anwendung.run()
}
let padwerk = Padwerk(fotos: args.count > 2 && args[1] == "--fotos" ? args[2] : nil)
anwendung.delegate = padwerk
anwendung.setActivationPolicy(.accessory)
anwendung.run()
