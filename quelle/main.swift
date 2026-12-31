// Lichtsprung – Start und Menüleiste.
import AppKit

@MainActor final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var punkt: NSStatusItem!; let probe: String?
    init(probe: String?) { self.probe = probe }
    func applicationDidFinishLaunching(_ n: Notification) {
        let fm = FileManager.default
        if probe != nil {
            let o = fm.temporaryDirectory.appendingPathComponent("lichtsprung-probe-\(getpid())"); try? fm.createDirectory(at: o.appendingPathComponent("ziel"), withIntermediateDirectories: true)
            Zentrale.s = Zentrale(defaults: UserDefaults(suiteName: "lichtsprung-probe-\(getpid())")!, ordner: o.appendingPathComponent("ziel"), zwischen: o.appendingPathComponent("zwischen"))
        } else {
            if NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "").contains(where: { $0.processIdentifier != getpid() }) { NSApp.terminate(nil); return }
            Zentrale.s = Zentrale(defaults: .standard, ordner: nil, zwischen: fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Lichtsprung/unterwegs"))
        }
        let h = NSMenu(), a = NSMenuItem(), am = NSMenu(); am.addItem(withTitle: "Fenster schließen", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"); am.addItem(withTitle: "Lichtsprung beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"); a.submenu = am; h.addItem(a); NSApp.mainMenu = h
        punkt = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength); punkt.button?.image = Self.symbol(); punkt.button?.setAccessibilityLabel("Lichtsprung"); let m = NSMenu(); m.delegate = self; punkt.menu = m
        Zentrale.s.los()
        if let probe { Probelauf.los(probe); return }
        if !UserDefaults.standard.bool(forKey: "begruesst") { UserDefaults.standard.set(true, forKey: "begruesst"); Fenster.s.zeigen() }
    }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows f: Bool) -> Bool { Fenster.s.zeigen(); return false }
    static func symbol() -> NSImage {
        let i = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            NSColor.black.setStroke(); NSColor.black.setFill()
            for (r, w) in [(8.0, 1.4), (4.8, 1.4)] { let p = NSBezierPath(); p.appendArc(withCenter: NSPoint(x: 16, y: 9), radius: r, startAngle: 100, endAngle: 260); p.lineWidth = w; p.lineCapStyle = .round; p.stroke() }
            NSBezierPath(roundedRect: NSRect(x: 1.5, y: 6, width: 5, height: 6), xRadius: 1.2, yRadius: 1.2).fill(); return true
        }; i.isTemplate = true; return i
    }
    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems(); let z = Zentrale.s!
        func p(_ t: String, _ s: String?, _ f: @escaping () -> Void) -> NSMenuItem { let i = MenuPunkt(t, f); if let s { i.image = NSImage(systemSymbolName: s, accessibilityDescription: nil) }; return i }
        m.addItem(NSMenuItem(title: z.verbunden > 0 ? "iPhone verbunden" : "Kein iPhone verbunden", action: nil, keyEquivalent: "")); m.addItem(p("iPhone verbinden …", "qrcode") { Fenster.s.zeigen() }); m.addItem(.separator())
        for e in EFFEKTE { let i = p(e.1, nil) { z.effekt = e.0 }; i.state = z.effekt == e.0 ? .on : .off; m.addItem(i) }
        m.addItem(p("Vorführen", "play") { z.vorfuehren() }); m.addItem(.separator())
        let da = z.zuletzt.filter { FileManager.default.fileExists(atPath: $0.path) }
        if !da.isEmpty { m.addItem(NSMenuItem.sectionHeader(title: "Zuletzt angekommen")); for u in da { m.addItem(p(u.lastPathComponent, "photo") { NSWorkspace.shared.activateFileViewerSelecting([u]) }) }; m.addItem(.separator()) }
        m.addItem(p("Ablageordner öffnen", "folder") { NSWorkspace.shared.open(z.ordner) }); m.addItem(p("Einstellungen …", "gearshape") { Fenster.s.zeigen() }); m.addItem(.separator()); m.addItem(p("Lichtsprung beenden", "power") { NSApp.terminate(nil) })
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
    let delegat = App(probe: argumente.firstIndex(of: "--probelauf").map { argumente[$0 + 1] })
    NSApplication.shared.delegate = delegat; NSApp.setActivationPolicy(.accessory); withExtendedLifetime(delegat) { NSApp.run() }
}
