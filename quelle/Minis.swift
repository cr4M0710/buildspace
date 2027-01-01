// Dockwerk – minimierte Fenster finden und zurückholen. Braucht die Freigabe „Bedienungshilfen“.
import AppKit
import SwiftUI

struct MiniFenster { let id: String, pid: pid_t, ax: AXUIElement, titel: String, pfad: String }
/// AXUIElement ist nur ein Verweis und darf zwischen Threads wandern.
private struct Fund: @unchecked Sendable { let pid: pid_t, ax: AXUIElement, titel: String, pfad: String }

@MainActor final class Minis {
    static let s = Minis()
    private(set) var liste: [MiniFenster] = []
    private var fenster: Set<Int> = [], liest = false, nochmal = false
    static var frei: Bool { AXIsProcessTrusted() }

    /// Wird mit den sichtbaren Fenstern gefüttert. Nur wenn sich dort etwas ändert, wird bei den Apps nachgefragt.
    func sichtbar(_ n: Set<Int>) { if n != fenster { fenster = n; lesen(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { MainActor.assumeIsolated { Minis.s.lesen() } } } }
    func lesen() {
        guard Speicher.s.e.minis, Self.frei else { setze([]); return }
        if liest { nochmal = true; return }; liest = true
        let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && $0.processIdentifier != getpid() }.compactMap { a in a.bundleURL.map { (a.processIdentifier, $0.path, a.localizedName ?? "") } }
        DispatchQueue.global(qos: .userInitiated).async {
            func hol(_ e: AXUIElement, _ a: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil }
            var z: [Fund] = []
            for (pid, pfad, name) in apps { let a = AXUIElementCreateApplication(pid); AXUIElementSetMessagingTimeout(a, 0.25)
                for w in hol(a, kAXWindowsAttribute) as? [AXUIElement] ?? [] where hol(w, kAXMinimizedAttribute) as? Bool == true { let t = hol(w, kAXTitleAttribute) as? String ?? ""; z.append(Fund(pid: pid, ax: w, titel: t.isEmpty ? name : t, pfad: pfad)) } }
            let fund = z
            DispatchQueue.main.async { MainActor.assumeIsolated { let m = Minis.s; m.liest = false; m.setze(fund); if m.nochmal { m.nochmal = false; m.lesen() } } }
        }
    }
    private func setze(_ f: [Fund]) {
        // Bekannte behalten Platz und Kennung, neue kommen rechts dazu
        var neu: [MiniFenster] = liste.compactMap { a in f.first { CFEqual($0.ax, a.ax) }.map { MiniFenster(id: a.id, pid: a.pid, ax: a.ax, titel: $0.titel, pfad: a.pfad) } }
        for x in f where !neu.contains(where: { CFEqual($0.ax, x.ax) }) { neu.append(MiniFenster(id: "min:" + UUID().uuidString, pid: x.pid, ax: x.ax, titel: x.titel, pfad: x.pfad)) }
        let anders = neu.map { $0.id + $0.titel } != liste.map { $0.id + $0.titel }; liste = neu
        if anders { Zentrale.s.leisten.forEach { $0.aufbauen() } }
    }
    func hole(_ id: String) {
        guard let m = liste.first(where: { $0.id == id }) else { return }
        AXUIElementSetAttributeValue(m.ax, kAXMinimizedAttribute as CFString, kCFBooleanFalse); AXUIElementPerformAction(m.ax, kAXRaiseAction as CFString)
        NSRunningApplication(processIdentifier: m.pid)?.activate(); liste.removeAll { $0.id == id }; Zentrale.s.leisten.forEach { $0.aufbauen() }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { MainActor.assumeIsolated { Minis.s.lesen() } }
    }
    func schliesse(_ id: String) {
        guard let m = liste.first(where: { $0.id == id }) else { return }; var v: CFTypeRef?
        if AXUIElementCopyAttributeValue(m.ax, kAXCloseButtonAttribute as CFString, &v) == .success, let v { AXUIElementPerformAction(v as! AXUIElement, kAXPressAction as CFString) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { MainActor.assumeIsolated { Minis.s.lesen() } }
    }
    /// Nach einem Update gilt die alte Freigabe nicht mehr, steht aber noch in der Liste. Erst aufräumen, dann fragen.
    static func freigeben() {
        if frei { return }
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil"); p.arguments = ["reset", "Accessibility", Bundle.main.bundleIdentifier ?? "de.buildspaceos.dockwerk"]; p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        if (try? p.run()) != nil { p.waitUntilExit() }
        _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
    }
    /// Einmaliger Hinweis, warum die Freigabe gebraucht wird.
    static func einmalFragen() {
        guard Speicher.s.e.minis, !Speicher.s.e.minisGefragt, !frei else { return }; Speicher.s.e.minisGefragt = true
        let a = NSAlert(); a.messageText = "Minimierte Fenster in der Leiste zeigen?"; a.informativeText = "Dafür muss Dockwerk sehen, welche Fenster minimiert sind. macOS nennt diese Freigabe „Bedienungshilfen“. Schalte Dockwerk dort ein. Du kannst das auch später unter Einstellungen › Verhalten tun."; a.addButton(withTitle: "Freigabe öffnen"); a.addButton(withTitle: "Nicht jetzt"); NSApp.activate(ignoringOtherApps: true)
        if a.runModal() == .alertFirstButtonReturn { freigeben() }
    }
}
/// Ein kleines Fenster mit dem Symbol seiner App.
struct FensterBild: View { let app: NSImage
    var body: some View { ZStack(alignment: .topLeading) {
        RoundedRectangle(cornerRadius: 7, style: .continuous).fill(LinearGradient(colors: [.white, Color(hex: 0xE9EDF2)], startPoint: .top, endPoint: .bottom)).overlay { RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(.black.opacity(0.16), lineWidth: 0.6) }.shadow(color: .black.opacity(0.28), radius: 1.6, y: 1)
        UnevenRoundedRectangle(topLeadingRadius: 7, topTrailingRadius: 7, style: .continuous).fill(Color(hex: 0xD3DAE3)).frame(height: 10)
        HStack(spacing: 2.4) { ForEach([0xFF5F57, 0xFEBC2E, 0x28C840] as [UInt32], id: \.self) { Circle().fill(Color(hex: $0)).frame(width: 4, height: 4) } }.padding(.leading, 5).padding(.top, 3)
        VStack(alignment: .leading, spacing: 4) { ForEach([30, 24, 17] as [CGFloat], id: \.self) { Capsule().fill(Color(hex: 0xB9C3CF)).frame(width: $0, height: 2.6) } }.padding(.leading, 7).padding(.top, 16)
    }.frame(width: 56, height: 43).offset(y: -4).overlay(alignment: .bottomTrailing) { Image(nsImage: app).resizable().interpolation(.high).frame(width: 33, height: 33).offset(x: 4, y: 8) }.frame(width: 64, height: 64) } }
