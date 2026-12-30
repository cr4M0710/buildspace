// Randnotiz – Abgleich mit dem iPhone: Text über Apple Notizen, Aufgaben über Apple Erinnerungen.
import AppKit
import EventKit
import Combine

/// Spricht mit Apple Notizen. Läuft in einem eigenen Prozess, damit die Oberfläche nie stockt.
enum NotizenApp {
    static let ordner = "Randnotiz"
    struct Eintrag { var id: String, datum: Double, gesperrt: Bool }
    private static let skript = #"""
    function run(argv) {
      const a = JSON.parse(argv[0]), N = Application('com.apple.Notes'), acc = N.defaultAccount();
      let F = acc.folders.whose({name: a.ordner});
      if (!F.length) { acc.folders.push(N.Folder({name: a.ordner})); F = acc.folders.whose({name: a.ordner}); }
      const O = F[0];
      const z = n => ({id: n.id(), datum: n.modificationDate().getTime()});
      if (a.tu === 'liste') return JSON.stringify(O.notes().map(n => ({id: n.id(), datum: n.modificationDate().getTime(), gesperrt: n.passwordProtected()})));
      if (a.tu === 'neu') { const n = N.Note({body: a.html}); O.notes.push(n); return JSON.stringify(z(n)); }
      const n = N.notes.byId(a.id);
      if (a.tu === 'schreib') { n.body = a.html; return JSON.stringify(z(n)); }
      return JSON.stringify(Object.assign(z(n), {html: n.body()}));
    }
    """#
    static func ruf(_ a: [String: Any]) async throws -> Any {
        var a = a; a["ordner"] = ordner
        let arg = String(data: try JSONSerialization.data(withJSONObject: a), encoding: .utf8)!
        return try await withCheckedThrowingContinuation { k in
            DispatchQueue.global(qos: .utility).async {
                let p = Process(), aus = Pipe(), err = Pipe()
                p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript"); p.arguments = ["-l", "JavaScript", "-e", skript, arg]
                p.standardOutput = aus; p.standardError = err
                do {
                    try p.run()
                    let d = aus.fileHandleForReading.readDataToEndOfFile(), f = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                    p.waitUntilExit()
                    guard p.terminationStatus == 0 else { throw NSError(domain: "Notizen", code: Int(p.terminationStatus), userInfo: [NSLocalizedDescriptionKey: f.contains("-1743") ? "Erlaube Randnotiz unter Datenschutz & Sicherheit › Automation den Zugriff auf Notizen." : "Apple Notizen antwortet nicht."]) }
                    k.resume(returning: try JSONSerialization.jsonObject(with: d))
                } catch { k.resume(throwing: error) }
            }
        }
    }
    static func liste() async throws -> [Eintrag] { (try await ruf(["tu": "liste"]) as? [[String: Any]] ?? []).compactMap { x in (x["id"] as? String).map { Eintrag(id: $0, datum: (x["datum"] as? NSNumber)?.doubleValue ?? 0, gesperrt: x["gesperrt"] as? Bool ?? false) } } }
    static func lies(_ id: String) async throws -> (String, Double) { let x = try await ruf(["tu": "lies", "id": id]) as? [String: Any]; return (x?["html"] as? String ?? "", (x?["datum"] as? NSNumber)?.doubleValue ?? 0) }
    static func schreib(_ id: String?, _ html: String) async throws -> String { let x = try await ruf(id == nil ? ["tu": "neu", "html": html] : ["tu": "schreib", "id": id!, "html": html]) as? [String: Any]; guard let i = x?["id"] as? String else { throw NSError(domain: "Notizen", code: 1, userInfo: [NSLocalizedDescriptionKey: "Apple Notizen antwortet nicht."]) }; return i }
}

@MainActor final class Abgleich: ObservableObject {
    static var s: Abgleich!
    @Published var standNotizen = "Aus"
    @Published var standAufgaben = "Aus"
    @Published var arbeitet = false
    private let ablage: Ablage, lager = EKEventStore()
    private var takt: Timer?, abos = Set<AnyCancellable>(), nochmal = false, beobachter: NSObjectProtocol?, geplant: DispatchWorkItem?

    init(_ a: Ablage) {
        ablage = a
        a.geaendert.sink { [weak self] _ in self?.plane(10) }.store(in: &abos)
    }
    func einAus() {
        takt?.invalidate(); takt = nil
        guard ablage.e.abgleich else { standNotizen = "Aus"; standAufgaben = "Aus"; geplant?.cancel(); return }
        if beobachter == nil { beobachter = NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: lager, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.plane(2) } } }
        takt = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.los() } }
        los()
    }
    func plane(_ s: Double) {
        guard ablage.e.abgleich else { return }
        geplant?.cancel()
        let w = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.los() } }
        geplant = w; DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: w)
    }
    func los() {
        guard ablage.e.abgleich else { return }
        if arbeitet { nochmal = true; return }
        arbeitet = true
        Task { @MainActor in
            await aufgaben(); await notizen()
            arbeitet = false
            if nochmal { nochmal = false; plane(3) }
        }
    }
    private func jetzt() -> String { let f = DateFormatter(); f.dateFormat = "HH:mm"; return "Zuletzt um \(f.string(from: Date())) Uhr" }
    /// Was gerade getippt wird, bleibt zehn Sekunden lang unangetastet.
    private func ruhig(_ n: Notiz) -> Bool { Date().timeIntervalSince(n.geaendert) > 9.5 }

    // MARK: Aufgaben
    private func aufgaben() async {
        do { guard try await lager.requestFullAccessToReminders() else { standAufgaben = "Kein Zugriff auf Erinnerungen"; return } } catch { standAufgaben = "Kein Zugriff auf Erinnerungen"; return }
        do {
            for id in ablage.notizen.filter({ $0.geloescht == nil && $0.abgleich }).map(\.id) {
                guard let n = ablage[id], ruhig(n) else { nochmal = true; continue }
                try await aufgaben(n)
            }
            standAufgaben = jetzt()
        } catch { standAufgaben = "Fehler: \(error.localizedDescription)" }
    }
    private func aufgaben(_ n0: Notiz) async throws {
        var liste = n0.fern.liste.flatMap { lager.calendar(withIdentifier: $0) }
        let hatWas = n0.zeilen.contains { $0.istAufgabe && !$0.titel.isEmpty }
        if liste == nil {
            guard hatWas, let q = lager.defaultCalendarForNewReminders()?.source else { return }
            let l = EKCalendar(for: .reminder, eventStore: lager); l.title = n0.name; l.source = q; l.cgColor = farbton(n0.farbe).cgColor
            try lager.saveCalendar(l, commit: true); liste = l
            // Neue Liste: alte Verknüpfungen gelten nicht mehr. Hier geht dabei nichts verloren.
            ablage.aendere(n0.id, zeit: false, still: true) { $0.fern.liste = l.calendarIdentifier; $0.fern.aufgaben = [] }
        }
        guard let liste else { return }
        if liste.title != n0.name { liste.title = n0.name; try lager.saveCalendar(liste, commit: true) }
        let antwort: [EKReminder]? = await withCheckedContinuation { k in lager.fetchReminders(matching: lager.predicateForReminders(in: [liste])) { r in nonisolated(unsafe) let x = r; k.resume(returning: x) } }
        guard let da = antwort else { return }     // keine Antwort heißt nicht, dass alles gelöscht wurde
        let obj = Dictionary(da.map { ($0.calendarItemIdentifier, $0) }, uniquingKeysWith: { a, _ in a })
        let fern = da.map { FernAufgabe(fern: $0.calendarItemIdentifier, titel: ($0.title ?? "").trimmingCharacters(in: .whitespaces), fertig: $0.isCompleted, wann: $0.dueDateComponents.flatMap { Calendar.current.date(from: $0) }) }
        // Ab hier ohne Unterbrechung, damit nichts dazwischenkommt.
        guard let n = ablage[n0.id], n.text == n0.text else { nochmal = true; return }
        let basis = n.fern.aufgaben ?? []
        var plan = aufgabenZusammen(n.zeilen, basis: basis, fern: fern)
        func setze(_ r: EKReminder, _ titel: String, _ fertig: Bool, _ wann: Date?) {
            r.title = titel; r.isCompleted = fertig
            let alt = r.dueDateComponents.flatMap { Calendar.current.date(from: $0) }
            if alt.map({ abs($0.timeIntervalSince(wann ?? .distantPast)) >= 60 }) ?? (wann != nil) {
                r.dueDateComponents = wann.map { Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: $0) }
                for a in r.alarms ?? [] { r.removeAlarm(a) }
                if let w = wann { r.addAlarm(EKAlarm(absoluteDate: w)) }
            }
        }
        for x in plan.aendern { if let r = obj[x.fern] { setze(r, x.titel, x.fertig, x.wann); try lager.save(r, commit: false) } }
        for x in plan.loeschen { if let r = obj[x] { try lager.remove(r, commit: false) } }
        var neu: [String: EKReminder] = [:]
        for z in plan.anlegen { let r = EKReminder(eventStore: lager); r.calendar = liste; setze(r, z.titel, z.art == .fertig, z.termin?.wann); try lager.save(r, commit: false); neu[z.id ?? ""] = r }
        try lager.commit()
        var stand: [AufgabeStand] = []
        let proID = Dictionary(basis.map { ($0.id, $0.fern) }, uniquingKeysWith: { a, _ in a })
        for i in plan.zeilen.indices where plan.zeilen[i].istAufgabe {
            var z = plan.zeilen[i], f = neu[z.id ?? ""]?.calendarItemIdentifier ?? proID[z.id ?? ""]
            if let x = z.id, x.hasPrefix("neu:") { f = String(x.dropFirst(4)); z.id = UUID().uuidString; plan.zeilen[i] = z }
            if let f { stand.append(AufgabeStand(id: z.id!, fern: f, titel: z.titel, fertig: z.art == .fertig, wann: z.termin?.wann)) }
        }
        ablage.aendere(n.id, zeit: false, still: true) { if plan.zeilen != $0.zeilen { $0.setze(plan.zeilen); $0.geaendert = Date().addingTimeInterval(-10) }; $0.fern.aufgaben = stand }
    }

    // MARK: Text
    private func lokal(_ n: Notiz) -> [String] { [Schreib.sicher(n.name)] + n.zeilen.filter { !$0.istAufgabe }.map(Schreib.kodiert) }
    private func notizen() async {
        do {
            let da = try await NotizenApp.liste(), proID = Dictionary(da.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            for id in ablage.notizen.filter({ $0.geloescht == nil && $0.abgleich }).map(\.id) {
                guard let n = ablage[id], ruhig(n) else { nochmal = true; continue }
                try await text(n, proID)
            }
            // Auf dem iPhone neu angelegt
            let bekannt = Set(ablage.notizen.compactMap(\.fern.notiz) + ablage.e.aufIgnoriert)
            for x in da where !bekannt.contains(x.id) && !x.gesperrt {
                let (html, d) = try await NotizenApp.lies(x.id)
                guard let zs = Schreib.lies(html), let kopf = zs.first else { continue }
                var n = Notiz(name: kopf.inhalt.isEmpty ? "Vom iPhone" : String(kopf.inhalt.prefix(60)), farbe: ablage.notizen.count % FARBEN.count)
                n.setze(zs.count > 1 ? Array(zs.dropFirst()) : [Zeile(art: .text, inhalt: "")])
                n.fern.notiz = x.id; n.fern.datum = d; n.fern.basisFern = zs.map(Schreib.kodiert); n.fern.basisLokal = lokal(n)
                ablage.einfuegen(n)
            }
            standNotizen = jetzt()
        } catch { standNotizen = error.localizedDescription }
    }
    private func text(_ n0: Notiz, _ da: [String: NotizenApp.Eintrag]) async throws {
        if n0.fern.konflikt != nil { return }
        let l = lokal(n0), leer = !n0.zeilen.contains { !$0.istAufgabe && !$0.inhalt.isEmpty }
        guard let id = n0.fern.notiz, let e = da[id] else {
            // Noch nicht drüben. Wurde sie dort gelöscht, wird sie erst nach einer Änderung hier neu angelegt.
            if leer || (n0.fern.notiz != nil && l == n0.fern.basisLokal) { return }
            try await sende(n0, nil, l); return
        }
        if e.gesperrt { merke(n0.id, "In Apple Notizen gesperrt"); return }
        let lokalNeu = l != n0.fern.basisLokal
        var fernNeu = false, zs: [Zeile] = [], datum = e.datum
        if e.datum != n0.fern.datum {
            let (html, d) = try await NotizenApp.lies(id); datum = d
            guard let x = Schreib.lies(html) else { merke(n0.id, "Enthält Bilder, Tabellen oder Dateien"); return }
            zs = x; fernNeu = x.map(Schreib.kodiert) != n0.fern.basisFern
        } else if n0.fern.hinweis != nil { return }
        guard let n = ablage[n0.id], n.text == n0.text, n.name == n0.name else { nochmal = true; return }
        switch (lokalNeu, fernNeu) {
        case (true, false): try await sende(n, id, l)
        case (false, true): uebernimm(n.id, zs, datum)
        case (true, true): ablage.aendere(n.id, zeit: false, still: true) { $0.fern.konflikt = zs.map(Schreib.kodiert); $0.fern.datum = datum }
        default: if datum != n.fern.datum || n.fern.hinweis != nil { ablage.aendere(n.id, zeit: false, still: true) { $0.fern.datum = datum; $0.fern.hinweis = nil } }
        }
    }
    private func merke(_ id: String, _ t: String) { ablage.aendere(id, zeit: false, still: true) { $0.fern.hinweis = t } }
    private func sende(_ n: Notiz, _ id: String?, _ l: [String]) async throws {
        let neu = try await NotizenApp.schreib(id, Schreib.html(name: n.name, n.zeilen.filter { !$0.istAufgabe }))
        ablage.aendere(n.id, zeit: false, still: true) { $0.fern.notiz = neu }     // sofort merken, sonst entsteht bei einem Abbruch eine zweite
        let (html, d) = try await NotizenApp.lies(neu)
        ablage.aendere(n.id, zeit: false, still: true) { $0.fern.basisLokal = l; $0.fern.basisFern = Schreib.lies(html)?.map(Schreib.kodiert); $0.fern.datum = d; $0.fern.hinweis = nil }
    }
    private func uebernimm(_ id: String, _ zs: [Zeile], _ datum: Double) {
        ablage.aendere(id, zeit: false, still: true) { n in
            if let k = zs.first, !k.inhalt.isEmpty { n.name = String(k.inhalt.prefix(60)) }
            n.setze(textUebernehmen(Array(zs.dropFirst()), in: n.zeilen))
            n.fern.datum = datum; n.fern.hinweis = nil; n.fern.konflikt = nil
        }
        ablage.aendere(id, zeit: false, still: true) { $0.fern.basisFern = zs.map(Schreib.kodiert); $0.fern.basisLokal = lokal($0) }
    }
    /// 0 = Mac, 1 = iPhone, 2 = beide behalten
    func entscheide(_ id: String, _ w: Int) {
        guard let n = ablage[id], let k = n.fern.konflikt else { return }
        let zs = k.enumerated().compactMap { i, s in Schreib.lies(i == 0 ? "<div>\(s)</div>" : s.hasPrefix("<li>") ? "<div>x</div>\(s)" : "<div>x</div><div>\(s.isEmpty ? "<br>" : s)</div>")?.last }
        if w == 2 { let kopie = ablage.neu(name: n.name + " (Mac)"); ablage.aendere(kopie.id) { $0.setze(n.zeilen.filter { !$0.istAufgabe }) } }
        if w == 0 { ablage.aendere(id, still: true) { $0.fern.konflikt = nil; $0.fern.basisFern = k; $0.fern.basisLokal = nil } }
        else { uebernimm(id, zs, n.fern.datum ?? 0) }
        plane(1)
    }
}
