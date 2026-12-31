// Lichtsprung – Einstellungsfenster.
import AppKit
import SwiftUI
import CoreImage.CIFilterBuiltins

@MainActor final class Fenster {
    static let s = Fenster(); var win: NSWindow?
    func zeigen() {
        if win == nil { let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 520), styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered, defer: false); w.title = "Lichtsprung"; w.titlebarAppearsTransparent = true; w.titleVisibility = .hidden; w.isReleasedWhenClosed = false; let h = NSHostingView(rootView: Ansicht(z: Zentrale.s)); h.sizingOptions = []; h.safeAreaRegions = []; w.contentView = h; w.setContentSize(NSSize(width: 760, height: 540)); w.center(); win = w }
        NSApp.activate(ignoringOtherApps: true); win?.makeKeyAndOrderFront(nil)
    }
}
func qrBild(_ t: String) -> NSImage {
    let f = CIFilter.qrCodeGenerator(); f.message = Data(t.utf8); f.correctionLevel = "M"
    guard let o = f.outputImage?.transformed(by: CGAffineTransform(scaleX: 12, y: 12)), let c = CIContext().createCGImage(o, from: o.extent) else { return NSImage() }
    return NSImage(cgImage: c, size: o.extent.size)
}
struct Ansicht: View {
    @ObservedObject var z: Zentrale
    let ruhig = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    let ton = Color(red: 0.23, green: 0.29, blue: 0.88)
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                Text("iPhone verbinden").font(.system(size: 20, weight: .bold))
                if let a = z.adresse {
                    Image(nsImage: qrBild(a)).interpolation(.none).resizable().frame(width: 196, height: 196).padding(12).background(.white, in: RoundedRectangle(cornerRadius: 18)).accessibilityLabel("QR-Code zum Verbinden")
                    HStack(spacing: 7) { Circle().fill(z.verbunden > 0 ? Color.green : Color.secondary.opacity(0.5)).frame(width: 9, height: 9); Text(z.verbunden == 0 ? "Noch kein iPhone verbunden" : z.verbunden == 1 ? "1 Gerät verbunden" : "\(z.verbunden) Geräte verbunden").font(.system(size: 13, weight: .medium)) }
                    Text("Scanne den Code mit der iPhone-Kamera. Beide Geräte müssen im selben WLAN sein.").font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Toggle("Seite lädt nicht: IP-Adresse nutzen", isOn: $z.mitIP).font(.system(size: 12)).toggleStyle(.checkbox)
                } else if z.startFehler { Text("Lichtsprung konnte nicht starten, weil die Verbindung belegt ist. Beende die App und öffne sie neu.").font(.system(size: 13)).fixedSize(horizontal: false, vertical: true) } else { ProgressView() }
                Spacer(minLength: 0)
                Button("Neuen Code erzeugen") { z.codeWechseln() }.controlSize(.small).help("Trennt alle Geräte. Danach muss der neue Code gescannt werden.")
            }.padding(EdgeInsets(top: 40, leading: 24, bottom: 22, trailing: 20)).frame(width: 268, alignment: .leading).frame(maxHeight: .infinity).background(Color.primary.opacity(0.045))
            VStack(alignment: .leading, spacing: 14) {
                HStack { Text("Effekt").font(.system(size: 20, weight: .bold)); Spacer(); Button { z.vorfuehren() } label: { Label("Vorführen", systemImage: "play.fill") } }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(EFFEKTE, id: \.0) { e in
                        Button { z.effekt = e.0 } label: {
                            ZStack(alignment: .bottomLeading) {
                                Image(nsImage: NSImage(contentsOf: Bundle.main.resourceURL!.appendingPathComponent("web/vorschau/\(e.0).jpg")) ?? NSImage()).resizable().aspectRatio(contentMode: .fill).frame(height: 126).clipped()
                                LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
                                Text(e.1).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white).padding(10)
                            }.frame(height: 126).clipShape(RoundedRectangle(cornerRadius: 13)).overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(z.effekt == e.0 ? ton : .clear, lineWidth: 4))
                                .overlay(alignment: .topTrailing) { if z.effekt == e.0 { Image(systemName: "checkmark.circle.fill").font(.system(size: 20)).foregroundStyle(.white, ton).padding(10) } }
                        }.buttonStyle(.plain).accessibilityAddTraits(z.effekt == e.0 ? .isSelected : [])
                    }
                }
                Divider()
                HStack { Text("Ablegen in"); Spacer(); Label(z.ordner.lastPathComponent == "Desktop" ? "Schreibtisch" : FileManager.default.displayName(atPath: z.ordner.path), systemImage: "folder").foregroundStyle(.secondary).lineLimit(1); Button("Ändern …") { waehle() } }
                Toggle("Danach gleich einsetzen können (in die Zwischenablage legen)", isOn: $z.kopieren)
                Toggle("Beim Anmelden starten", isOn: Binding(get: { z.autostart }, set: { z.setzeAutostart($0) }))
                if ruhig { Label("Auf diesem Mac ist „Bewegung reduzieren“ an. Darum läuft immer der ruhige Regenbogen.", systemImage: "info.circle").foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                Spacer(minLength: 0)
            }.font(.system(size: 13)).padding(EdgeInsets(top: 40, leading: 24, bottom: 20, trailing: 24))
        }.frame(maxWidth: .infinity, maxHeight: .infinity).ignoresSafeArea()
    }
    func waehle() { let p = NSOpenPanel(); p.canChooseDirectories = true; p.canChooseFiles = false; p.canCreateDirectories = true; p.prompt = "Hier ablegen"; p.directoryURL = z.ordner; if p.runModal() == .OK, let u = p.url { z.ordner = u } }
}
