// Randnotiz – Schreibfeld: Kästchen, Punkte, Links, Zeitangaben, Zeilen ziehen.
import AppKit
import SwiftUI

extension NSAttributedString.Key {
    static let rnFett = NSAttributedString.Key("rnFett"), rnKursiv = NSAttributedString.Key("rnKursiv")
    static let rnID = NSAttributedString.Key("rnID"), rnTermin = NSAttributedString.Key("rnTermin"), rnAngabe = NSAttributedString.Key("rnAngabe")
}

struct Aussehen: Equatable {
    var farbe: Int, dunkel: Bool, groesse: CGFloat, schrift: Int, rechnen: Bool
    var tinte: NSColor { dunkel ? NSColor(white: 0.93, alpha: 1) : NSColor(white: 0.13, alpha: 1) }
    var leise: NSColor { dunkel ? NSColor(white: 1, alpha: 0.42) : NSColor(white: 0, alpha: 0.45) }
    /// Akzent für Schrift: auf hellem Grund abgedunkelt, damit er lesbar bleibt.
    var akzent: NSColor { dunkel ? farbNS : (farbNS.blended(withFraction: 0.42, of: .black) ?? farbNS) }
    var farbNS: NSColor { farbton(farbe) }
    func font(_ fett: Bool, _ kursiv: Bool) -> NSFont {
        var f = NSFont.systemFont(ofSize: groesse, weight: fett ? .bold : .regular)
        let d: NSFontDescriptor.SystemDesign? = [nil, .rounded, .serif, .monospaced][min(max(schrift, 0), 3)]
        if let d, let x = f.fontDescriptor.withDesign(d), let g = NSFont(descriptor: x, size: groesse) { f = g }
        if kursiv { f = NSFontManager.shared.convert(f, toHaveTrait: .italicFontMask) }
        return f
    }
}

final class NotizText: NSTextView {
    var aus = Aussehen(farbe: 0, dunkel: true, groesse: 14, schrift: 0, rechnen: true)
    var beiAenderung: (() -> Void)?
    var beiEscape: (() -> Void)?
    private var laedt = false
    private var griff: Int?                 // Zeile, an deren Rand die Maus steht
    private var ziel: CGFloat?              // Einfügelinie beim Ziehen
    private static let linkSucher = try! NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    static func bauen() -> NotizText {
        let ts = NSTextStorage(), lm = NSLayoutManager(), tc = NSTextContainer(size: NSSize(width: 300, height: CGFloat.greatestFiniteMagnitude))
        tc.widthTracksTextView = true; tc.lineFragmentPadding = 0
        ts.addLayoutManager(lm); lm.addTextContainer(tc)
        let t = NotizText(frame: NSRect(x: 0, y: 0, width: 300, height: 100), textContainer: tc)
        t.speicher = ts
        t.minSize = .zero; t.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        t.isVerticallyResizable = true; t.isHorizontallyResizable = false; t.autoresizingMask = [.width]
        t.textContainerInset = NSSize(width: 20, height: 12)
        t.drawsBackground = false; t.isRichText = true; t.importsGraphics = false; t.usesFontPanel = false; t.allowsUndo = true
        t.isAutomaticQuoteSubstitutionEnabled = false; t.isAutomaticDashSubstitutionEnabled = false; t.isAutomaticLinkDetectionEnabled = false
        t.isAutomaticDataDetectionEnabled = false; t.isAutomaticTextReplacementEnabled = true; t.isContinuousSpellCheckingEnabled = false
        t.setAccessibilityLabel("Notiztext")
        return t
    }
    private var speicher: NSTextStorage?    // hält den Textspeicher am Leben

    // MARK: Laden und Auslesen
    func laden(_ n: Notiz) {
        guard let ts = textStorage else { return }
        laedt = true
        let wahl = selectedRange()
        let a = NSMutableAttributedString(string: n.text), len = a.length
        for s in n.stile where s.o >= 0 && s.o + s.l <= len {
            let r = NSRange(location: s.o, length: s.l)
            if s.fett { a.addAttribute(.rnFett, value: true, range: r) }
            if s.kursiv { a.addAttribute(.rnKursiv, value: true, range: r) }
        }
        for t in n.termine where t.o >= 0 && t.o + t.l <= len {
            let r = NSRange(location: t.o, length: t.l)
            a.addAttributes([.rnTermin: t.wann as NSDate, .rnAngabe: (n.text as NSString).substring(with: r)], range: r)
        }
        var k = 0
        for r in absaetze(n.text as NSString) where [.offen, .fertig].contains(artVon((n.text as NSString).substring(with: r))) {
            if k < n.ids.count { a.addAttribute(.rnID, value: n.ids[k], range: NSRange(location: r.location, length: 1)) }
            k += 1
        }
        ts.setAttributedString(a)
        undoManager?.removeAllActions(withTarget: ts)
        stilen()
        setSelectedRange(NSRange(location: min(wahl.location, len), length: 0))
        laedt = false
    }
    func auslesen(_ n: inout Notiz) {
        guard let ts = textStorage else { return }
        let voll = NSRange(location: 0, length: ts.length)
        n.text = ts.string
        n.stile = []; n.termine = []; n.ids = []
        ts.enumerateAttributes(in: voll) { a, r, _ in
            let f = a[.rnFett] != nil, k = a[.rnKursiv] != nil
            if f || k {
                if let l = n.stile.last, l.o + l.l == r.location, l.fett == f, l.kursiv == k { n.stile[n.stile.count - 1].l += r.length }
                else { n.stile.append(Stil(o: r.location, l: r.length, fett: f, kursiv: k)) }
            }
        }
        ts.enumerateAttribute(.rnTermin, in: voll) { v, r, _ in if let d = v as? Date { n.termine.append(Termin(o: r.location, l: r.length, wann: d)) } }
        ts.enumerateAttribute(.rnID, in: voll) { v, _, _ in if let s = v as? String { n.ids.append(s) } }
    }

    func absaetze(_ s: NSString) -> [NSRange] {
        var aus: [NSRange] = [], p = 0
        while p < s.length { let r = s.paragraphRange(for: NSRange(location: p, length: 0)); aus.append(r); p = NSMaxRange(r) }
        if s.length == 0 || s.character(at: s.length - 1) == 10 { aus.append(NSRange(location: s.length, length: 0)) }
        return aus
    }
    private func inhaltsEnde(_ r: NSRange) -> Int { let s = string as NSString; return r.length > 0 && s.character(at: NSMaxRange(r) - 1) == 10 ? NSMaxRange(r) - 1 : NSMaxRange(r) }
    private func art(_ r: NSRange) -> Zeile.Art { artVon((string as NSString).substring(with: r)) }

    // MARK: Gestalten
    private var zeilenhoehe: CGFloat { (aus.groesse * 1.6).rounded() }
    private func basis() -> [NSAttributedString.Key: Any] {
        let p = NSMutableParagraphStyle()
        p.minimumLineHeight = zeilenhoehe; p.maximumLineHeight = zeilenhoehe
        let f = aus.font(false, false)
        return [.font: f, .foregroundColor: aus.tinte, .paragraphStyle: p, .baselineOffset: max(0, (zeilenhoehe - (f.ascender - f.descender)) / 2)]
    }
    func stilen() {
        guard let ts = textStorage, !hasMarkedText() else { return }
        let s = ts.string as NSString, voll = NSRange(location: 0, length: s.length)
        var fett: [NSRange] = [], kursiv: [NSRange] = [], termine: [(NSRange, Date, String)] = [], ids: [Int: String] = [:], benutzt = Set<String>()
        ts.enumerateAttribute(.rnFett, in: voll) { v, r, _ in if v as? Bool == true { fett.append(r) } }
        ts.enumerateAttribute(.rnKursiv, in: voll) { v, r, _ in if v as? Bool == true { kursiv.append(r) } }
        ts.enumerateAttribute(.rnTermin, in: voll) { v, r, _ in
            if let d = v as? Date, let t = ts.attribute(.rnAngabe, at: r.location, effectiveRange: nil) as? String { termine.append((r, d, t)) }
        }
        let zs = absaetze(s)
        for r in zs where r.length > 0 { if [.offen, .fertig].contains(art(r)), let id = ts.attribute(.rnID, at: r.location, effectiveRange: nil) as? String, benutzt.insert(id).inserted { ids[r.location] = id } }

        let grund = basis()
        let ein = NSMutableParagraphStyle(); ein.setParagraphStyle(grund[.paragraphStyle] as! NSParagraphStyle)
        ein.headIndent = 25; ein.tabStops = [NSTextTab(textAlignment: .left, location: 25)]
        ts.beginEditing()
        ts.setAttributes(grund, range: voll)
        for r in fett { ts.addAttributes([.rnFett: true, .font: aus.font(true, false)], range: r) }
        for r in kursiv {
            ts.addAttribute(.rnKursiv, value: true, range: r)
            ts.enumerateAttribute(.rnFett, in: r) { v, x, _ in ts.addAttribute(.font, value: aus.font(v != nil, true), range: x) }
        }
        for m in Self.linkSucher.matches(in: ts.string, range: voll) {
            if let u = m.url, ["http", "https", "mailto"].contains(u.scheme ?? "") { ts.addAttribute(.link, value: u, range: m.range) }
        }
        for r in zs where r.length > 0 {
            let a = art(r); if a == .text { continue }
            ts.addAttribute(.paragraphStyle, value: ein, range: r)
            let vor = NSRange(location: r.location, length: min(2, r.length))
            ts.addAttribute(.foregroundColor, value: NSColor.clear, range: vor)
            ts.addAttribute(.font, value: aus.font(false, false), range: vor)
            if a == .punkt { continue }
            ts.addAttribute(.rnID, value: ids[r.location] ?? UUID().uuidString, range: NSRange(location: r.location, length: 1))
            let von = r.location + 2, inh = NSRange(location: von, length: max(0, inhaltsEnde(r) - von)), text = s.substring(with: inh)
            if let (p, neu) = Zeitfinder.finde(text) {
                let g = NSRange(location: von + p.location, length: p.length), angabe = s.substring(with: g)
                // Gleiche Angabe in derselben Zeile behält ihren Zeitpunkt („morgen“ bleibt der gemeinte Tag).
                let alt = termine.first { NSIntersectionRange($0.0, r).length > 0 && $0.2 == angabe }?.1
                ts.addAttributes([.rnTermin: (alt ?? neu) as NSDate, .rnAngabe: angabe, .foregroundColor: aus.akzent], range: g)
            }
            if a == .fertig { ts.addAttributes([.strikethroughStyle: NSUnderlineStyle.single.rawValue, .strikethroughColor: aus.leise, .foregroundColor: aus.leise], range: inh) }
        }
        ts.endEditing()
        linkTextAttributes = [.foregroundColor: aus.akzent, .underlineStyle: NSUnderlineStyle.single.rawValue, .cursor: NSCursor.pointingHand]
        insertionPointColor = aus.akzent
        selectedTextAttributes = [.backgroundColor: aus.farbNS.withAlphaComponent(0.35)]
        var t = typingAttributes
        for (k, v) in grund { t[k] = v }
        for k in [NSAttributedString.Key.link, .rnID, .rnTermin, .rnAngabe, .strikethroughStyle, .strikethroughColor] { t[k] = nil }
        typingAttributes = t
        needsDisplay = true
    }
    override func didChangeText() { super.didChangeText(); if laedt { return }; stilen(); beiAenderung?() }

    @discardableResult func ersetze(_ r: NSRange, _ s: String) -> Bool {
        guard shouldChangeText(in: r, replacementString: s) else { return false }
        textStorage?.replaceCharacters(in: r, with: s)
        didChangeText(); return true
    }
    private func zeile(_ ort: Int? = nil) -> NSRange { (string as NSString).paragraphRange(for: NSRange(location: ort ?? selectedRange().location, length: 0)) }

    // MARK: Tippen
    override func insertText(_ x: Any, replacementRange: NSRange) {
        super.insertText(x, replacementRange: replacementRange)
        guard let s = (x as? String) ?? (x as? NSAttributedString)?.string, s.count == 1, !hasMarkedText() else { return }
        let r = zeile(), t = (string as NSString).substring(with: NSRange(location: r.location, length: selectedRange().location - r.location))
        if s == "]", ["[]", "[ ]", "[x]"].contains(t) { ersetzeAnfang(r, t.utf16.count, t == "[x]" ? FERTIG : OFFEN) }
        else if s == " ", ["- ", "* "].contains(t) { ersetzeAnfang(r, 2, PUNKT) }
        else if s == "=", aus.rechnen, let e = Rechner.ergebnis(vor: String(t.dropLast())) {
            ersetze(selectedRange(), " " + e)
        }
    }
    private func ersetzeAnfang(_ r: NSRange, _ l: Int, _ s: String) {
        ersetze(NSRange(location: r.location, length: l), s)
        setSelectedRange(NSRange(location: r.location + s.utf16.count, length: 0))
    }
    override func insertNewline(_ sender: Any?) {
        let r = zeile(), a = art(r), w = selectedRange()
        guard a != .text, w.location >= r.location + 2 else { return super.insertNewline(sender) }
        if inhaltsEnde(r) == r.location + 2 { ersetzeAnfang(r, 2, ""); return }     // leere Zeile beendet die Liste
        super.insertText("\n" + (a == .punkt ? PUNKT : OFFEN), replacementRange: w)
        scrollRangeToVisible(selectedRange())
    }
    override func deleteBackward(_ sender: Any?) {
        let r = zeile(), w = selectedRange()
        if w.length == 0, art(r) != .text, w.location == r.location + 2 { ersetzeAnfang(r, 2, ""); return }
        super.deleteBackward(sender)
    }
    override func moveLeft(_ sender: Any?) {
        let r = zeile(), w = selectedRange()
        if w.length == 0, art(r) != .text, w.location == r.location + 2 { if r.location > 0 { setSelectedRange(NSRange(location: r.location - 1, length: 0)) }; return }
        super.moveLeft(sender)
    }
    override func setSelectedRanges(_ rs: [NSValue], affinity: NSSelectionAffinity, stillSelecting: Bool) {
        var rs = rs
        if rs.count == 1, rs[0].rangeValue.length == 0 {
            let s = string as NSString, l = rs[0].rangeValue.location
            if l <= s.length {
                let r = s.paragraphRange(for: NSRange(location: l, length: 0))
                if r.length >= 2, artVon(s.substring(with: r)) != .text, l < r.location + 2 { rs = [NSValue(range: NSRange(location: r.location + 2, length: 0))] }
            }
        }
        super.setSelectedRanges(rs, affinity: affinity, stillSelecting: stillSelecting)
    }
    override func cancelOperation(_ sender: Any?) { beiEscape?() }
    override func paste(_ sender: Any?) {
        guard var s = NSPasteboard.general.string(forType: .string) else { return }
        s = s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        for (muster, neu) in [(#"(?m)^\s*[-*] \[ ?\] "#, OFFEN), (#"(?m)^\s*[-*] \[[xX]\] "#, FERTIG), (#"(?m)^\s*\[ ?\] "#, OFFEN), (#"(?m)^\s*[☐] ?"#, OFFEN), (#"(?m)^\s*[☑☒✓] ?"#, FERTIG), (#"(?m)^\s*[-*•] "#, PUNKT)] {
            s = s.replacingOccurrences(of: muster, with: neu, options: .regularExpression)
        }
        let w = selectedRange(), r = zeile(w.location)
        if artVon(s) != .text, art(r) != .text || w.location != r.location { s = String(s.dropFirst(2)) }   // Zeile hat schon ein Zeichen
        super.insertText(s, replacementRange: w)
    }
    override var acceptableDragTypes: [NSPasteboard.PasteboardType] { [.string, .URL] }

    // MARK: Befehle der Leiste
    /// Macht die gewählten Zeilen zu Aufgaben oder Punkten – oder nimmt das Zeichen wieder weg.
    func umschalten(_ neu: Zeile.Art) {
        let s = string as NSString, w = selectedRange()
        let zs = absaetze(s).filter { NSIntersectionRange($0, w).length > 0 || NSLocationInRange(w.location, $0) || ($0.length == 0 && w.location == $0.location) || (NSMaxRange($0) == s.length && w.location == s.length && inhaltsEnde($0) == s.length) }
        let alle = zs.allSatisfy { let a = art($0); return neu == .punkt ? a == .punkt : (a == .offen || a == .fertig) }
        undoManager?.beginUndoGrouping()
        for r in zs.reversed() {
            let da = art(r) == .text ? 0 : 2
            ersetze(NSRange(location: r.location, length: da), alle ? "" : (neu == .punkt ? PUNKT : OFFEN))
        }
        undoManager?.endUndoGrouping()
        window?.makeFirstResponder(self)
    }
    /// „Aufgabe“-Knopf: leere Zeile wird zur Aufgabe, sonst kommt darunter eine neue.
    func neueAufgabe() {
        let r = zeile()
        window?.makeFirstResponder(self)
        if inhaltsEnde(r) - r.location == 0 { ersetzeAnfang(r, 0, OFFEN); return }
        if art(r) != .text, inhaltsEnde(r) == r.location + 2 { if art(r) == .punkt { ersetzeAnfang(r, 2, OFFEN) }; return }
        setSelectedRange(NSRange(location: inhaltsEnde(r), length: 0))
        super.insertText("\n" + OFFEN, replacementRange: selectedRange())
        scrollRangeToVisible(selectedRange())
    }
    /// Setzt eine Zeitangabe in die aktuelle Zeile und macht sie zur Aufgabe.
    func erinnere(_ d: Date) {
        var r = zeile()
        if art(r) == .punkt || art(r) == .text { ersetzeAnfang(r, art(r) == .text ? 0 : 2, OFFEN); r = zeile(r.location) }
        let von = r.location + 2, inh = NSRange(location: von, length: inhaltsEnde(r) - von), t = (string as NSString).substring(with: inh)
        let a = Zeitfinder.fest(d)
        if let (p, _) = Zeitfinder.finde(t) { ersetze(NSRange(location: von + p.location, length: p.length), a) }
        else { ersetze(NSRange(location: NSMaxRange(inh), length: 0), (t.isEmpty || t.hasSuffix(" ") ? "" : " ") + a) }
        if t.isEmpty { ersetze(NSRange(location: von, length: 0), " "); setSelectedRange(NSRange(location: von, length: 0)) }
        window?.makeFirstResponder(self)
    }
    func schriftschnitt(_ k: NSAttributedString.Key) {
        guard let ts = textStorage else { return }
        let w = selectedRange()
        if w.length == 0 { if typingAttributes[k] != nil { typingAttributes[k] = nil } else { typingAttributes[k] = true }
            typingAttributes[.font] = aus.font(typingAttributes[.rnFett] != nil, typingAttributes[.rnKursiv] != nil); return }
        var alle = true
        ts.enumerateAttribute(k, in: w) { v, _, _ in if v == nil { alle = false } }
        guard shouldChangeText(in: w, replacementString: nil) else { return }
        if alle { ts.removeAttribute(k, range: w) } else { ts.addAttribute(k, value: true, range: w) }
        didChangeText()
    }
    func fertigeEntfernen() {
        undoManager?.beginUndoGrouping()
        let weg = absaetze(string as NSString).filter { art($0) == .fertig }     // vorher bestimmen, der Text ändert sich gleich
        for r in weg.reversed() {
            let l = (string as NSString).length
            var x = r
            if NSMaxRange(x) > l { x.length = l - x.location }
            if NSMaxRange(x) == l, inhaltsEnde(x) == l, x.location > 0 { x = NSRange(location: x.location - 1, length: x.length + 1) }
            ersetze(x, "")
        }
        undoManager?.endUndoGrouping()
    }
    override func performKeyEquivalent(with e: NSEvent) -> Bool {
        guard window?.firstResponder === self, e.modifierFlags.intersection(.deviceIndependentFlagsMask).subtracting(.capsLock) == .command else { return super.performKeyEquivalent(with: e) }
        switch e.charactersIgnoringModifiers {
        case "b": schriftschnitt(.rnFett); case "i": schriftschnitt(.rnKursiv); case "l": umschalten(.offen)
        case "c": copy(nil); case "v": paste(nil); case "x": cut(nil); case "a": selectAll(nil)
        case "z": undoManager?.undo(); case "w": beiEscape?()
        default: return super.performKeyEquivalent(with: e)
        }
        return true
    }
    override func writeSelection(to pb: NSPasteboard, types: [NSPasteboard.PasteboardType]) -> Bool {
        pb.declareTypes([.string], owner: nil)
        return pb.setString((string as NSString).substring(with: selectedRange()).replacingOccurrences(of: "\t", with: " "), forType: .string)
    }

    // MARK: Zeichnen
    private func rechteck(_ r: NSRange) -> NSRect {
        guard let lm = layoutManager, let tc = textContainer else { return .zero }
        var b: NSRect
        if r.length == 0 { b = lm.extraLineFragmentRect }
        else { b = lm.boundingRect(forGlyphRange: lm.glyphRange(forCharacterRange: r, actualCharacterRange: nil), in: tc); b.origin.x = 0; b.size.width = tc.size.width }
        return b.offsetBy(dx: textContainerOrigin.x, dy: textContainerOrigin.y)
    }
    func kasten(_ r: NSRange) -> NSRect {
        let g = (aus.groesse * 1.08).rounded(), z = rechteck(r)
        return NSRect(x: z.minX, y: z.minY + ((zeilenhoehe - g) / 2).rounded(), width: g, height: g)
    }
    override func draw(_ dirty: NSRect) {
        super.draw(dirty)
        let s = string as NSString, jetzt = Date()
        for (i, r) in absaetze(s).enumerated() {
            let z = rechteck(r)
            if z.maxY < dirty.minY - 4 || z.minY > dirty.maxY + 4 { continue }
            if griff == i, ziel == nil {
                aus.leise.setFill()
                for a in 0..<3 { for b in 0..<2 { NSBezierPath(ovalIn: NSRect(x: 7 + CGFloat(b) * 4, y: z.minY + zeilenhoehe / 2 - 5 + CGFloat(a) * 4, width: 2, height: 2)).fill() } }
            }
            let a = r.length > 0 ? art(r) : .text
            if a == .text { continue }
            let k = kasten(r)
            if a == .punkt { aus.tinte.withAlphaComponent(0.75).setFill(); NSBezierPath(ovalIn: NSRect(x: k.minX + 4, y: k.midY - 2.5, width: 5, height: 5)).fill(); continue }
            let p = NSBezierPath(roundedRect: k.insetBy(dx: 0.75, dy: 0.75), xRadius: 4, yRadius: 4); p.lineWidth = 1.4
            if a == .fertig {
                aus.farbNS.setFill(); p.fill()
                let h = NSBezierPath(); h.lineWidth = 1.9; h.lineCapStyle = .round; h.lineJoinStyle = .round
                h.move(to: NSPoint(x: k.minX + k.width * 0.27, y: k.minY + k.height * 0.53)); h.line(to: NSPoint(x: k.minX + k.width * 0.44, y: k.minY + k.height * 0.70)); h.line(to: NSPoint(x: k.minX + k.width * 0.75, y: k.minY + k.height * 0.33))
                NSColor(white: 0.08, alpha: 1).setStroke(); h.stroke(); continue
            }
            aus.leise.setStroke(); p.stroke()
            var t: Date?, w = NSRange()
            textStorage?.enumerateAttribute(.rnTermin, in: r) { v, x, _ in if let d = v as? Date { t = d; w = x } }
            guard let t else { continue }
            let due = t <= jetzt, str = NSAttributedString(string: due ? "Fällig" : Zeitfinder.kurz(t), attributes: [.font: NSFont.systemFont(ofSize: 11, weight: due ? .semibold : .regular), .foregroundColor: due ? aus.akzent : aus.leise])
            _ = w
            // Nur zeigen, wenn in der ersten Zeile rechts Platz ist.
            if let lm = layoutManager {
                let benutzt = lm.lineFragmentUsedRect(forGlyphAt: lm.glyphIndexForCharacter(at: r.location), effectiveRange: nil).maxX + textContainerOrigin.x
                let b = str.size(), x = bounds.width - textContainerInset.width - b.width + 6
                if benutzt + 10 < x { str.draw(at: NSPoint(x: x, y: z.minY + (zeilenhoehe - b.height) / 2)) }
            }
        }
        if string.isEmpty {
            NSAttributedString(string: "Schreib los …", attributes: [.font: aus.font(false, false), .foregroundColor: aus.leise]).draw(at: NSPoint(x: textContainerOrigin.x + 1, y: textContainerOrigin.y + (zeilenhoehe - aus.groesse * 1.2) / 2))
        }
        if let y = ziel { aus.farbNS.setFill(); NSBezierPath(roundedRect: NSRect(x: 14, y: y - 1, width: bounds.width - 28, height: 2), xRadius: 1, yRadius: 1).fill() }
    }

    // MARK: Maus
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    private func treffer(_ p: NSPoint) -> (i: Int, r: NSRange, kasten: Bool, rand: Bool)? {
        for (i, r) in absaetze(string as NSString).enumerated() {
            let z = rechteck(r); guard p.y >= z.minY, p.y < z.maxY else { continue }
            let a = r.length > 0 ? art(r) : .text
            return (i, r, (a == .offen || a == .fertig) && kasten(r).insetBy(dx: -4, dy: -5).contains(p), p.x < textContainerOrigin.x - 3)
        }
        return nil
    }
    override func mouseMoved(with e: NSEvent) {
        let p = convert(e.locationInWindow, from: nil), t = treffer(p)
        let g = p.x < 60 ? t?.i : nil
        if g != griff { griff = g; needsDisplay = true }
        if t?.kasten == true { NSCursor.pointingHand.set() } else if t?.rand == true { NSCursor.openHand.set() } else { super.mouseMoved(with: e) }
    }
    override func mouseExited(with e: NSEvent) { super.mouseExited(with: e); if griff != nil { griff = nil; needsDisplay = true } }
    override func mouseDown(with e: NSEvent) {
        let p0 = convert(e.locationInWindow, from: nil)
        guard let t = treffer(p0), t.kasten || t.rand else { return super.mouseDown(with: e) }
        var zieht = false, platz = t.i
        let zs = absaetze(string as NSString)
        while let x = window?.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]) {
            let p = convert(x.locationInWindow, from: nil)
            if x.type == .leftMouseUp { break }
            if !zieht, abs(p.y - p0.y) < 4 { continue }
            zieht = true; NSCursor.closedHand.set()
            platz = zs.firstIndex { p.y < rechteck($0).midY } ?? zs.count
            ziel = platz < zs.count ? rechteck(zs[platz]).minY : rechteck(zs[zs.count - 1]).maxY
            needsDisplay = true
        }
        ziel = nil; needsDisplay = true
        if zieht { verschiebe(t.i, vor: platz) } else if t.kasten { abhaken(t.r) }
    }
    func abhaken(_ r: NSRange) {
        let w = selectedRange()
        ersetze(NSRange(location: r.location, length: 1), String(art(r) == .fertig ? OFFEN.prefix(1) : FERTIG.prefix(1)))
        setSelectedRange(w)
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .default)
    }
    func verschiebe(_ von: Int, vor: Int) {
        guard let ts = textStorage, vor != von, vor != von + 1 else { return }
        var teile = absaetze(ts.string as NSString).map { ts.attributedSubstring(from: NSRange(location: $0.location, length: inhaltsEnde($0) - $0.location)) }
        let x = teile.remove(at: von); teile.insert(x, at: vor > von ? vor - 1 : vor)
        let neu = NSMutableAttributedString()
        for (i, t) in teile.enumerated() { if i > 0 { neu.append(NSAttributedString(string: "\n")) }; neu.append(t) }
        let voll = NSRange(location: 0, length: ts.length)
        guard shouldChangeText(in: voll, replacementString: neu.string) else { return }
        ts.replaceCharacters(in: voll, with: neu); didChangeText()
    }
}

/// Hält das Schreibfeld genau so breit wie den sichtbaren Bereich.
final class Rolle: NSScrollView {
    override func tile() {
        super.tile()
        if let d = documentView, abs(d.frame.width - contentSize.width) > 0.5 { d.setFrameSize(NSSize(width: contentSize.width, height: max(d.frame.height, contentSize.height))) }
        if let t = documentView as? NotizText { t.minSize = NSSize(width: 0, height: contentSize.height) }
    }
}

/// SwiftUI-Hülle. Lädt neu, wenn die Notiz wechselt oder von außen geändert wurde.
struct EditorFeld: NSViewRepresentable {
    let id: String
    @ObservedObject var ablage: Ablage
    var dunkel: Bool
    var bereit: (NotizText) -> Void = { _ in }
    var escape: () -> Void = {}

    @MainActor final class Merker { var id = ""; var rev = -1; var aus: Aussehen? }
    func makeCoordinator() -> Merker { Merker() }
    func makeNSView(context: Context) -> NSScrollView {
        let t = NotizText.bauen(), sv = Rolle()
        sv.documentView = t; sv.drawsBackground = false; sv.hasVerticalScroller = true; sv.scrollerStyle = .overlay; sv.autohidesScrollers = true
        bereit(t); return sv
    }
    func updateNSView(_ sv: NSScrollView, context: Context) {
        guard let t = sv.documentView as? NotizText, let n = ablage[id] else { return }
        let m = context.coordinator, a = Aussehen(farbe: n.farbe, dunkel: dunkel, groesse: ablage.e.groesse, schrift: ablage.e.schrift, rechnen: ablage.e.rechnen)
        t.aus = a; t.beiEscape = escape
        t.beiAenderung = { [weak t, weak ablage, id] in guard let t else { return }; ablage?.aendere(id) { t.auslesen(&$0) } }
        let neu = m.id != id
        if neu || m.rev != n.rev { m.id = id; m.rev = n.rev; m.aus = a; t.laden(n); if neu { t.setSelectedRange(NSRange(location: n.text.utf16.count, length: 0)) } }
        else if m.aus != a { m.aus = a; t.stilen() }
    }
}
