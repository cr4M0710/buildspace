// Klassentresor – PDF für Rückmeldebogen und Notenliste (echter Text, A4).
import AppKit
import CoreText
import UniformTypeIdentifiers

final class Blatt {
    let d = NSMutableData(); private var c: CGContext; private(set) var W: CGFloat, H: CGFloat; let r: CGFloat = 50; var y: CGFloat = 0; private(set) var seiten = 0
    init(quer: Bool = false) { W = quer ? 841.89 : 595.28; H = quer ? 595.28 : 841.89; var b = CGRect(x: 0, y: 0, width: W, height: H); c = CGContext(consumer: CGDataConsumer(data: d as CFMutableData)!, mediaBox: &b, nil)!; neu() }
    func neu() { if seiten > 0 { c.endPDFPage() }; c.beginPDFPage(nil); seiten += 1; y = H - r }
    func ende() -> Data { c.endPDFPage(); c.closePDF(); return d as Data }
    static let tinte = NSColor(hex: 0x1B2F4A), text = NSColor(hex: 0x22262A), blau = NSColor(hex: 0x2E6099), leise = NSColor(hex: 0x56616E), flaeche = NSColor(hex: 0xE6EEF8)
    static func schrift(_ g: CGFloat, _ w: NSFont.Weight = .regular) -> NSFont { .systemFont(ofSize: g, weight: w) }
    private func att(_ s: String, _ f: NSFont, _ fa: NSColor, _ al: NSTextAlignment = .left, _ zeile: CGFloat = 1.3, umbruch: Bool = true) -> NSAttributedString { let p = NSMutableParagraphStyle(); p.lineHeightMultiple = zeile; p.alignment = al; if !umbruch { p.lineBreakMode = .byTruncatingTail }; return NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: fa, .paragraphStyle: p]) }
    func absatz(_ s: String, _ f: NSFont = schrift(11), _ fa: NSColor = text, nach: CGFloat = 8) {
        let fs = CTFramesetterCreateWithAttributedString(att(s, f, fa)); let n = (s as NSString).length; var a = 0
        while a < n { var fit = CFRange(); let g = CTFramesetterSuggestFrameSizeWithConstraints(fs, CFRange(location: a, length: 0), nil, CGSize(width: W - 2 * r, height: max(0, y - r)), &fit); if fit.length == 0 { if y >= H - r - 1 { break }; neu(); continue }
            let ho = ceil(g.height) + 2; CTFrameDraw(CTFramesetterCreateFrame(fs, CFRange(location: a, length: fit.length), CGPath(rect: CGRect(x: r, y: y - ho, width: W - 2 * r, height: ho), transform: nil), nil), c); y -= ho; a += fit.length; if a < n { neu() } }
        y -= nach
    }
    func zelle(_ s: String, _ x: CGFloat, _ oben: CGFloat, _ b: CGFloat, _ h: CGFloat, _ f: NSFont, _ fa: NSColor = text, _ al: NSTextAlignment = .left) { NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false); let a = att(s, f, fa, al, 1, umbruch: false), g = a.size(); a.draw(in: CGRect(x: x + 4, y: oben - h + (h - g.height) / 2, width: b - 8, height: g.height + 1)); NSGraphicsContext.restoreGraphicsState() }
    func flaeche(_ x: CGFloat, _ oben: CGFloat, _ b: CGFloat, _ h: CGFloat, _ f: NSColor, rund: CGFloat = 0) { c.setFillColor(f.cgColor); c.addPath(CGPath(roundedRect: CGRect(x: x, y: oben - h, width: b, height: h), cornerWidth: rund, cornerHeight: rund, transform: nil)); c.fillPath() }
    func linie(_ x: CGFloat, _ yy: CGFloat, _ b: CGFloat, _ f: NSColor = NSColor(hex: 0xC9D3DF), _ d: CGFloat = 0.6) { c.setStrokeColor(f.cgColor); c.setLineWidth(d); c.move(to: CGPoint(x: x, y: yy)); c.addLine(to: CGPoint(x: x + b, y: yy)); c.strokePath() }
}
enum Druck {
    static func bogen(_ k: Klasse, _ s: Schueler, _ t: Rueckmeldung) -> Data {
        let b = Blatt(), w = b.W - 2 * b.r; b.absatz(t.titel, Blatt.schrift(20, .bold), Blatt.tinte, nach: 2); b.absatz("\(s.schoen)   ·   Klasse \(k.titel)   ·   \(k.fach)   ·   \(t.datum.kurz)", Blatt.schrift(11), Blatt.leise, nach: 14)
        if let sp = k.spalten.first(where: { $0.id == t.spalte }), sp.mitPunkten, let p = k.punkte(sp, s.id) {
            b.flaeche(b.r, b.y, w, 24, Blatt.flaeche); b.zelle("Aufgabe", b.r, b.y, w - 120, 24, Blatt.schrift(10.5, .semibold), Blatt.tinte); b.zelle("Punkte", b.r + w - 120, b.y, 120, 24, Blatt.schrift(10.5, .semibold), Blatt.tinte, .right); b.y -= 24
            for a in sp.aufgaben { b.zelle(a.titel, b.r, b.y, w - 120, 22, Blatt.schrift(10.5)); b.zelle("\(sp.werte[s.id]?.punkte[a.id].map { Noten.zahl($0) } ?? "–") von \(Noten.zahl(a.max))", b.r + w - 120, b.y, 120, 22, Blatt.schrift(10.5), Blatt.text, .right); b.y -= 22; b.linie(b.r, b.y, w); if b.y < 120 { b.neu() } }
            b.zelle("Gesamt", b.r, b.y, w - 120, 26, Blatt.schrift(11, .bold), Blatt.tinte); b.zelle("\(Noten.zahl(p)) von \(Noten.zahl(sp.max))", b.r + w - 120, b.y, 120, 26, Blatt.schrift(11, .bold), Blatt.tinte, .right); b.y -= 26
            if let n = k.note(sp, s.id) { b.zelle("Note", b.r, b.y, w - 120, 26, Blatt.schrift(11, .bold), Blatt.tinte); b.zelle(Noten.text(n), b.r + w - 120, b.y, 120, 26, Blatt.schrift(13, .bold), Blatt.blau, .right); b.y -= 26 }; b.y -= 14 }
        b.absatz("Rückmeldung", Blatt.schrift(13, .semibold), Blatt.tinte, nach: 2); b.absatz(t.text, Blatt.schrift(12), nach: 50); if b.y < b.r + 30 { b.neu(); b.y -= 30 }
        b.linie(b.r, b.y, 210, Blatt.leise); b.linie(b.r + w - 210, b.y, 210, Blatt.leise); b.zelle("Lehrkraft", b.r - 4, b.y - 2, 210, 16, Blatt.schrift(10), Blatt.leise); b.zelle("Erziehungsberechtigte", b.r + w - 214, b.y - 2, 210, 16, Blatt.schrift(10), Blatt.leise); return b.ende()
    }
    static func liste(_ k: Klasse, _ hj: Int) -> Data {
        let b = Blatt(quer: true), w = b.W - 2 * b.r, sp = k.spalten.filter { hj == 0 || $0.hj == hj }.sorted { $0.datum < $1.datum }; let proSeite = 9, stapel = max(1, Int(ceil(Double(sp.count) / Double(proSeite))))
        for q in 0..<stapel { let teil = Array(sp.dropFirst(q * proSeite).prefix(proSeite)), nb: CGFloat = 165, eb: CGFloat = 62, cb = teil.isEmpty ? 0 : min(90, (w - nb - 2 * eb) / CGFloat(teil.count))
            func kopf() { b.absatz("\(k.titel) · \(k.fach)", Blatt.schrift(17, .bold), Blatt.tinte, nach: 0); b.absatz("Schuljahr \(k.schuljahr), \(hj == 0 ? "ganzes Jahr" : "\(hj). Halbjahr") · Stand \(Date().kurz)", Blatt.schrift(10), Blatt.leise, nach: 8); b.flaeche(b.r, b.y, nb + cb * CGFloat(teil.count) + 2 * eb, 34, Blatt.flaeche); let f = Blatt.schrift(9, .semibold); b.zelle("Name", b.r, b.y, nb, 34, f, Blatt.tinte)
                for (i, s) in teil.enumerated() { let x = b.r + nb + CGFloat(i) * cb; b.zelle(s.titel, x, b.y - 2, cb, 17, f, Blatt.tinte, .center); b.zelle(s.datum.tagMonat, x, b.y - 17, cb, 14, Blatt.schrift(8), Blatt.leise, .center) }; let x = b.r + nb + cb * CGFloat(teil.count); b.zelle("Schnitt", x, b.y, eb, 34, f, Blatt.tinte, .center); b.zelle("Note", x + eb, b.y, eb, 34, f, Blatt.tinte, .center); b.y -= 34 }
            if q > 0 { b.neu() }; kopf()
            for s in k.sortiert { if b.y < b.r + 18 { b.neu(); kopf() }; b.zelle(s.name, b.r, b.y, nb, 18, Blatt.schrift(10)); for (i, c) in teil.enumerated() { b.zelle(k.note(c, s.id).map(Noten.text) ?? "–", b.r + nb + CGFloat(i) * cb, b.y, cb, 18, Blatt.schrift(10), Blatt.text, .center) }
                let x = b.r + nb + cb * CGFloat(teil.count); b.zelle(k.gesamt(s.id, hj).map(Noten.schnitt) ?? "–", x, b.y, eb, 18, Blatt.schrift(10), Blatt.text, .center); b.zelle(s.fest["\(hj)"].map(String.init) ?? "", x + eb, b.y, eb, 18, Blatt.schrift(10.5, .bold), Blatt.blau, .center); b.y -= 18; b.linie(b.r, b.y, nb + cb * CGFloat(teil.count) + 2 * eb) } }
        return b.ende()
    }
    @MainActor static func ablegen(_ d: Data, _ name: String) -> Bool { let p = NSSavePanel(); p.nameFieldStringValue = name.replacingOccurrences(of: "/", with: "-") + ".pdf"; p.allowedContentTypes = [.pdf]; p.message = "Die PDF ist nicht verschlüsselt. Lösche sie, sobald du sie gedruckt hast."; guard p.runModal() == .OK, let u = p.url else { return false }; do { try d.write(to: u, options: .atomic); NSWorkspace.shared.open(u); return true } catch { NSAlert(error: error).runModal(); return false } }
}
