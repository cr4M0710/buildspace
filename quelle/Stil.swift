// Klassentresor – Farben, Schriften und gemeinsame Bausteine.
import AppKit
import SwiftUI

extension NSColor { convenience init(hex: UInt32, _ a: CGFloat = 1) { self.init(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a) } }
extension Color {
    init(hex: UInt32) { self.init(nsColor: NSColor(hex: hex)) }
    static func zwei(_ h: UInt32, _ d: UInt32) -> Color { Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(hex: d) : NSColor(hex: h) }) }
}
enum F {
    static let grund = Color.zwei(0xF2F5FA, 0x0E141E), karte = Color.zwei(0xFFFFFF, 0x171F2C), flach = Color.zwei(0xEBF0F8, 0x202A3A), linie = Color.zwei(0xDCE3ED, 0x2A3649), leiste = Color.zwei(0xE7EDF6, 0x121A26), wahl = Color.zwei(0xFFFFFF, 0x35455F)
    static let tinte = Color.zwei(0x14233A, 0xEEF3FB), leise = Color.zwei(0x55647A, 0xA3B1C6), blau = Color.zwei(0x2458BE, 0x86B1FF), knopf = Color.zwei(0x2458BE, 0x2F66D2), orange = Color.zwei(0xA84D08, 0xFFB26B), rot = Color.zwei(0xB3261E, 0xFF9189), gruen = Color.zwei(0x1B7044, 0x7FD6A4), gelb = Color.zwei(0x855600, 0xF4CB6A)
    static let klassen: [Color] = [.zwei(0x2458BE, 0x86B1FF), .zwei(0xB4530A, 0xFFB26B), .zwei(0x1B7044, 0x7FD6A4), .zwei(0x8A3A8F, 0xE2A3E6), .zwei(0x0B6E7D, 0x77D3E0), .zwei(0xA9344B, 0xFF9DAF)]
    static func klasse(_ i: Int) -> Color { klassen[((i % klassen.count) + klassen.count) % klassen.count] }
    static func note(_ n: Double) -> Color { switch Noten.runde(n) { case 1, 2: return gruen; case 3: return blau; case 4: return gelb; default: return rot } }
    static func titel(_ g: CGFloat, fett: Bool = true) -> Font { .custom(fett ? "BricolageTresor-700" : "BricolageTresor-600", size: g) }
}
var ruhig: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
extension View {
    func karte(_ innen: CGFloat = 18) -> some View { padding(innen).background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(F.karte)).overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(F.linie, lineWidth: 1)) }
    func feld() -> some View { textFieldStyle(.plain).font(.system(size: 14)).padding(.horizontal, 12).frame(height: 38).background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(F.flach)).overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(F.linie, lineWidth: 1)) }
}
struct Wackeln: GeometryEffect { var animatableData: CGFloat; func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: 7 * sin(animatableData * .pi * 5), y: 0)) } }

struct Haupt: ButtonStyle { var breit = false; @Environment(\.isEnabled) var an
    func makeBody(configuration c: Configuration) -> some View { c.label.font(.system(size: 14, weight: .semibold)).foregroundStyle(.white).padding(.horizontal, 18).frame(maxWidth: breit ? .infinity : nil).frame(height: 38).background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(F.knopf)).opacity(an ? 1 : 0.45).scaleEffect(c.isPressed && !ruhig ? 0.97 : 1).animation(.spring(duration: 0.25), value: c.isPressed).contentShape(Rectangle()) } }
struct Neben: ButtonStyle { var breit = false; var farbe = F.tinte; @Environment(\.isEnabled) var an
    func makeBody(configuration c: Configuration) -> some View { c.label.font(.system(size: 13.5, weight: .medium)).foregroundStyle(farbe).padding(.horizontal, 14).frame(maxWidth: breit ? .infinity : nil).frame(height: 36).background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(F.flach)).overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(F.linie, lineWidth: 1)).opacity(an ? 1 : 0.45).scaleEffect(c.isPressed && !ruhig ? 0.97 : 1).animation(.spring(duration: 0.25), value: c.isPressed).contentShape(Rectangle()) } }

/// Dauernde Aktion: Ladekreis, danach kurz ein Haken. Bei Fehler wackelt der Knopf.
struct LadeKnopf: View { let titel: String; var symbol: String?; var breit = false; var gesperrt: String?; let tun: () async throws -> Void
    @State private var stand = 0; @State private var w: CGFloat = 0; @State private var meldung = ""
    var body: some View { VStack(alignment: .leading, spacing: 7) {
        Button { if let g = gesperrt { meldung = g; return }; guard stand == 0 else { return }; stand = 1; meldung = ""; Task { @MainActor in do { try await tun(); stand = 2; NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now); try? await Task.sleep(nanoseconds: 800_000_000); stand = 0 } catch { stand = 0; if !(error is CancellationError) { meldung = error.localizedDescription; withAnimation(ruhig ? nil : .linear(duration: 0.4)) { w += 1 } } } } } label: { ZStack { HStack(spacing: 7) { if let symbol { Image(systemName: symbol) }; Text(titel) }.opacity(stand == 0 ? 1 : 0); if stand == 1 { ProgressView().controlSize(.small).tint(.white).environment(\.colorScheme, .dark) }; if stand == 2 { Image(systemName: "checkmark").fontWeight(.bold) } } }.buttonStyle(Haupt(breit: breit)).opacity(gesperrt == nil ? 1 : 0.62).modifier(Wackeln(animatableData: w))
        if !meldung.isEmpty { Text(meldung).font(.system(size: 12.5)).foregroundStyle(gesperrt == nil ? F.rot : F.leise).fixedSize(horizontal: false, vertical: true) } }.onChange(of: gesperrt) { _, _ in meldung = "" } } }
/// Unumkehrbares: gedrückt halten, der Knopf füllt sich.
struct HaltKnopf: View { let titel: String; var symbol = "trash"; let tun: () -> Void
    @State private var f: CGFloat = 0; @State private var t: Task<Void, Never>?; @State private var tipp = false
    var body: some View { HStack(spacing: 7) { Image(systemName: symbol); Text(tipp ? "Gedrückt halten" : titel) }.font(.system(size: 13.5, weight: .medium)).foregroundStyle(F.rot).padding(.horizontal, 14).frame(height: 36)
        .background(GeometryReader { g in ZStack(alignment: .leading) { F.rot.opacity(0.09); F.rot.opacity(0.28).frame(width: g.size.width * f) } }).clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous)).contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { _ in guard t == nil else { return }; withAnimation(.linear(duration: 0.9)) { f = 1 }; t = Task { @MainActor in try? await Task.sleep(nanoseconds: 900_000_000); if !Task.isCancelled { f = 0; tun() } } }.onEnded { _ in if f > 0 { tipp = true; DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { tipp = false } }; t?.cancel(); t = nil; withAnimation(.spring(duration: 0.3)) { f = 0 } })
        .accessibilityElement().accessibilityLabel(titel).accessibilityAddTraits(.isButton).accessibilityAction { tun() } } }
struct Wahl<T: Hashable>: View { @Binding var w: T; let alle: [(T, String)]; @Namespace private var n
    var body: some View { HStack(spacing: 2) { ForEach(alle, id: \.0) { x in Button { withAnimation(ruhig ? nil : .spring(duration: 0.35, bounce: 0.25)) { w = x.0 } } label: { Text(x.1).font(.system(size: 13, weight: w == x.0 ? .semibold : .medium)).foregroundStyle(w == x.0 ? F.tinte : F.leise).padding(.horizontal, 13).frame(height: 30).background { if w == x.0 { RoundedRectangle(cornerRadius: 8, style: .continuous).fill(F.wahl).shadow(color: .black.opacity(0.12), radius: 2, y: 1).matchedGeometryEffect(id: "w", in: n) } }.contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityAddTraits(w == x.0 ? .isSelected : []) } }.padding(3).background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(F.flach)).fixedSize() } }
struct NotenMarke: View { let n: Double?; var genau = false; var g: CGFloat = 13
    var body: some View { if let n { Text(genau ? Noten.schnitt(n) : Noten.text(n)).font(.system(size: g, weight: .semibold).monospacedDigit()).foregroundStyle(F.note(n)).padding(.horizontal, g * 0.6).padding(.vertical, g * 0.22).background(Capsule().fill(F.note(n).opacity(0.13))) } else { Text("–").font(.system(size: g)).foregroundStyle(F.leise) } } }
struct Spiegel: View { let a: [Int]; var hoehe: CGFloat = 70
    var body: some View { let m = max(1, a.max() ?? 1); HStack(alignment: .bottom, spacing: 9) { ForEach(0..<6, id: \.self) { i in VStack(spacing: 4) { Text(a[i] == 0 ? " " : "\(a[i])").font(.system(size: 11.5, weight: .semibold).monospacedDigit()).foregroundStyle(F.tinte); RoundedRectangle(cornerRadius: 4, style: .continuous).fill(a[i] == 0 ? F.linie : F.note(Double(i + 1))).frame(width: 24, height: max(3, hoehe * CGFloat(a[i]) / CGFloat(m))); Text("\(i + 1)").font(.system(size: 11.5)).foregroundStyle(F.leise) } } }.fixedSize().accessibilityElement().accessibilityLabel("Notenspiegel: " + a.enumerated().map { "Note \($0.offset + 1): \($0.element)" }.joined(separator: ", ")) } }
struct Leer: View { let symbol: String, titel: String, text: String; var body: some View { VStack(spacing: 9) { Image(systemName: symbol).font(.system(size: 30, weight: .light)).foregroundStyle(F.blau); Text(titel).font(F.titel(18, fett: false)).foregroundStyle(F.tinte); Text(text).font(.system(size: 13.5)).foregroundStyle(F.leise).multilineTextAlignment(.center).frame(maxWidth: 380) }.frame(maxWidth: .infinity).padding(.vertical, 44) } }
struct Fenster<I: View>: View { let titel: String; var unter = ""; var breite: CGFloat = 460; @ViewBuilder let inhalt: () -> I; @Environment(\.dismiss) var zu
    var body: some View { VStack(alignment: .leading, spacing: 16) { HStack(alignment: .top) { VStack(alignment: .leading, spacing: 4) { Text(titel).font(F.titel(21)).foregroundStyle(F.tinte); if !unter.isEmpty { Text(unter).font(.system(size: 13)).foregroundStyle(F.leise).fixedSize(horizontal: false, vertical: true) } }; Spacer(); Button { zu() } label: { Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(F.leise).frame(width: 30, height: 30).background(Circle().fill(F.flach)) }.buttonStyle(.plain).keyboardShortcut(.cancelAction).accessibilityLabel("Schließen") }; inhalt() }.padding(24).frame(width: breite).background(F.karte) } }
struct Beschriftet<I: View>: View { let t: String; @ViewBuilder let i: () -> I; var body: some View { VStack(alignment: .leading, spacing: 6) { Text(t).font(.system(size: 12.5, weight: .medium)).foregroundStyle(F.leise); i() } } }

/// Tresortür: Erkennungszeichen der App, das Rad dreht sich beim Öffnen.
struct Tresortuer: View { var drehung: Double = 18; var g: CGFloat = 220
    var body: some View { let e = g / 640; ZStack {
        Circle().fill(LinearGradient(colors: [Color(hex: 0xF7FAFF), Color(hex: 0xC6D5EA), Color(hex: 0x8FA7CB)], startPoint: .top, endPoint: .bottom)).shadow(color: .black.opacity(0.32), radius: 26 * e, y: 18 * e)
        ForEach(0..<8, id: \.self) { i in Circle().fill(LinearGradient(colors: [Color(hex: 0x8CA4C8), Color(hex: 0x5A739B)], startPoint: .top, endPoint: .bottom)).frame(width: 38 * e, height: 38 * e).offset(y: -278 * e).rotationEffect(.degrees(Double(i) * 45)) }
        Circle().fill(RadialGradient(colors: [Color(hex: 0x2A4C86), Color(hex: 0x101F42)], center: UnitPoint(x: 0.5, y: 0.3), startRadius: 0, endRadius: 330 * e)).frame(width: 476 * e, height: 476 * e)
        ForEach(0..<36, id: \.self) { i in Capsule().fill(Color(hex: 0xBBD0EE).opacity(0.75)).frame(width: 6 * e, height: (i % 3 == 0 ? 20 : 11) * e).offset(y: -214 * e).rotationEffect(.degrees(Double(i) * 10)) }
        ZStack { ForEach(0..<3, id: \.self) { i in ZStack { Capsule().frame(width: 40 * e, height: 190 * e).offset(y: -92 * e); Circle().frame(width: 76 * e, height: 76 * e).offset(y: -186 * e) }.foregroundStyle(LinearGradient(colors: [Color(hex: 0xFFD08A), Color(hex: 0xEE8A2C)], startPoint: .top, endPoint: .bottom)).rotationEffect(.degrees(Double(i) * 120)) }; Circle().fill(Color(hex: 0xF6A850)).frame(width: 148 * e, height: 148 * e) }.compositingGroup().shadow(color: .black.opacity(0.45), radius: 14 * e, y: 12 * e).rotationEffect(.degrees(drehung))
        Circle().fill(Color(hex: 0xFFF3DF)).frame(width: 84 * e, height: 84 * e); Image(systemName: "lock.fill").font(.system(size: 38 * e)).foregroundStyle(Color(hex: 0x7A3E08))
    }.frame(width: g, height: g).accessibilityHidden(true) } }
