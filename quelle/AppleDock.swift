// Dockwerk – Apples Dock lesen, ausblenden und sicher zurückholen.
import AppKit

/// Erkennt eine App unabhängig vom Pfad: Safari zum Beispiel liegt in „Programme“ nur als Verweis.
@MainActor enum AppKennung {
    private static var merk: [String: String] = [:]
    static func von(_ p: String) -> String { if let k = merk[p] { return k }; let u = URL(fileURLWithPath: p).resolvingSymlinksInPath(), k = (p.hasSuffix(".app") ? Bundle(url: u)?.bundleIdentifier : nil) ?? u.path; merk[p] = k; return k }
}
func echterPfad(_ p: String) -> String { URL(fileURLWithPath: p).resolvingSymlinksInPath().path }

enum AppleDock {
    private static let id = "com.apple.dock" as CFString
    static func wert(_ k: String) -> Any? { CFPreferencesCopyAppValue(k as CFString, id) }
    private static func setze(_ k: String, _ v: Any?) { CFPreferencesSetAppValue(k as CFString, v as CFPropertyList?, id) }

    /// Apps aus Apples Dock, in derselben Reihenfolge.
    static func apps() -> [String] {
        CFPreferencesAppSynchronize(id)
        var p: [String] = ["/System/Library/CoreServices/Finder.app"]
        for x in wert("persistent-apps") as? [[String: Any]] ?? [] {
            guard let t = x["tile-data"] as? [String: Any], let f = t["file-data"] as? [String: Any], let s = f["_CFURLString"] as? String else { continue }
            let pfad = s.hasPrefix("file:") ? (URL(string: s)?.path ?? "") : s
            if FileManager.default.fileExists(atPath: pfad), !p.contains(pfad) { p.append(pfad) }
        }
        if p.count == 1 { p += ["/Applications/Safari.app", "/System/Applications/Mail.app", "/System/Applications/Calendar.app", "/System/Applications/Notes.app", "/System/Applications/System Settings.app"].filter { FileManager.default.fileExists(atPath: $0) } }
        return p
    }
    static func neuStarten() { NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").forEach { $0.forceTerminate() } }

    /// Vor dem Ausblenden werden die bisherigen Werte gesichert. Eine vorhandene Sicherung wird nie überschrieben.
    static func ausblenden(_ sicherung: URL) {
        if !FileManager.default.fileExists(atPath: sicherung.path) {
            var alt: [String: Any] = [:]
            for k in ["autohide", "autohide-delay", "autohide-time-modifier"] { if let v = wert(k) { alt[k] = v } }
            guard let d = try? JSONSerialization.data(withJSONObject: alt), (try? d.write(to: sicherung, options: .atomic)) != nil else { return }
        }
        setze("autohide", true); setze("autohide-delay", 1000.0); setze("autohide-time-modifier", 0.0)
        CFPreferencesAppSynchronize(id); neuStarten()
    }
    static func zurueck(_ sicherung: URL) {
        guard let d = try? Data(contentsOf: sicherung) else { return }
        let alt = (try? JSONSerialization.jsonObject(with: d) as? [String: Any]) ?? [:]
        setze("autohide", alt["autohide"] ?? false)
        for k in ["autohide-delay", "autohide-time-modifier"] { setze(k, alt[k]) }
        CFPreferencesAppSynchronize(id); try? FileManager.default.removeItem(at: sicherung); neuStarten()
    }
    /// Ein zweiter, schlafender Prozess holt Apples Dock zurück, falls Dockwerk abstürzt oder abgeschossen wird.
    static func waechterStarten(_ sicherung: URL) {
        guard let b = Bundle.main.executableURL else { return }
        let p = Process(); p.executableURL = b; p.arguments = ["--waechter", "\(getpid())", sicherung.path]; try? p.run()
    }
    static func waechter(_ pid: pid_t, _ sicherung: URL) -> Never {
        signal(SIGINT, SIG_IGN)
        if kill(pid, 0) == 0 {
            let q = kqueue(); var e = kevent(ident: UInt(pid), filter: Int16(EVFILT_PROC), flags: UInt16(EV_ADD | EV_ONESHOT), fflags: UInt32(NOTE_EXIT), data: 0, udata: nil)
            var r = kevent(ident: 0, filter: 0, flags: 0, fflags: 0, data: 0, udata: nil)
            if kevent(q, &e, 1, nil, 0, nil) >= 0 { _ = kevent(q, nil, 0, &r, 1, nil) }
        }
        usleep(400_000); zurueck(sicherung); exit(0)
    }

    /// Zähler (ungelesene Mails …) stehen nur in Apples Dock. Lesen geht mit der Freigabe „Bedienungshilfen“.
    static func zaehler() -> [String: String] {
        guard AXIsProcessTrusted(), let d = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else { return [:] }
        func hol(_ e: AXUIElement, _ a: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil }
        let w = AXUIElementCreateApplication(d.processIdentifier); AXUIElementSetMessagingTimeout(w, 0.3)
        var z: [String: String] = [:]
        for l in hol(w, kAXChildrenAttribute) as? [AXUIElement] ?? [] {
            for i in hol(l, kAXChildrenAttribute) as? [AXUIElement] ?? [] {
                if let s = hol(i, "AXStatusLabel") as? String, !s.isEmpty, let u = hol(i, kAXURLAttribute) as? URL { z[u.path] = s }
            }
        }
        return z
    }
}
