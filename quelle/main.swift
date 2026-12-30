// Randnotiz – Start, Menüleiste.
import AppKit
import SwiftUI
import Combine
import CryptoKit

@MainActor final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var punkt: NSStatusItem!, abo: AnyCancellable?
    let probe: String?
    init(probe: String?) { self.probe = probe }

    func applicationDidFinishLaunching(_ n: Notification) {
        do {
            if probe != nil {
                let o = FileManager.default.temporaryDirectory.appendingPathComponent("randnotiz-probe-\(getpid())"), d = UserDefaults(suiteName: "randnotiz-probe-\(getpid())")!
                Ablage.s = try Ablage(ordner: o, defaults: d, tresor: Tresor(key: SymmetricKey(size: .bits256)))
                Ablage.s.e.verstecktBeiAufnahme = false; Ablage.s.e.beamerSchutz = false
            } else {
                let andere = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "").filter { $0.processIdentifier != getpid() }
                if !andere.isEmpty { NSApp.terminate(nil); return }
                Ablage.s = try Ablage(ordner: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Randnotiz"), defaults: .standard)
            }
        } catch {
            NSApp.setActivationPolicy(.regular); NSApp.activate(ignoringOtherApps: true)
            let a = NSAlert(); a.messageText = "Deine Notizen lassen sich gerade nicht öffnen"; a.informativeText = "\(error.localizedDescription)\n\nEs wurde nichts verändert. Öffne Randnotiz noch einmal und wähle bei der Frage nach dem Schlüsselbund „Immer erlauben“."
            a.runModal(); NSApp.terminate(nil); return
        }
        hauptmenue()
        Rand.s = Rand(Ablage.s); Abgleich.s = Abgleich(Ablage.s)
        punkt = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        punkt.button?.image = Self.symbol(); punkt.button?.setAccessibilityLabel("Randnotiz")
        let m = NSMenu(); m.delegate = self; punkt.menu = m
        abo = Ablage.s.$e.map { [$0.kNeu, $0.kDiktat, $0.kWeg, $0.kSuche, $0.kAblage] }.removeDuplicates().sink { [weak self] k in self?.tasten(k) }
        Rand.s.los(); Abgleich.s.einAus()
        if let p = probe { Probelauf.los(p); return }
        if !Ablage.s.e.begruesst { Ablage.s.e.begruesst = true; DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { MainActor.assumeIsolated { Rand.s.schnell() } } }
    }
    private func tasten(_ k: [Kuerzel]) {
        Tasten.s.setze([
            ("Notiz öffnen", k[0], { if $0 { Rand.s.schnell() } }),
            ("Diktieren (halten)", k[1], { runter in if runter { if Rand.s.offen == nil { Rand.s.schnell() }; DispatchQueue.main.async { MainActor.assumeIsolated { Diktat.s.start(Rand.s) } } } else { DispatchQueue.main.async { MainActor.assumeIsolated { Diktat.s.stopp() } } } }),
            ("Alles ein- und ausblenden", k[2], { if $0 { Rand.s.allesUmschalten() } }),
            ("Notizen suchen", k[3], { if $0 { Fenster.s.zeigen(.suche) } }),
            ("Zwischenablage in die Notiz legen", k[4], { if $0 { Rand.s.ausZwischenablage() } })
        ])
    }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows f: Bool) -> Bool { Fenster.s.zeigen(nil); return false }
    func applicationWillTerminate(_ n: Notification) { Ablage.s?.sichern() }

    static func symbol() -> NSImage {
        let i = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            NSColor.black.setStroke(); NSColor.black.setFill()
            let p = NSBezierPath(roundedRect: NSRect(x: 2.75, y: 2.75, width: 9.5, height: 12.5), xRadius: 2.4, yRadius: 2.4); p.lineWidth = 1.5; p.stroke()
            for y in [4.0, 8.0, 12.0] { NSBezierPath(roundedRect: NSRect(x: 14, y: y - 0.4, width: 2.2, height: 2.9), xRadius: 0.8, yRadius: 0.8).fill() }
            return true
        }
        i.isTemplate = true; return i
    }
    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        func p(_ t: String, _ s: String?, _ f: @escaping () -> Void) -> NSMenuItem { let i = MenuPunkt(t, f); if let s { i.image = NSImage(systemSymbolName: s, accessibilityDescription: nil) }; return i }
        let k = Ablage.s.e
        if Rand.s.beamer { let i = NSMenuItem(title: "Bildschirm wird gespiegelt: Notizen ausgeblendet", action: nil, keyEquivalent: ""); m.addItem(i); m.addItem(.separator()) }
        m.addItem(p("Neue Notiz", "plus") { Rand.s.neueNotiz() })
        let v = NSMenuItem(title: "Neu aus Vorlage", action: nil, keyEquivalent: ""), vm = NSMenu(); v.image = NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: nil)
        for x in VORLAGEN { vm.addItem(p(x.id, x.symbol) { Rand.s.neueNotiz(text: x.text, name: x.id) }) }
        v.submenu = vm; m.addItem(v)
        m.addItem(p("Zwischenablage ablegen   \(Tasten.text(k.kAblage))", "doc.on.clipboard") { Rand.s.ausZwischenablage() })
        m.addItem(.separator())
        for n in Ablage.s.aktive {
            let i = p(n.name, nil) { Rand.s.oeffnen(n.id, tasten: true) }
            i.image = NSImage(size: NSSize(width: 14, height: 14), flipped: false) { _ in farbton(n.farbe).setFill(); NSBezierPath(ovalIn: NSRect(x: 2, y: 2, width: 10, height: 10)).fill(); return true }
            m.addItem(i)
        }
        m.addItem(.separator())
        m.addItem(p("Suchen   \(Tasten.text(k.kSuche))", "magnifyingglass") { Fenster.s.zeigen(.suche) })
        m.addItem(p((Rand.s.versteckt ? "Einblenden   " : "Alles ausblenden   ") + Tasten.text(k.kWeg), Rand.s.versteckt ? "eye" : "eye.slash") { Rand.s.allesUmschalten() })
        m.addItem(p("Einstellungen …", "gearshape") { Fenster.s.zeigen(.allgemein) })
        m.addItem(.separator())
        m.addItem(p("Randnotiz beenden", "power") { NSApp.terminate(nil) })
    }
    /// Ohne Bearbeiten-Menü gäbe es in den Textfeldern kein ⌘C und ⌘V.
    private func hauptmenue() {
        let h = NSMenu(), a = NSMenuItem(), b = NSMenuItem(), am = NSMenu(), bm = NSMenu(title: "Bearbeiten")
        am.addItem(withTitle: "Fenster schließen", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        am.addItem(withTitle: "Randnotiz beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        bm.addItem(withTitle: "Widerrufen", action: Selector(("undo:")), keyEquivalent: "z"); bm.addItem(withTitle: "Wiederholen", action: Selector(("redo:")), keyEquivalent: "Z"); bm.addItem(.separator())
        bm.addItem(withTitle: "Ausschneiden", action: #selector(NSText.cut(_:)), keyEquivalent: "x"); bm.addItem(withTitle: "Kopieren", action: #selector(NSText.copy(_:)), keyEquivalent: "c"); bm.addItem(withTitle: "Einsetzen", action: #selector(NSText.paste(_:)), keyEquivalent: "v"); bm.addItem(withTitle: "Alles auswählen", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        a.submenu = am; b.submenu = bm; h.addItem(a); h.addItem(b); NSApp.mainMenu = h
    }
}
final class MenuPunkt: NSMenuItem {
    private let tu: () -> Void
    init(_ t: String, _ f: @escaping () -> Void) { tu = f; super.init(title: t, action: #selector(los), keyEquivalent: ""); target = self }
    required init(coder: NSCoder) { fatalError() }
    @objc func los() { tu() }
}

let argumente = CommandLine.arguments
MainActor.assumeIsolated {
    if argumente.contains("--selbsttest") { exit(Selbsttest.los() ? 0 : 1) }
    let delegat = App(probe: argumente.firstIndex(of: "--probelauf").map { argumente[$0 + 1] })
    NSApplication.shared.delegate = delegat
    NSApp.setActivationPolicy(.accessory)
    withExtendedLifetime(delegat) { NSApp.run() }
}
