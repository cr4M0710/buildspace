// Padwerk – was Tasten, Formen und Regler auslösen.
import AppKit

enum Ausfuehren {
    private static let hi = dlopen("/System/Library/Frameworks/ApplicationServices.framework/Frameworks/HIServices.framework/HIServices", RTLD_LAZY)
    private static let login = dlopen("/System/Library/PrivateFrameworks/login.framework/Versions/Current/login", RTLD_LAZY)
    static var dockDa: Bool { hi != nil && dlsym(hi, "CoreDockSendNotification") != nil }

    /// Mission Control & Co. unabhängig davon, welche Tastenkürzel eingestellt sind
    private static func dock(_ name: String, ersatz: String?) {
        typealias F = @convention(c) (CFString, Int32) -> Int32
        if let f = hole(hi, "CoreDockSendNotification", F.self) { _ = f(name as CFString, 0); return }
        starte("/System/Applications/Mission Control.app/Contents/MacOS/Mission Control", ersatz.map { [$0] } ?? [])
    }

    static func starte(_ pfad: String, _ arg: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: pfad)
        p.arguments = arg
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { NSLog("Padwerk: \(pfad) startet nicht: \(error)") }
    }

    // Vorderes Fenster über die Bedienungshilfen
    private static func fenster() -> AXUIElement? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let a = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(a, 0.6)
        var w: CFTypeRef?
        guard AXUIElementCopyAttributeValue(a, kAXFocusedWindowAttribute as CFString, &w) == .success,
              let w, CFGetTypeID(w) == AXUIElementGetTypeID() else { return nil }
        return (w as! AXUIElement)
    }

    private static func vollbild() {
        guard let f = fenster() else { return }
        var v: CFTypeRef?
        AXUIElementCopyAttributeValue(f, "AXFullScreen" as CFString, &v)
        let an = (v as? Bool) ?? false
        AXUIElementSetAttributeValue(f, "AXFullScreen" as CFString, (an ? kCFBooleanFalse : kCFBooleanTrue)!)
    }

    /// Fenster auf einen Teil des Bildschirms legen (Anteile von links oben)
    private static func lege(_ x: Double, _ y: Double, _ b: Double, _ h: Double) {
        guard let f = fenster(), let haupt = NSScreen.screens.first else { return }
        var pv: CFTypeRef?
        var pos = CGPoint.zero
        if AXUIElementCopyAttributeValue(f, kAXPositionAttribute as CFString, &pv) == .success, let pv,
           CFGetTypeID(pv) == AXValueGetTypeID() { AXValueGetValue(pv as! AXValue, .cgPoint, &pos) }
        let hoehe = haupt.frame.maxY
        let mitte = CGPoint(x: pos.x + 40, y: hoehe - pos.y - 40)
        let schirm = NSScreen.screens.first { $0.frame.contains(mitte) } ?? NSScreen.main ?? haupt
        let r = schirm.visibleFrame
        var p = CGPoint(x: r.minX + r.width * x, y: hoehe - r.maxY + r.height * y)
        var g = CGSize(width: r.width * b, height: r.height * h)
        guard let pw = AXValueCreate(.cgPoint, &p), let gw = AXValueCreate(.cgSize, &g) else { return }
        AXUIElementSetAttributeValue(f, kAXSizeAttribute as CFString, gw)
        AXUIElementSetAttributeValue(f, kAXPositionAttribute as CFString, pw)
        AXUIElementSetAttributeValue(f, kAXSizeAttribute as CFString, gw)
    }

    private static func tabWechsel(_ zurueck: Bool) { Senden.taste(48, zurueck ? [.maskControl, .maskShift] : .maskControl) }

    static func los(_ a: Aktion) {
        let w = a.wert
        switch a.art {
        case "nichts": break
        // Musik und Ton
        case "playpause": Senden.medien(16)
        case "next": Senden.medien(17)
        case "prev": Senden.medien(18)
        case "mute": Senden.medien(7)
        case "volup": Senden.medien(0)
        case "voldown": Senden.medien(1)
        // Bildschirm
        case "brup": Senden.medien(2)
        case "brdown": Senden.medien(3)
        case "sleepdisplay": starte("/usr/bin/pmset", ["displaysleepnow"])
        case "lock":
            typealias F = @convention(c) () -> Int32
            if let f = hole(login, "SACLockScreenImmediate", F.self) { _ = f() }
            else { Senden.zeichen("q", ["cmd", "ctrl"]) }
        case "shotfull": Senden.taste(20, [.maskCommand, .maskShift])
        case "shotarea": Senden.taste(21, [.maskCommand, .maskShift])
        case "shottool": Senden.taste(23, [.maskCommand, .maskShift])
        // Mac
        case "mission": dock("com.apple.expose.awake", ersatz: nil)
        case "appwindows": dock("com.apple.expose.front.awake", ersatz: "2")
        case "desktop": dock("com.apple.showdesktop.awake", ersatz: "1")
        case "spotlight": Senden.taste(49, .maskCommand)
        case "emoji": Senden.taste(49, [.maskCommand, .maskControl])
        case "spaceleft": Senden.taste(123, .maskControl)
        case "spaceright": Senden.taste(124, .maskControl)
        // Bearbeiten
        case "copy": Senden.zeichen("c", ["cmd"])
        case "paste": Senden.zeichen("v", ["cmd"])
        case "cut": Senden.zeichen("x", ["cmd"])
        case "undo": Senden.zeichen("z", ["cmd"])
        case "redo": Senden.zeichen("z", ["cmd", "shift"])
        case "selall": Senden.zeichen("a", ["cmd"])
        case "save": Senden.zeichen("s", ["cmd"])
        case "find": Senden.zeichen("f", ["cmd"])
        case "print": Senden.zeichen("p", ["cmd"])
        // Tabs und Fenster
        case "newtab": Senden.zeichen("t", ["cmd"])
        case "closetab": Senden.zeichen("w", ["cmd"])
        case "reopentab": Senden.zeichen("t", ["cmd", "shift"])
        case "nexttab": tabWechsel(false)
        case "prevtab": tabWechsel(true)
        case "back":
            if let (c, um) = Tastatur.taste("["), !um { Senden.taste(c, .maskCommand) } else { Senden.taste(123, .maskCommand) }
        case "forward":
            if let (c, um) = Tastatur.taste("]"), !um { Senden.taste(c, .maskCommand) } else { Senden.taste(124, .maskCommand) }
        case "reload": Senden.zeichen("r", ["cmd"])
        case "zoomin": Senden.zeichen("+", ["cmd"])
        case "zoomout": Senden.zeichen("-", ["cmd"])
        case "zoomreset": Senden.zeichen("0", ["cmd"])
        case "minimize":
            if let f = fenster() { AXUIElementSetAttributeValue(f, kAXMinimizedAttribute as CFString, kCFBooleanTrue) }
        case "fullscreen": vollbild()
        case "hide": Senden.zeichen("h", ["cmd"])
        case "lastapp":
            Senden.sondertaste(55, unten: true, .maskCommand)
            Senden.taste(48, .maskCommand)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { Senden.sondertaste(55, unten: false, []) }
        case "winleft": lege(0, 0, 0.5, 1)
        case "winright": lege(0.5, 0, 0.5, 1)
        case "winmax": lege(0, 0, 1, 1)
        case "wincenter": lege(0.15, 0.08, 0.7, 0.84)
        // Öffnen
        case "app":
            guard let b = w["bundle"] as? String,
                  let u = NSWorkspace.shared.urlForApplication(withBundleIdentifier: b) else { NSSound.beep(); return }
            NSWorkspace.shared.openApplication(at: u, configuration: NSWorkspace.OpenConfiguration())
        case "datei":
            if let p = w["path"] as? String, !p.isEmpty { NSWorkspace.shared.open(URL(fileURLWithPath: p)) }
        case "link":
            if let s = w["url"] as? String, let u = URL(string: s), ["http", "https", "mailto"].contains(u.scheme ?? "") {
                NSWorkspace.shared.open(u)
            }
        // Eigenes
        case "tasten":
            let m = w["m"] as? [String] ?? []
            if let c = w["c"] as? String { Senden.zeichen(c, m) }
            else if let c = w["code"] as? NSNumber { Senden.taste(CGKeyCode(c.uint16Value), Senden.flaggen(m)) }
        case "text": Senden.text(w["text"] as? String ?? "")
        case "kurzbefehl":
            if let n = w["short"] as? String, !n.isEmpty { starte("/usr/bin/shortcuts", ["run", n]) }
        default: NSLog("Padwerk: unbekannte Aktion \(a.art)")
        }
    }
}

/// Setzt Fingerweg in Lautstärke, Schritte usw. um.
final class Reglerlauf {
    let r: Regler
    private var wert: Double?, summe = 0.0, rasten = 0, umschalter = false
    var tick: (Bool) -> Void = { _ in }
    /// Füllstand 0…1, falls es einen gibt, und Richtung des letzten Schritts
    private(set) var fuellung: Double?
    private(set) var richtung = 0

    init(_ r: Regler) {
        self.r = r
        if r.funktion == "volume" { wert = Ton.wert }
        if r.funktion == "brightness" { wert = Helligkeit.wert }
        fuellung = wert
        rasten = Int((wert ?? 0) * 16)
    }

    func schiebe(_ weg: Double) {
        let d = weg * r.tempo * (r.umkehren ? -1 : 1)
        if let alt = wert {
            let neu = clamp(alt + d * 1.15, 0, 1)
            wert = neu; fuellung = neu
            if r.funktion == "volume" { Ton.wert = neu } else { Helligkeit.wert = neu }
            let raste = Int(neu * 16)
            if raste != rasten { rasten = raste; tick(neu == 0 || neu == 1) }
            return
        }
        summe += d
        if r.funktion == "scroll" || r.funktion == "scrollh" {
            let px = summe * 1500
            if abs(px) >= 1 {
                let n = Int32(px)
                if r.funktion == "scroll" { Senden.scrollen(n) } else { Senden.scrollen(0, -n) }
                summe -= Double(n) / 1500
                richtung = n > 0 ? 1 : -1
            }
            return
        }
        let stufe: Double
        switch r.funktion {
        case "volume", "brightness", "keylight": stufe = 1.0 / 16
        case "apps", "tabs": stufe = 0.1
        case "spaces": stufe = 0.3
        default: stufe = 0.08
        }
        while abs(summe) >= stufe {
            let vor = summe > 0
            summe -= vor ? stufe : -stufe
            richtung = vor ? 1 : -1
            schritt(vor); tick(false)
        }
    }

    private func schritt(_ vor: Bool) {
        switch r.funktion {
        case "volume": Senden.medien(vor ? 0 : 1)
        case "brightness": Senden.medien(vor ? 2 : 3)
        case "keylight": Senden.medien(vor ? 21 : 22)
        case "zoom": Senden.zeichen(vor ? "+" : "-", ["cmd"])
        case "tabs": Senden.taste(48, vor ? .maskControl : [.maskControl, .maskShift])
        case "spaces": Senden.taste(vor ? 124 : 123, .maskControl)
        case "undo": Senden.zeichen("z", vor ? ["cmd", "shift"] : ["cmd"])
        case "seek": Senden.taste(vor ? 124 : 123)
        case "pages": Senden.taste(vor ? 121 : 116)
        case "apps":
            if !umschalter { umschalter = true; Senden.sondertaste(55, unten: true, .maskCommand) }
            Senden.taste(48, vor ? .maskCommand : [.maskCommand, .maskShift])
        case "custom": Ausfuehren.los(vor ? r.plus : r.minus)
        default: break
        }
    }

    func beenden() {
        if umschalter { Senden.sondertaste(55, unten: false, []); umschalter = false }
    }
}
