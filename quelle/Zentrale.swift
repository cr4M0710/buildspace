// Dockwerk – hält die Leisten aller Bildschirme zusammen: Maus, Räume, Sichtbarkeit, laufende Apps.
import AppKit
import SwiftUI
import Combine

func schluessel(_ s: NSScreen) -> String { s.localizedName }
@MainActor func haptik(_ m: NSHapticFeedbackManager.FeedbackPattern = .alignment) { if Speicher.s.e.haptik { NSHapticFeedbackManager.defaultPerformer.perform(m, performanceTime: .now) } }
var ruhig: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

@MainActor final class Zentrale: ObservableObject {
    static let s = Zentrale()
    @Published var bearbeiten = false { didSet { if bearbeiten != oldValue { leisten.forEach { $0.wecken() } } } }
    var leisten: [Leiste] = []
    var gebraucht: Set<Art> = []
    var zaehler: [String: String] = [:]
    private var abos: [AnyCancellable] = [], zuletztAutomatisch = "", uhr: Timer?, fensterUhr: Timer?
    var probe = false
    let sicherung = { Speicher.s.ordner.appendingPathComponent("apple-dock.json") }

    func los() {
        Musik.s.start(); Fokus.s.start(); Klang.s.start(); Oben.s.abgleich(); bildschirme()
        let n = NSWorkspace.shared.notificationCenter, c = NotificationCenter.default
        c.publisher(for: NSApplication.didChangeScreenParametersNotification).debounce(for: 0.3, scheduler: DispatchQueue.main).sink { [weak self] _ in self?.bildschirme() }.store(in: &abos)
        for x in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification, NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didWakeNotification] {
            n.publisher(for: x).receive(on: DispatchQueue.main).sink { [weak self] m in guard let self else { return }
                if x != NSWorkspace.didActivateApplicationNotification { Minis.s.lesen() }; if x == NSWorkspace.didTerminateApplicationNotification || x == NSWorkspace.didLaunchApplicationNotification { self.leisten.forEach { $0.aufbauen() } }
                self.ausweichen(); if x == NSWorkspace.didWakeNotification { self.planen(); Wetter.s.falls() } }.store(in: &abos)
        }
        Speicher.s.$e.removeDuplicates().dropFirst().receive(on: DispatchQueue.main).sink { [weak self] _ in self?.geaendert() }.store(in: &abos)
        let m: (NSEvent) -> Void = { [weak self] _ in MainActor.assumeIsolated { self?.maus() } }
        NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged], handler: m)
        NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { m($0); return $0 }
        let t = Timer(timeInterval: 20, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.planen() } }; t.tolerance = 5; RunLoop.main.add(t, forMode: .common); uhr = t
        planen(); fensterUhrStellen()
    }
    func kartenZu() { leisten.forEach { $0.blaseZu() }; Oben.s.zu() }
    func maus() { let p = NSEvent.mouseLocation; for l in leisten { l.maus(p) } }

    private func bildschirme() {
        let e = Speicher.s.e, z = e.alleBildschirme ? NSScreen.screens : Array(NSScreen.screens.prefix(1)), k = z.map(schluessel)
        for l in leisten where !k.contains(l.schirm) { l.weg() }
        leisten.removeAll { !k.contains($0.schirm) }
        for s in z { if let l = leisten.first(where: { $0.schirm == schluessel(s) }) { l.stelle(s) } else { leisten.append(Leiste(s)) } }
        sammeln()
    }
    private var alt: Einst?
    private func geaendert() {
        let e = Speicher.s.e; if alt?.alleBildschirme != e.alleBildschirme { bildschirme() }
        Oben.s.abgleich(); leisten.forEach { $0.aufbauen() }; sammeln(); if alt?.minis != e.minis { Minis.s.lesen() }
        if alt?.verhalten != e.verhalten { fensterUhrStellen() }
        if let a = alt, a.fokusMin != e.fokusMin || a.pauseMin != e.pauseMin, !Fokus.s.laeuft { Fokus.s.neu(pause: Fokus.s.pause) }
        alt = e; ausweichen()
    }
    /// Läuft etwas nur für Unsichtbares? Dann wird es angehalten.
    func sammeln() {
        gebraucht = Set(leisten.filter { !$0.versteckt || $0.blaseOffen }.flatMap { $0.raum.dinge.map(\.art) })
        gebraucht.formUnion(Speicher.s.e.oben.map(\.art))
        if Fenster.s.offen { gebraucht.formUnion(Art.allCases) }
        let g = gebraucht.contains { $0.istWidget }
        Takt.s.an(g || (Speicher.s.e.zaehler && leisten.contains { !$0.versteckt }))
        if gebraucht.contains(.termine) || gebraucht.contains(.aufgaben) { Kal.s.laden() }
    }
    func zaehlerLesen() {
        guard Speicher.s.e.zaehler else { if !zaehler.isEmpty { zaehler = [:]; leisten.forEach { $0.wecken() } }; return }
        DispatchQueue.global(qos: .utility).async { let roh = AppleDock.zaehler(); DispatchQueue.main.async { MainActor.assumeIsolated { let z = Dictionary(roh.map { (AppKennung.von($0.key), $0.value) }, uniquingKeysWith: { a, _ in a }); if z != Zentrale.s.zaehler { Zentrale.s.zaehler = z; Zentrale.s.leisten.forEach { $0.wecken() } } } } }
    }

    // Räume
    func wechsel(_ schirm: String, zu id: String) { guard Speicher.s.raum(schirm).id != id else { return }; leisten.first { $0.schirm == schirm }?.blaseZu(); Speicher.s.e.aktiv[schirm] = id; haptik(.levelChange) }
    func wechsel(_ schirm: String, um n: Int) { let r = Speicher.s.e.raeume; guard r.count > 1, let i = r.firstIndex(where: { $0.id == Speicher.s.raum(schirm).id }) else { return }; wechsel(schirm, zu: r[(i + n + r.count) % r.count].id) }
    /// Wechselt nur in dem Moment, in dem ein Plan beginnt oder endet. Wer danach von Hand umschaltet, behält seine Wahl.
    func planen(_ jetzt: Date = Date()) {
        let r = Speicher.s.e.raeume, soll = r.first { $0.plan?.gilt(jetzt) == true }, k = soll?.id ?? ""
        guard k != zuletztAutomatisch else { return }; let vorher = zuletztAutomatisch; zuletztAutomatisch = k
        for l in leisten { if let s = soll { wechsel(l.schirm, zu: s.id) } else if Speicher.s.raum(l.schirm).id == vorher, let e = r.first(where: { $0.plan?.an != true }) { wechsel(l.schirm, zu: e.id) } }
    }

    // Ausweichen
    private func fensterUhrStellen() {
        fensterUhr?.invalidate(); let t = Timer(timeInterval: Speicher.s.e.verhalten == 1 ? 0.4 : 0.8, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.ausweichen() } }
        t.tolerance = 0.1; RunLoop.main.add(t, forMode: .common); fensterUhr = t; ausweichen()
    }
    func ausweichen() {
        guard !leisten.isEmpty else { return }
        let h = NSScreen.screens.first?.frame.height ?? 0
        var f: [NSRect] = [], nummern: Set<Int> = []
        for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? [] {
            guard w[kCGWindowLayer as String] as? Int == 0, w[kCGWindowOwnerPID as String] as? Int32 != getpid() else { continue }
            if let n = w[kCGWindowNumber as String] as? Int { nummern.insert(n) }
            guard (w[kCGWindowAlpha as String] as? Double ?? 1) > 0.05, let b = w[kCGWindowBounds as String] as? NSDictionary, let r = CGRect(dictionaryRepresentation: b), r.width > 60, r.height > 60 else { continue }
            f.append(NSRect(x: r.minX, y: h - r.maxY, width: r.width, height: r.height))
        }
        Minis.s.sichtbar(nummern); for l in leisten { l.fenster(f) }
    }
    func zeigeFokus() { if let d = Speicher.s.e.oben.first(where: { $0.art == .fokus }) { Oben.s.zeige(d.id) } else { leisten.first?.zeige(art: .fokus) } }

    // Apples Dock
    func ersetzen(_ ja: Bool) {
        if probe && !CommandLine.arguments.contains("--mit-dock") { return }
        if ja { AppleDock.ausblenden(sicherung()); AppleDock.waechterStarten(sicherung()) } else { AppleDock.zurueck(sicherung()) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { MainActor.assumeIsolated { Zentrale.s.leisten.forEach { l in if let s = NSScreen.screens.first(where: { schluessel($0) == l.schirm }) { l.stelle(s) } } } }
    }
}
