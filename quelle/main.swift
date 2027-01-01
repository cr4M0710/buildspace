// Dockwerk – Start, Menüleiste, Kurzbefehle.
import AppKit
import SwiftUI
import Carbon.HIToolbox

@MainActor final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var punkt: NSStatusItem!, gruss: NSWindow?
    let probe: String?
    init(probe: String?) { self.probe = probe }

    func applicationDidFinishLaunching(_ n: Notification) {
        if probe != nil {
            Speicher.s = Speicher(ordner: FileManager.default.temporaryDirectory.appendingPathComponent("dockwerk-probe-\(getpid())"), defaults: UserDefaults(suiteName: "dockwerk-probe-\(getpid())")!); Zentrale.s.probe = true
        } else {
            let andere = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "").filter { $0.processIdentifier != getpid() && $0.activationPolicy != .prohibited && $0.isFinishedLaunching }
            if let a = andere.first { a.activate(); NSApp.terminate(nil); return }
            Speicher.s = Speicher(ordner: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Dockwerk"), defaults: .standard)
        }
        hauptmenue()
        punkt = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength); punkt.button?.image = Self.symbol(); punkt.button?.setAccessibilityLabel("Dockwerk")
        let m = NSMenu(); m.delegate = self; punkt.menu = m
        if probe == nil { if Speicher.s.e.ersetzen { Zentrale.s.ersetzen(true) } else { AppleDock.zurueck(Zentrale.s.sicherung()) } }     // Rest eines Absturzes aufräumen
        Zentrale.s.los(); tasten()
        if let p = probe { Probelauf.los(p); return }
        if !Speicher.s.e.begruesst { begruessen() } else { DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { MainActor.assumeIsolated { Minis.einmalFragen() } } }
    }
    private func begruessen() {
        let w = NSWindow(contentRect: .zero, styleMask: [.titled, .fullSizeContentView], backing: .buffered, defer: false); w.titlebarAppearsTransparent = true; w.isReleasedWhenClosed = false
        w.contentView = NSHostingView(rootView: Willkommen { [weak self] ja in self?.gruss?.close(); self?.gruss = nil; Speicher.s.e.begruesst = true; if ja { Speicher.s.e.ersetzen = true; Zentrale.s.ersetzen(true) }; DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { MainActor.assumeIsolated { Minis.einmalFragen() } } }); let g = NSHostingController(rootView: Willkommen { _ in }.ignoresSafeArea()).sizeThatFits(in: NSSize(width: 600, height: 800)); w.setContentSize(g); w.center(); gruss = w; NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil)
    }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows f: Bool) -> Bool { Fenster.s.zeigen(nil); return false }
    func applicationWillTerminate(_ n: Notification) { guard let s = Speicher.s, probe == nil else { return }; s.sichern(); AppleDock.zurueck(Zentrale.s.sicherung()) }

    private func tasten() {
        var t = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, e, _ in var i = EventHotKeyID(); GetEventParameter(e, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &i); let n = i.id
            DispatchQueue.main.async { MainActor.assumeIsolated { let p = NSEvent.mouseLocation, l = Zentrale.s.leisten.first { $0.panel.screen?.frame.contains(p) == true } ?? Zentrale.s.leisten.first; guard let l else { return }; if n == 3 { l.umschalten() } else { l.zeigen(false); Zentrale.s.wechsel(l.schirm, um: n == 1 ? -1 : 1) } } }; return noErr }, 1, &t, nil, nil)
        for (n, k) in [(1, kVK_LeftArrow), (2, kVK_RightArrow), (3, kVK_ANSI_D)] { var r: EventHotKeyRef?; RegisterEventHotKey(UInt32(k), UInt32(controlKey | optionKey), EventHotKeyID(signature: 0x444B574B, id: UInt32(n)), GetApplicationEventTarget(), 0, &r) }
    }
    static func symbol() -> NSImage { let i = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in NSColor.black.setStroke(); NSColor.black.setFill()
        let p = NSBezierPath(roundedRect: NSRect(x: 1.25, y: 5.25, width: 15.5, height: 8), xRadius: 2.9, yRadius: 2.9); p.lineWidth = 1.4; p.stroke(); NSBezierPath(ovalIn: NSRect(x: 3.6, y: 7.5, width: 3.5, height: 3.5)).fill(); NSBezierPath(roundedRect: NSRect(x: 8.4, y: 7.5, width: 6, height: 3.5), xRadius: 1.2, yRadius: 1.2).fill(); return true }; i.isTemplate = true; return i }
    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems(); func p(_ t: String, _ s: String?, an: Bool = false, _ f: @escaping () -> Void) -> NSMenuItem { let i = MenuPunkt(t, f); if let s { i.image = NSImage(systemSymbolName: s, accessibilityDescription: nil) }; i.state = an ? .on : .off; return i }
        let l = Zentrale.s.leisten.first
        for r in Speicher.s.e.raeume { m.addItem(p(r.name, r.symbol, an: l?.raum.id == r.id) { if let l { Zentrale.s.wechsel(l.schirm, zu: r.id) } }) }
        m.addItem(.separator()); m.addItem(p("Widgets hinzufügen …", "plus.square.on.square") { Fenster.s.zeigen(.widgets) }); m.addItem(p("Widgets oben in der Menüleiste …", "menubar.rectangle") { Fenster.s.zeigen(.oben) }); m.addItem(p("Einstellungen …", "gearshape") { Fenster.s.zeigen(.aussehen) })
        m.addItem(p((l?.versteckt == true ? "Leiste einblenden" : "Leiste ausblenden") + "   ⌃⌥D", l?.versteckt == true ? "eye" : "eye.slash") { l?.umschalten() })
        m.addItem(p("Apples Dock ersetzen", "dock.rectangle", an: Speicher.s.e.ersetzen) { Speicher.s.e.ersetzen.toggle(); Zentrale.s.ersetzen(Speicher.s.e.ersetzen) })
        m.addItem(.separator()); m.addItem(p("Dockwerk beenden", "power") { NSApp.terminate(nil) })
    }
    private func hauptmenue() {
        let h = NSMenu(), a = NSMenuItem(), b = NSMenuItem(), am = NSMenu(), bm = NSMenu(title: "Bearbeiten")
        am.addItem(withTitle: "Fenster schließen", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"); am.addItem(withTitle: "Dockwerk beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        bm.addItem(withTitle: "Widerrufen", action: Selector(("undo:")), keyEquivalent: "z"); bm.addItem(withTitle: "Ausschneiden", action: #selector(NSText.cut(_:)), keyEquivalent: "x"); bm.addItem(withTitle: "Kopieren", action: #selector(NSText.copy(_:)), keyEquivalent: "c"); bm.addItem(withTitle: "Einsetzen", action: #selector(NSText.paste(_:)), keyEquivalent: "v"); bm.addItem(withTitle: "Alles auswählen", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        a.submenu = am; b.submenu = bm; h.addItem(a); h.addItem(b); NSApp.mainMenu = h
    }
}
let arg = CommandLine.arguments
setlinebuf(stdout)
if arg.count == 4, arg[1] == "--waechter", let p = pid_t(arg[2]) { AppleDock.waechter(p, URL(fileURLWithPath: arg[3])) }
MainActor.assumeIsolated {
    if arg.contains("--selbsttest") { exit(Selbsttest.los() ? 0 : 1) }
    let d = App(probe: arg.firstIndex(of: "--probelauf").map { arg[$0 + 1] }); NSApplication.shared.delegate = d; NSApp.setActivationPolicy(.accessory)
    withExtendedLifetime(d) { NSApp.run() }
}
