// Klassentresor – Start, Fenster und Menü.
import AppKit
import SwiftUI
import CoreText

@MainActor final class App: NSObject, NSApplicationDelegate, NSWindowDelegate { var win: NSWindow!; let probe: String?; init(probe: String?) { self.probe = probe }
    func applicationDidFinishLaunching(_ n: Notification) {
        for w in [600, 700] { if let u = Bundle.main.url(forResource: "bt-\(w)", withExtension: "ttf") { CTFontManagerRegisterFontsForURL(u as CFURL, .process, nil) } }
        if probe == nil, let a = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "").first(where: { $0.processIdentifier != getpid() }) { a.activate(); NSApp.terminate(nil); return }
        let o = probe == nil ? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Klassentresor") : FileManager.default.temporaryDirectory.appendingPathComponent("klassentresor-probe-\(getpid())")
        Lager.s = Lager(ordner: o); if UserDefaults.standard.object(forKey: "dunkel") == nil { UserDefaults.standard.set(NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua, forKey: "dunkel") }; aussehen(UserDefaults.standard.bool(forKey: "dunkel")); menue()
        win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 800), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false); win.titlebarAppearsTransparent = true; win.titleVisibility = .hidden; win.title = "Klassentresor"; win.isReleasedWhenClosed = false; win.delegate = self; win.contentMinSize = NSSize(width: 1040, height: 680); win.tabbingMode = .disallowed; win.isRestorable = false
        win.contentView = NSHostingView(rootView: Wurzel()); win.setContentSize(NSSize(width: min(1280, (NSScreen.main?.visibleFrame.width ?? 1280) - 20), height: min(800, (NSScreen.main?.visibleFrame.height ?? 800) - 30))); win.center(); if probe == nil { win.setFrameAutosaveName("Haupt") }; win.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
        if let p = probe { Probelauf.los(p, win) }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ a: NSApplication) -> Bool { true }
    func applicationShouldTerminate(_ a: NSApplication) -> NSApplication.TerminateReply { guard let l = Lager.s else { return .terminateNow }; NotificationCenter.default.post(name: .vorSperre, object: nil); if l.sichern() { return .terminateNow }; let w = NSAlert(); w.messageText = "Die letzten Änderungen sind nicht gespeichert."; w.informativeText = l.fehler; w.addButton(withTitle: "Zurück"); w.addButton(withTitle: "Trotzdem beenden"); return w.runModal() == .alertFirstButtonReturn ? .terminateCancel : .terminateNow }
    @objc func sperren() { Lager.s.sperren() }; @objc func namen() { Lager.s.diskret.toggle() }
    private func menue() { let h = NSMenu(); func m(_ t: String, _ e: [(String, Selector, String)]) { let i = NSMenuItem(), n = NSMenu(title: t); for x in e { if x.0 == "-" { n.addItem(.separator()) } else { let y = n.addItem(withTitle: x.0, action: x.1, keyEquivalent: x.2.lowercased()); if x.2 != x.2.lowercased() { y.keyEquivalentModifierMask = [.command, .shift] }; if x.1 == #selector(sperren) || x.1 == #selector(namen) { y.target = self } } }; i.submenu = n; h.addItem(i) }
        m("Klassentresor", [("Über Klassentresor", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""), ("-", #selector(sperren), ""), ("Jetzt sperren", #selector(sperren), "l"), ("Namen ausblenden", #selector(namen), "N"), ("-", #selector(sperren), ""), ("Ausblenden", #selector(NSApplication.hide(_:)), "h"), ("Klassentresor beenden", #selector(NSApplication.terminate(_:)), "q")])
        m("Bearbeiten", [("Widerrufen", Selector(("undo:")), "z"), ("Wiederholen", Selector(("redo:")), "Z"), ("-", #selector(sperren), ""), ("Ausschneiden", #selector(NSText.cut(_:)), "x"), ("Kopieren", #selector(NSText.copy(_:)), "c"), ("Einsetzen", #selector(NSText.paste(_:)), "v"), ("Alles auswählen", #selector(NSText.selectAll(_:)), "a")])
        m("Fenster", [("Im Dock ablegen", #selector(NSWindow.performMiniaturize(_:)), "m"), ("Schließen", #selector(NSWindow.performClose(_:)), "w")]); NSApp.mainMenu = h }
}
let arg = CommandLine.arguments; setlinebuf(stdout)
MainActor.assumeIsolated { if arg.contains("--selbsttest") { exit(Selbsttest.los() ? 0 : 1) }; let d = App(probe: arg.firstIndex(of: "--probelauf").map { arg[$0 + 1] }); NSApplication.shared.delegate = d; NSApp.setActivationPolicy(.regular); withExtendedLifetime(d) { NSApp.run() } }
