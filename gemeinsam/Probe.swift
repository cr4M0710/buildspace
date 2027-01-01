// Nachgespielte Maus und Fotos für den automatischen Probelauf.
import AppKit
@MainActor enum Probe {
    static var fehler = 0
    static func pruef(_ n: String, _ ok: Bool, _ x: Any = "") { print((ok ? "ok      " : "FEHLER  ") + n + (ok ? "" : "  \(x)")); if !ok { fehler += 1 } }
    static func warte(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
    static func maus(_ p: NSPoint, _ t: CGEventType = .mouseMoved, _ k: CGMouseButton = .left) { let h = NSScreen.screens[0].frame.height; CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: CGPoint(x: p.x, y: h - p.y), mouseButton: k)?.post(tap: .cghidEventTap) }
    static func gleite(_ z: NSPoint, _ t: CGEventType = .mouseMoved, _ n: Int = 18) async { let a = NSEvent.mouseLocation; for i in 1...n { let f = CGFloat(i) / CGFloat(n); maus(NSPoint(x: a.x + (z.x - a.x) * f, y: a.y + (z.y - a.y) * f), t); await warte(0.012) } }
    static func klick(_ p: NSPoint) async { await gleite(p); await warte(0.3); maus(p, .leftMouseDown); await warte(0.07); maus(p, .leftMouseUp); await warte(0.3) }
    static func ziehe(_ a: NSPoint, _ b: NSPoint, halt: Double = 0.3, foto: (String, String)? = nil) async { await gleite(a); await warte(0.3); maus(a, .leftMouseDown); await warte(0.06); await gleite(b, .leftMouseDragged, 26); await warte(halt); if let f = foto { await Probe.foto(f.0, f.1) }; maus(b, .leftMouseUp); await warte(0.6) }
    static func taste(_ k: Int) { for d in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(k), keyDown: d)?.post(tap: .cghidEventTap) } }
    static func foto(_ o: String, _ n: String) async { let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); p.arguments = ["-x", "\(o)/\(n).png"]; try? p.run(); while p.isRunning { await warte(0.03) } }
    static func gross() { if let l = CGDisplayCopyAllDisplayModes(CGMainDisplayID(), nil) as? [CGDisplayMode], let b = l.filter({ $0.width >= 1280 && $0.width <= 1728 && $0.isUsableForDesktopGUI() }).max(by: { ($0.pixelWidth, $0.width) < ($1.pixelWidth, $1.width) }) { CGDisplaySetDisplayMode(CGMainDisplayID(), b, nil) } }
    static func takt(_ z: [Double]) { let d = zip(z.dropFirst(), z).map { $0 - $1 }.sorted(); if d.count > 10 { print(String(format: "Bildabstand Median %.1f ms, 95 Prozent unter %.1f ms (%d Bilder)", d[d.count / 2] * 1000, d[d.count * 95 / 100] * 1000, d.count)) } }
    static func arbeit(_ z: [Double]) { let d = z.sorted(); if let m = d.last { print(String(format: "Rechenzeit je Bild: Median %.2f ms, längste %.2f ms", d[d.count / 2] * 1000, m * 1000)) } }
    static func ende() -> Never { print("Probelauf: \(fehler) Fehler"); exit(fehler == 0 ? 0 : 1) }
}
