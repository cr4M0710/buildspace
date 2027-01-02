// Klassentresor – lokale KI über Ollama. Feste Adresse 127.0.0.1, keine Cloud-Modelle, keine Namen, keine Noten.
import Foundation
import SwiftUI

struct Modell: Identifiable, Equatable { let name: String; let bytes: Int64; var id: String { name }; var groesse: String { Noten.zahl(Double(bytes) / 1e9, 1) + " GB" } }
struct Vorschlag { let modell: String; let gb: Double; let warum: String }

enum Maske {
    /// Ersetzt alle Namen der Klasse durch Kürzel wie S07 (auch „Emils“).
    static func verdecke(_ t: String, _ alle: [Schueler]) -> String {
        var paare: [(String, String)] = []
        for s in alle { var n = Set([s.vor, s.nach, s.schoen, s.name]); for x in [s.vor, s.nach] { for w in x.split(whereSeparator: { " -".contains($0) }) where w.count > 2 && !["von", "van", "der", "den", "del", "dos", "zur", "zum"].contains(w.lowercased()) { n.insert(String(w)) } }; for x in n where x.count > 1 { paare.append((x, s.kuerzel)) } }
        paare.sort { $0.0.count > $1.0.count }; var r = t
        for (n, k) in paare { if let re = try? NSRegularExpression(pattern: "(?<![\\p{L}\\p{N}])" + NSRegularExpression.escapedPattern(for: n) + "(?:['’]?(s))?(?![\\p{L}\\p{N}])", options: .caseInsensitive) { r = re.stringByReplacingMatches(in: r, range: NSRange(r.startIndex..., in: r), withTemplate: k + "$1") } }
        return r
    }
    static func zeige(_ t: String, _ alle: [Schueler]) -> String { var r = t; for s in alle { if let re = try? NSRegularExpression(pattern: "(?<![\\p{L}\\p{N}])" + s.kuerzel + "(s)?(?![\\p{L}\\p{N}])") { r = re.stringByReplacingMatches(in: r, range: NSRange(r.startIndex..., in: r), withTemplate: NSRegularExpression.escapedTemplate(for: s.vor) + "$1") } }; return r }
    static func nenntNote(_ t: String) -> Bool { t.range(of: "\\b(Note|Zensur)\\s*(?:von\\s*|:\\s*)?[1-6]\\b|\\b(sehr gut|gut|befriedigend|ausreichend|mangelhaft|ungenügend)\\s*\\([1-6]\\)", options: [.regularExpression, .caseInsensitive]) != nil }
}

enum Auftrag: String, CaseIterable, Identifiable { case rueckmeldung, glaetten, horizont
    var id: String { rawValue }
    var name: String { ["rueckmeldung": "Rückmeldung", "glaetten": "Text glätten", "horizont": "Erwartungshorizont"][rawValue]! }
    var symbol: String { ["rueckmeldung": "text.bubble", "glaetten": "wand.and.stars", "horizont": "checklist"][rawValue]! }
    var hilfe: String { ["rueckmeldung": "Aus deinen Stichpunkten wird ein kurzer, freundlicher Text.", "glaetten": "Macht aus einer schnellen Notiz eine sachliche Bemerkung.", "horizont": "Entwirft zu einer Aufgabe erwartete Lösungsschritte. Bitte immer nachrechnen."][rawValue]! }
    var platz: String { ["rueckmeldung": "Zum Beispiel: rechnet sicher mit Prozentwerten, Grundwert noch unsicher, zeigt Rechenwege sauber", "glaetten": "Zum Beispiel: arbeitet gut mit, redet aber oft rein, Hausaufgaben 3x nicht da", "horizont": "Füge hier die Aufgabe ein"][rawValue]! }
    func anweisung(_ form: Form, _ kuerzel: String?) -> String {
        let fest = "Du hilfst einer Lehrkraft in Deutschland beim Formulieren. Antworte auf Deutsch und gib nur den fertigen Text aus, ohne Einleitung, Überschrift oder Markdown. Erfinde nichts dazu. Nenne niemals eine Note, Punktzahl oder Notenstufe und schlage keine vor."
        switch self {
        case .rueckmeldung: return fest + " Schreibe eine freundliche, ehrliche Rückmeldung zum Unterricht in 3 bis 4 kurzen Sätzen. Zuerst das Gelungene, dann woran weiter gearbeitet wird, zum Schluss ein kleiner nächster Schritt dazu. Benutze nur, was in den Stichpunkten steht. Erkläre keine Fachwörter und lobe nichts, was nicht dasteht. Benutze einfache Wörter. " + form.regel(kuerzel)
        case .glaetten: return fest + " Formuliere die Notiz als sachliche, wertschätzende Bemerkung in 1 bis 3 Sätzen. Beschreibe beobachtbares Verhalten, keine Vermutungen über Ursachen und keine Urteile über die Person. Jeder Stichpunkt kommt genau einmal vor, nichts kommt dazu. " + form.regel(kuerzel)
        case .horizont: return "Du hilfst einer Lehrkraft in Deutschland. Antworte auf Deutsch ohne Markdown. Schreibe zu der Aufgabe einen Erwartungshorizont als nummerierte Liste kurzer Lösungsschritte mit Rechnung und Zahlen. Die letzte Zeile der Liste beginnt mit „Ergebnis:“ und nennt das ausgerechnete Ergebnis mit Einheit. Nenne danach zwei typische Fehler. Vergib keine Noten."
        }
    }
}
extension Auftrag { /// Ein kurzes Vorbild hält auch kleine Modelle bei der Sache.
    func vorbild(_ f: Form, _ k: String?) -> (String, String)? { let n = k ?? "", du = f == .du, er = f == .er ? "er" : "sie", ihr = f == .er ? "ihm" : "ihr"
        switch self {
        case .rueckmeldung: let e = "Gelungen: Terme vereinfachen\nNoch üben: Klammern auflösen\narbeitet konzentriert"; return (e, du ? "\(n), du vereinfachst Terme sicher und arbeitest konzentriert. Beim Auflösen von Klammern passieren dir noch Fehler. Schreibe beim nächsten Mal jeden Zwischenschritt auf. Dann findest du Fehler leichter." : "\(n) vereinfacht Terme sicher und arbeitet konzentriert. Beim Auflösen von Klammern passieren \(ihr) noch Fehler. Als Nächstes schreibt \(er) jeden Zwischenschritt auf, um Fehler leichter zu finden.")
        case .glaetten: return ("hilft anderen gern, quatscht oft dazwischen, material 2x vergessen", du ? "\(n), du hilfst anderen gern. Im Unterricht sprichst du häufig dazwischen. Dein Material hast du zweimal vergessen." : "\(n) hilft anderen gern. Im Unterricht spricht \(er) häufig dazwischen. Das Material fehlte zweimal.")
        case .horizont: return nil } } }
enum Form: String, CaseIterable, Identifiable { case du, sie, er; var id: String { rawValue }; var name: String { ["du": "Du-Form", "sie": "sie", "er": "er"][rawValue]! }
    func regel(_ k: String?) -> String { switch self { case .du: return "Sprich die Person mit „du“ an." + (k.map { " Beginne mit „\($0),“. \($0) ist ein Platzhalter für den Namen, schreibe ihn genau so." } ?? ""); default: return "Schreibe über die Person in der dritten Person mit „\(rawValue)“." + (k.map { " Nenne sie im ersten Satz „\($0)“. \($0) ist ein Platzhalter für den Namen, schreibe ihn genau so." } ?? "") } } }

private final class KeineUmleitung: NSObject, URLSessionTaskDelegate { func urlSession(_ s: URLSession, task: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) } }

@MainActor final class KI: ObservableObject {
    static let s = KI()
    enum Lage: Equatable { case sucht, fehlt, bereit }
    @Published var lage = Lage.sucht; @Published var modelle: [Modell] = []; @Published var verborgen = 0; @Published var version = ""
    @Published var laedt: String?; @Published var anteil = 0.0; @Published var meldung = ""; @Published var cloudAus = false; @Published var arbeitet = false
    private var ladeAufgabe: Task<Void, Never>?
    nonisolated static let basis = URL(string: "http://127.0.0.1:11434")!
    nonisolated static let netz: URLSession = { let c = URLSessionConfiguration.ephemeral; c.connectionProxyDictionary = [:]; c.urlCache = nil; c.timeoutIntervalForRequest = 300; c.timeoutIntervalForResource = 7200; return URLSession(configuration: c, delegate: KeineUmleitung(), delegateQueue: nil) }()

    nonisolated static var ramGB: Int { Int((Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824).rounded()) }
    nonisolated static func empfehlung(_ gb: Int) -> Vorschlag {
        switch gb {
        case ..<12: return Vorschlag(modell: "qwen3.5:2b", gb: 2.7, warum: "klein und sparsam, damit andere Programme weiterlaufen")
        case ..<20: return Vorschlag(modell: "qwen3.5:4b", gb: 4, warum: "gute Texte und genug Platz für andere Programme")
        case ..<30: return Vorschlag(modell: "gemma4:12b", gb: 7.7, warum: "deutlich bessere deutsche Texte")
        default: return Vorschlag(modell: "gemma4:26b", gb: 18, warum: "die besten Texte, die auf deinem Mac flüssig laufen")
        }
    }
    static func istLokal(_ m: [String: Any]) -> Bool { let n = (m["name"] as? String ?? "").lowercased(); return (m["remote_host"] as? String ?? "").isEmpty && (m["remote_model"] as? String ?? "").isEmpty && !n.hasSuffix(":cloud") && !n.hasSuffix("-cloud") && (m["size"] as? NSNumber)?.int64Value ?? 0 > 10_000_000 }

    nonisolated private static func hole(_ p: String) async throws -> [String: Any] { var r = URLRequest(url: basis.appendingPathComponent(p)); r.timeoutInterval = 4; let (d, a) = try await netz.data(for: r); guard (a as? HTTPURLResponse)?.statusCode == 200, let j = try JSONSerialization.jsonObject(with: d) as? [String: Any] else { throw Hinweis("Ollama antwortet nicht richtig.") }; return j }
    nonisolated private static func sende(_ p: String, _ b: [String: Any]) throws -> URLRequest { var r = URLRequest(url: basis.appendingPathComponent(p)); r.httpMethod = "POST"; r.setValue("application/json", forHTTPHeaderField: "Content-Type"); r.httpBody = try JSONSerialization.data(withJSONObject: b); return r }
    func pruefe() async {
        cloudAus = Self.cloudIstAus()
        do { let v = try await Self.hole("api/version"); version = v["version"] as? String ?? ""; let a = try await Self.hole("api/tags")["models"] as? [[String: Any]] ?? []
            modelle = a.filter(Self.istLokal).map { Modell(name: $0["name"] as? String ?? "", bytes: ($0["size"] as? NSNumber)?.int64Value ?? 0) }.sorted { $0.bytes > $1.bytes }; verborgen = a.count - modelle.count; lage = .bereit
        } catch { lage = .fehlt; modelle = [] }
    }
    /// Gewähltes Modell, sonst das empfohlene, sonst das größte, das in den Speicher passt.
    func aktiv(_ wunsch: String) -> String? { if modelle.contains(where: { $0.name == wunsch }) { return wunsch }; let e = Self.empfehlung(Self.ramGB).modell; if let m = modelle.first(where: { $0.name == e }) { return m.name }; return (modelle.first { Double($0.bytes) < Double(Self.ramGB) * 0.6e9 } ?? modelle.last)?.name }

    func lade(_ m: String) {
        guard laedt == nil else { return }; laedt = m; anteil = 0; meldung = "Startet …"
        ladeAufgabe = Task { do {
            let (z, a) = try await Self.netz.bytes(for: Self.sende("api/pull", ["model": m, "stream": true])); guard (a as? HTTPURLResponse)?.statusCode == 200 else { throw Hinweis("Ollama konnte das Modell nicht laden.") }
            for try await l in z.lines { guard let j = try? JSONSerialization.jsonObject(with: Data(l.utf8)) as? [String: Any] else { continue }; if let e = j["error"] as? String { throw Hinweis(e) }
                if let g = (j["total"] as? NSNumber)?.doubleValue, g > 50_000_000, let c = (j["completed"] as? NSNumber)?.doubleValue { let n = c / g; if abs(n - anteil) > 0.004 { anteil = n; meldung = "\(Noten.zahl(c / 1e9, 1)) von \(Noten.zahl(g / 1e9, 1)) GB" } } }
            meldung = "" } catch { meldung = Task.isCancelled ? "" : error.localizedDescription }; laedt = nil; await pruefe() }
    }
    func ladenStoppen() { ladeAufgabe?.cancel() }

    nonisolated static func schreibe(modell: String, system: String, text: String, vorbild: (String, String)? = nil, jedes: @escaping @MainActor (String) -> Void) async throws -> String {
        let b: [String: Any] = ["model": modell, "stream": true, "think": false, "keep_alive": "5m", "options": ["temperature": 0.2, "num_ctx": 4096, "num_predict": 900], "messages": [["role": "system", "content": system]] + (vorbild.map { [["role": "user", "content": $0.0], ["role": "assistant", "content": $0.1]] } ?? []) + [["role": "user", "content": text]]]
        let (z, a) = try await netz.bytes(for: sende("api/chat", b)); var r = ""
        guard (a as? HTTPURLResponse)?.statusCode == 200 else { var t = ""; for try await l in z.lines { t += l }; let e = (try? JSONSerialization.jsonObject(with: Data(t.utf8)) as? [String: Any])?["error"] as? String ?? "unbekannt"; throw Hinweis(e.contains("requires") && e.contains("available") ? "Für dieses Modell ist gerade zu wenig Arbeitsspeicher frei. Schließe andere Programme oder wähle in den Einstellungen ein kleineres Modell." : "Ollama meldet einen Fehler: " + e) }
        for try await l in z.lines { try Task.checkCancellation(); guard let j = try? JSONSerialization.jsonObject(with: Data(l.utf8)) as? [String: Any] else { continue }; if let e = j["error"] as? String { throw Hinweis(e) }; if let c = (j["message"] as? [String: Any])?["content"] as? String, !c.isEmpty { r += c; let s = r; await jedes(s) } }
        r = r.replacingOccurrences(of: "(?s)<think>.*?</think>", with: "", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines); guard !r.isEmpty else { throw Hinweis("Das Modell hat nichts geschrieben. Versuch es noch einmal.") }; return r
    }

    nonisolated static var serverDatei: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".ollama/server.json") }
    nonisolated static func cloudIstAus() -> Bool { ((try? JSONSerialization.jsonObject(with: Data(contentsOf: serverDatei))) as? [String: Any])?["disable_ollama_cloud"] as? Bool == true }
    func cloudAbschalten() {
        var j: [String: Any] = [:]; if let d = try? Data(contentsOf: Self.serverDatei) { guard let a = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { meldung = "Die Ollama-Einstellungen sind nicht lesbar. Bitte in Ollama selbst abschalten."; return }; j = a }
        j["disable_ollama_cloud"] = true
        do { try FileManager.default.createDirectory(at: Self.serverDatei.deletingLastPathComponent(), withIntermediateDirectories: true); try JSONSerialization.data(withJSONObject: j, options: .prettyPrinted).write(to: Self.serverDatei, options: .atomic); cloudAus = true; meldung = "Abgeschaltet. Starte Ollama einmal neu, damit es gilt." } catch { meldung = "Das hat nicht geklappt. Bitte in den Ollama-Einstellungen abschalten." }
    }
}
