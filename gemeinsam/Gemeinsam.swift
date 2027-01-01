// Gemeinsame Bausteine von Dockinseln und Kachelfeld: Farben, Glas, App-Kennungen, Speichern, Bedienelemente.
import AppKit
import SwiftUI
import Carbon.HIToolbox
import ServiceManagement

// MARK: Farben
extension Color { init(hex: UInt32, _ o: Double = 1) { self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, opacity: o) } }
extension NSColor {
    convenience init(hex: UInt32, _ a: CGFloat = 1) { self.init(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a) }
    var hex: UInt32 { guard let c = usingColorSpace(.sRGB) else { return 0 }
        func b(_ x: CGFloat) -> UInt32 { UInt32(max(0, min(255, (x * 255).rounded()))) }
        return b(c.redComponent) << 16 | b(c.greenComponent) << 8 | b(c.blueComponent) }
}
let FARBEN: [(name: String, hex: UInt32)] = [("Nacht", 0x14161B), ("Tinte", 0x23508A), ("Petrol", 0x14787A), ("Moos", 0x3F7D4D), ("Bernstein", 0xD98A1F), ("Ziegel", 0xC44E33), ("Beere", 0xA93B6E), ("Flieder", 0x7A67CC), ("Schnee", 0xF4F5F2)]

// MARK: Kleinkram
let imProbelauf = CommandLine.arguments.contains("--probelauf")
var ruhig: Bool { !imProbelauf && NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
func echterPfad(_ p: String) -> String { URL(fileURLWithPath: p).resolvingSymlinksInPath().path }
func anzeigeName(_ p: String) -> String { let n = FileManager.default.displayName(atPath: p); return n.hasSuffix(".app") ? String(n.dropLast(4)) : n }
func schluessel(_ s: NSScreen) -> String { s.localizedName }
@MainActor func haptik(_ m: NSHapticFeedbackManager.FeedbackPattern = .alignment) { NSHapticFeedbackManager.defaultPerformer.perform(m, performanceTime: .now) }
@MainActor func nach(_ s: Double, _ f: @escaping @MainActor () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + s) { MainActor.assumeIsolated { f() } } }

/// Erkennt eine App unabhängig vom Pfad: Safari liegt in „Programme“ zum Beispiel nur als Verweis.
@MainActor enum AppKennung {
    private static var merk: [String: String] = [:]
    static func von(_ p: String) -> String { if let k = merk[p] { return k }; let u = URL(fileURLWithPath: p).resolvingSymlinksInPath(), k = (p.hasSuffix(".app") ? Bundle(url: u)?.bundleIdentifier : nil) ?? u.path; merk[p] = k; return k }
}
/// Glas ab macOS 26, sonst Weichzeichner.
func glasAnsicht(_ ecke: CGFloat, klar: Bool = false) -> NSView {
    if #available(macOS 26.0, *) { let g = NSGlassEffectView(); g.cornerRadius = ecke; g.style = klar ? .clear : .regular; return g }
    return unschaerfe(ecke)
}
func unschaerfe(_ ecke: CGFloat, _ m: NSVisualEffectView.Material = .hudWindow) -> NSView { let v = NSVisualEffectView(); v.material = m; v.blendingMode = .behindWindow; v.state = .active; v.wantsLayer = true; v.layer?.cornerRadius = ecke; v.layer?.cornerCurve = .continuous; v.layer?.masksToBounds = true; return v }
func setzeEcke(_ v: NSView, _ e: CGFloat) { if #available(macOS 26.0, *), let g = v as? NSGlassEffectView { g.cornerRadius = e } else { v.layer?.cornerRadius = e } }
func symbolBild(_ p: String, _ px: CGFloat = 256) -> CGImage? { let i = NSWorkspace.shared.icon(forFile: echterPfad(p)); i.size = NSSize(width: px, height: px); var f = CGRect(x: 0, y: 0, width: px, height: px); return i.cgImage(forProposedRect: &f, context: nil, hints: nil) }
@MainActor func rendern<V: View>(_ v: V, _ f: CGFloat = 3) -> CGImage? { let r = ImageRenderer(content: v); r.scale = f; return r.cgImage }
@MainActor func oeffne(_ z: String) {
    if z.contains("://"), let u = URL(string: z), ["http", "https", "shortcuts", "mailto"].contains(u.scheme?.lowercased() ?? "") { NSWorkspace.shared.open(u); return }
    let u = URL(fileURLWithPath: z); if z.hasSuffix(".app") { NSWorkspace.shared.openApplication(at: u, configuration: NSWorkspace.OpenConfiguration()) } else { NSWorkspace.shared.open(u) }
}
/// Apps aus Apples Dock, in derselben Reihenfolge.
func appsAusAppleDock() -> [String] {
    var p: [String] = []
    for x in CFPreferencesCopyAppValue("persistent-apps" as CFString, "com.apple.dock" as CFString) as? [[String: Any]] ?? [] {
        guard let t = x["tile-data"] as? [String: Any], let f = t["file-data"] as? [String: Any], let s = f["_CFURLString"] as? String else { continue }
        let q = s.hasPrefix("file:") ? (URL(string: s)?.path ?? "") : s
        if FileManager.default.fileExists(atPath: q), !p.contains(q) { p.append(q) }
    }
    let ersatz = ["/Applications/Safari.app", "/System/Applications/Mail.app", "/System/Applications/Calendar.app", "/System/Applications/Notes.app", "/System/Applications/System Settings.app"]
    return p.count > 2 ? p : ersatz.filter { FileManager.default.fileExists(atPath: $0) }
}

final class MenuPunkt: NSMenuItem {
    private let f: () -> Void
    init(_ t: String, _ symbol: String? = nil, an: Bool = false, _ f: @escaping () -> Void) { self.f = f; super.init(title: t, action: #selector(los), keyEquivalent: ""); target = self; state = an ? .on : .off; if let symbol { image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) } }
    required init(coder: NSCoder) { fatalError() }
    @objc private func los() { f() }
}
@MainActor func hauptmenue(_ name: String) {
    let h = NSMenu(), a = NSMenuItem(), b = NSMenuItem(), am = NSMenu(), bm = NSMenu(title: "Bearbeiten")
    am.addItem(withTitle: "Fenster schließen", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"); am.addItem(withTitle: "\(name) beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    bm.addItem(withTitle: "Widerrufen", action: Selector(("undo:")), keyEquivalent: "z"); bm.addItem(withTitle: "Ausschneiden", action: #selector(NSText.cut(_:)), keyEquivalent: "x"); bm.addItem(withTitle: "Kopieren", action: #selector(NSText.copy(_:)), keyEquivalent: "c"); bm.addItem(withTitle: "Einsetzen", action: #selector(NSText.paste(_:)), keyEquivalent: "v"); bm.addItem(withTitle: "Alles auswählen", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
    a.submenu = am; b.submenu = bm; h.addItem(a); h.addItem(b); NSApp.mainMenu = h
}
/// Ein Tastenkürzel, das überall gilt.
@MainActor enum Kuerzel {
    private static var ref: EventHotKeyRef?, da = false; static var tu: () -> Void = {}
    static func setze(_ taste: Int?, _ mods: Int) {
        if !da { da = true; var t = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in DispatchQueue.main.async { MainActor.assumeIsolated { Kuerzel.tu() } }; return noErr }, 1, &t, nil, nil) }
        if let r = ref { UnregisterEventHotKey(r); ref = nil }
        if let taste { RegisterEventHotKey(UInt32(taste), UInt32(mods), EventHotKeyID(signature: 0x42535041, id: 1), GetApplicationEventTarget(), 0, &ref) }
    }
}
/// Läuft das Programm schon, wird das vorhandene geholt.
@MainActor func schonOffen() -> Bool {
    let a = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "").first { $0.processIdentifier != getpid() && $0.isFinishedLaunching }
    guard let a, let u = a.bundleURL else { return false }; NSWorkspace.shared.openApplication(at: u, configuration: NSWorkspace.OpenConfiguration()); return true
}

// MARK: Speichern
/// Fehlende Felder aus älteren Versionen bekommen die Vorgabe, statt dass die Datei verworfen wird.
func lies<T: Codable>(_ d: Data, _ vorgabe: T, listen: [String: Any] = [:]) -> T? {
    guard let alt = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let v = try? JSONEncoder().encode(vorgabe), var neu = try? JSONSerialization.jsonObject(with: v) as? [String: Any] else { return nil }
    for (k, w) in alt { if let m = listen[k] as? [String: Any], let l = w as? [[String: Any]] { neu[k] = l.map { m.merging($0) { _, b in b } } } else { neu[k] = w } }
    return (try? JSONSerialization.data(withJSONObject: neu)).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
}
@MainActor final class Ablage<T: Codable & Equatable>: ObservableObject {
    @Published var e: T { didSet { if e != oldValue { spaeter(); geaendert(oldValue) } } }
    var geaendert: (T) -> Void = { _ in }
    let datei: URL; private(set) var neu = false; private var warten: DispatchWorkItem?
    init(_ name: String, probe: Bool, vorgabe: T, listen: [String: Any] = [:]) {
        let o = probe ? FileManager.default.temporaryDirectory.appendingPathComponent("\(name)-probe-\(getpid())") : FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(name)
        try? FileManager.default.createDirectory(at: o, withIntermediateDirectories: true); datei = o.appendingPathComponent("einstellungen.json")
        if let d = try? Data(contentsOf: datei) {
            if let x = lies(d, vorgabe, listen: listen) { e = x } else { let k = datei.appendingPathExtension("defekt"); try? FileManager.default.removeItem(at: k); try? FileManager.default.moveItem(at: datei, to: k); e = vorgabe; neu = true }
        } else { e = vorgabe; neu = true }
    }
    private func spaeter() { warten?.cancel(); let w = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.sichern() } }; warten = w; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: w) }
    func sichern() { let c = JSONEncoder(); c.outputFormatting = [.prettyPrinted, .sortedKeys]; if let d = try? c.encode(e) { try? d.write(to: datei, options: .atomic) } }
}

// MARK: Bedienelemente der Einstellungen
let AKZENT = Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(hex: 0x4C8BD6) : NSColor(hex: 0x23619F) })
struct DruckStil: ButtonStyle { func makeBody(configuration c: Configuration) -> some View { c.label.scaleEffect(c.isPressed ? 0.94 : 1).animation(.spring(duration: 0.22, bounce: 0.4), value: c.isPressed).contentShape(Rectangle()) } }
struct Karte<C: View>: View { var t: String? = nil; @ViewBuilder var c: C
    var body: some View { VStack(alignment: .leading, spacing: 13) { if let t { Text(t).font(.system(size: 14, weight: .bold)) }; c }.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.primary.opacity(0.045))) } }
struct Zeile<C: View>: View { let t: String; var u: String? = nil; @ViewBuilder var c: C
    var body: some View { HStack { VStack(alignment: .leading, spacing: 2) { Text(t).font(.system(size: 13.5, weight: .medium)); if let u { Text(u).font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) } }; Spacer(minLength: 16); c } } }
struct Schalter: View { let t: String; var u: String? = nil; @Binding var an: Bool
    var body: some View { Zeile(t: t, u: u) { Toggle(t, isOn: $an).toggleStyle(.switch).labelsHidden() } } }
struct Wahl: View { let l: [String]; @Binding var w: Int; @Namespace private var n
    var body: some View { HStack(spacing: 4) { ForEach(l.indices, id: \.self) { i in Button { withAnimation(ruhig ? nil : .spring(duration: 0.28, bounce: 0.2)) { w = i } } label: { Text(l[i]).font(.system(size: 13, weight: .medium)).foregroundStyle(w == i ? .white : .primary).lineLimit(1).frame(maxWidth: .infinity).frame(height: 32).background { if w == i { RoundedRectangle(cornerRadius: 9, style: .continuous).fill(AKZENT).matchedGeometryEffect(id: "a", in: n) } }.contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityAddTraits(w == i ? .isSelected : []) } }.padding(3).background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.primary.opacity(0.06))) } }
struct Farbwahl: View { @Binding var hex: UInt32
    var body: some View { HStack(spacing: 5) { ForEach(FARBEN, id: \.hex) { f in Button { hex = f.hex } label: { Circle().fill(Color(hex: f.hex)).overlay(Circle().strokeBorder(.primary.opacity(0.18), lineWidth: 0.7)).frame(width: 24, height: 24).padding(4).overlay(Circle().strokeBorder(AKZENT, lineWidth: hex == f.hex ? 2.5 : 0)) }.buttonStyle(DruckStil()).help(f.name).accessibilityLabel(f.name) }
        ColorPicker("Eigene Farbe", selection: Binding(get: { Color(hex: hex) }, set: { hex = NSColor($0).hex }), supportsOpacity: false).labelsHidden().help("Eigene Farbe") } } }
struct Regler: View { let t: String; let u: String; @Binding var w: Double; let b: ClosedRange<Double>; var s: Double = 1
    var body: some View { Zeile(t: t, u: u) { Slider(value: $w, in: b, step: s).frame(width: 230).accessibilityLabel(t) } } }
struct Anmelden: View { @State private var an = SMAppService.mainApp.status == .enabled
    var body: some View { Schalter(t: "Beim Anmelden starten", an: Binding(get: { an }, set: { x in try? x ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister(); an = SMAppService.mainApp.status == .enabled })) } }
struct HilfeListe: View { let l: [(String, String, String)]
    var body: some View { Karte { ForEach(l, id: \.1) { x in HStack(spacing: 14) { Image(systemName: x.0).font(.system(size: 17, weight: .medium)).foregroundStyle(AKZENT).frame(width: 28); VStack(alignment: .leading, spacing: 1) { Text(x.1).font(.system(size: 13.5, weight: .semibold)); Text(x.2).font(.system(size: 12.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) } } } } } }
struct Version: View { var body: some View { let i = Bundle.main.infoDictionary; Text("\(i?["CFBundleName"] as? String ?? "") \(i?["CFBundleShortVersionString"] as? String ?? "")").font(.system(size: 12)).foregroundStyle(.tertiary) } }
@MainActor func einstellungsFenster<V: View>(_ titel: String, _ g: NSSize, _ v: V) -> NSWindow {
    let w = NSWindow(contentRect: NSRect(origin: .zero, size: g), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
    w.title = titel; w.titlebarAppearsTransparent = true; w.titleVisibility = .hidden; w.isReleasedWhenClosed = false; w.contentMinSize = NSSize(width: g.width - 80, height: g.height - 100); w.contentView = NSHostingView(rootView: v); w.center(); return w
}

// MARK: Symbolstile
/// Zeichnet App-Symbole einheitlich um: 1 Rauch, 2 Punktraster, 3 eine Farbe. 0 lässt sie, wie sie sind.
enum Symbolstil {
    static func neu(_ b: CGImage, _ stil: Int, _ hex: UInt32, _ bekannt: String?) -> CGImage? {
        guard stil > 0 else { return b }
        let n = 256, r = CGRect(x: 0, y: 0, width: n, height: n), raum = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: raum, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return b }
        let innen = r.insetBy(dx: 25, dy: 25), form = CGPath(roundedRect: innen, cornerWidth: 47, cornerHeight: 47, transform: nil)
        let f = NSColor(hex: hex).usingColorSpace(.sRGB)!, fr = Double(f.redComponent), fg = Double(f.greenComponent), fb = Double(f.blueComponent)
        // Bekannte Apps bekommen ein klares Zeichen
        var zeichen: CGImage?
        if let k = bekannt, let s = NSImage(systemSymbolName: k, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 92, weight: .medium)) {
            let m = min(118 / s.size.width, 112 / s.size.height, 1.15), g = NSSize(width: s.size.width * m, height: s.size.height * m)
            NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
            if stil != 2 { grund(c, form, innen, stil, fr, fg, fb) } else { c.setFillColor(CGColor(gray: 0, alpha: 1)); c.addPath(form); c.fillPath() }
            let weiss = NSImage(size: s.size, flipped: false) { q in s.draw(in: q); NSColor.white.set(); q.fill(using: .sourceAtop); return true }
            weiss.draw(in: NSRect(x: 128 - g.width / 2, y: 128 - g.height / 2, width: g.width, height: g.height)); NSGraphicsContext.restoreGraphicsState()
            if stil != 2 { kante(c, form); return c.makeImage() }
            zeichen = c.makeImage(); c.clear(r)
        }
        c.interpolationQuality = .high; c.draw(zeichen ?? b, in: r)
        guard let roh = c.data?.bindMemory(to: UInt8.self, capacity: n * n * 4) else { return b }
        var hell = [Double](repeating: 0, count: n * n), deck = hell
        for i in 0..<n * n { let a = Double(roh[i * 4 + 3]) / 255; deck[i] = a; if a > 0.01 { hell[i] = min(1, (0.3 * Double(roh[i * 4]) + 0.59 * Double(roh[i * 4 + 1]) + 0.11 * Double(roh[i * 4 + 2])) / 255 / a) } }
        // Heller Grund wird umgekehrt, damit alle Kacheln dunkel sind
        var ring: [Double] = []; for t in stride(from: 52, to: 204, by: 4) { for (x, y) in [(t, 36), (t, 219), (36, t), (219, t)] where deck[y * n + x] > 0.5 { ring.append(hell[y * n + x]) } }
        let grundHell = ring.isEmpty ? 0.3 : ring.sorted()[ring.count / 2], um = grundHell > 0.5, mitte = um ? 1 - grundHell : grundHell
        var spitze = 0.15; for i in stride(from: 0, to: n * n, by: 3) where deck[i] > 0.6 { spitze = max(spitze, abs((um ? 1 - hell[i] : hell[i]) - mitte)) }
        func ton(_ i: Int) -> Double { let h = um ? 1 - hell[i] : hell[i]; return min(1, abs(h - mitte) / spitze) }
        if stil == 2 {
            var punkte: [(CGRect, Double)] = []; let schritt = 9.364, rad = 4.0
            for gy in 0..<22 { for gx in 0..<22 {
                let mx = 25 + (Double(gx) + 0.5) * schritt, my = 25 + (Double(gy) + 0.5) * schritt; var s = 0.0, z = 0.0
                for dy in stride(from: -4, through: 4, by: 1) { for dx in stride(from: -4, through: 4, by: 1) { let x = Int(mx) + dx, y = Int(my) + dy; guard x >= 0, y >= 0, x < n, y < n else { continue }; s += ton(y * n + x) * deck[y * n + x]; z += 1 } }
                let v = s / max(z, 1); if form.contains(CGPoint(x: mx, y: 256 - my)) { punkte.append((CGRect(x: mx - rad, y: 256 - my - rad, width: rad * 2, height: rad * 2), v)) }
            } }
            c.clear(r); c.setFillColor(CGColor(srgbRed: 0.045, green: 0.05, blue: 0.06, alpha: 1)); c.addPath(form); c.fillPath()
            for (q, v) in punkte { c.setFillColor(CGColor(gray: 1, alpha: 0.07 + 0.93 * min(1, max(0, v * 1.5 - 0.12)))); c.fillEllipse(in: q) }
            kante(c, form); return c.makeImage()
        }
        for i in 0..<n * n { let a = deck[i], t = ton(i) * 0.95, oben = 1 - Double(i / n) / 256
            let g: (Double, Double, Double) = stil == 1 ? (0.085 + 0.075 * oben, 0.09 + 0.078 * oben, 0.1 + 0.085 * oben) : (fr * (0.62 + 0.38 * oben), fg * (0.62 + 0.38 * oben), fb * (0.62 + 0.38 * oben))
            func w(_ g: Double) -> UInt8 { UInt8(max(0, min(1, (g + (1 - g) * t) * a)) * 255) }
            roh[i * 4] = w(g.0); roh[i * 4 + 1] = w(g.1); roh[i * 4 + 2] = w(g.2) }
        return c.makeImage()
    }
    private static func grund(_ c: CGContext, _ p: CGPath, _ r: CGRect, _ stil: Int, _ fr: Double, _ fg: Double, _ fb: Double) {
        let o: [CGFloat] = stil == 1 ? [0.16, 0.168, 0.185, 1] : [fr, fg, fb, 1], u: [CGFloat] = stil == 1 ? [0.085, 0.09, 0.1, 1] : [fr * 0.62, fg * 0.62, fb * 0.62, 1], s = CGColorSpace(name: CGColorSpace.sRGB)!
        c.saveGState(); c.addPath(p); c.clip(); c.drawLinearGradient(CGGradient(colorSpace: s, colorComponents: o + u, locations: [0, 1], count: 2)!, start: CGPoint(x: 0, y: r.maxY), end: CGPoint(x: 0, y: r.minY), options: []); c.restoreGState()
    }
    private static func kante(_ c: CGContext, _ p: CGPath) { c.addPath(p); c.setStrokeColor(CGColor(gray: 1, alpha: 0.13)); c.setLineWidth(1.5); c.strokePath() }
    static let zeichen: [String: String] = ["com.apple.finder": "face.smiling", "com.apple.Safari": "safari", "com.apple.mail": "envelope.fill", "com.apple.iCal": "calendar", "com.apple.Notes": "note.text", "com.apple.reminders": "checklist", "com.apple.MobileSMS": "message.fill", "com.apple.FaceTime": "video.fill", "com.apple.Music": "music.note", "com.apple.TV": "appletv.fill", "com.apple.podcasts": "dot.radiowaves.left.and.right", "com.apple.Photos": "camera.macro", "com.apple.Maps": "map.fill", "com.apple.weather": "cloud.sun.fill", "com.apple.clock": "clock.fill", "com.apple.calculator": "plus.forwardslash.minus", "com.apple.systempreferences": "gearshape.fill", "com.apple.AppStore": "bag.fill", "com.apple.AddressBook": "person.crop.circle.fill", "com.apple.iBooksX": "book.fill", "com.apple.Home": "house.fill", "com.apple.stocks": "chart.line.uptrend.xyaxis", "com.apple.news": "newspaper.fill", "com.apple.findmy": "location.circle.fill", "com.apple.VoiceMemos": "waveform", "com.apple.freeform": "scribble.variable", "com.apple.shortcuts": "square.2.layers.3d.fill", "com.apple.Preview": "photo.on.rectangle", "com.apple.TextEdit": "doc.plaintext.fill", "com.apple.Terminal": "terminal.fill", "com.apple.ActivityMonitor": "waveform.path.ecg", "com.apple.DiskUtility": "internaldrive.fill", "com.apple.Chess": "crown.fill", "com.apple.Dictionary": "character.book.closed.fill", "com.apple.FontBook": "textformat", "com.apple.Image_Capture": "camera.viewfinder", "com.apple.PhotoBooth": "camera.fill", "com.apple.QuickTimePlayerX": "play.circle.fill", "com.apple.Stickies": "note", "com.apple.backup.launcher": "clock.arrow.circlepath", "com.apple.Passwords": "key.fill", "com.apple.journal": "book.closed.fill", "com.apple.Automator": "gearshape.2.fill", "com.apple.ScreenSharing": "display.2", "com.apple.airport.airportutility": "wifi", "com.apple.Console": "list.bullet.rectangle.fill", "com.apple.DigitalColorMeter": "eyedropper", "com.apple.grapher": "function", "com.apple.VoiceOverUtility": "accessibility", "com.apple.audio.AudioMIDISetup": "pianokeys", "com.apple.BluetoothFileExchange": "arrow.left.arrow.right", "com.apple.ColorSyncUtility": "circle.hexagongrid.fill", "com.apple.MigrateAssistant": "arrow.right.square.fill", "com.apple.PrintCenter": "printer.fill", "com.apple.SystemProfiler": "info.circle.fill", "com.apple.screenshot.launcher": "camera.metering.center.weighted", "com.apple.iPhoneMirroring": "iphone", "com.apple.ScreenContinuity": "iphone", "com.apple.Magnifier": "plus.magnifyingglass", "com.apple.games": "gamecontroller.fill", "com.apple.mobilephone": "phone.fill", "com.apple.helpviewer": "lightbulb.fill", "com.apple.tips": "lightbulb.fill", "com.apple.dt.Xcode": "hammer.fill", "com.apple.iWork.Keynote": "play.rectangle.on.rectangle.fill", "com.apple.iWork.Pages": "doc.richtext.fill", "com.apple.iWork.Numbers": "chart.bar.fill", "com.apple.iMovieApp": "star.fill", "com.apple.garageband10": "guitars.fill", "com.microsoft.Word": "doc.text.fill", "com.microsoft.Excel": "tablecells.fill", "com.microsoft.Powerpoint": "play.rectangle.fill", "com.microsoft.Outlook": "envelope.badge.fill", "com.microsoft.teams2": "person.3.fill", "com.goodnotesapp.x": "pencil.and.outline", "com.spotify.client": "music.note.list", "com.google.Chrome": "circle.circle", "org.mozilla.firefox": "flame.fill", "com.apple.siri.launcher": "mic.fill"]
}
