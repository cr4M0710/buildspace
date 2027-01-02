// Klassentresor – hält die geöffneten Daten im Speicher und schreibt sie nur verschlüsselt auf die Platte.
import AppKit
import SwiftUI
import CryptoKit

@MainActor final class Lager: ObservableObject {
    enum Zustand { case neu, gesperrt, offen }
    static var s: Lager!
    @Published var zustand = Zustand.neu; @Published var t = Tresor() { didSet { if zustand == .offen && t != oldValue { merken() } } }
    @Published var diskret = false; @Published var gespeichert = Date(); @Published var fehler = ""; @Published var hatTouch = false; @Published var fileVault: Bool?
    let ordner: URL; private var h: Huelle?, dek: SymmetricKey?, warte: DispatchWorkItem?, letzte = Date(), uhr: Timer?, schmutzig = false
    var datei: URL { ordner.appendingPathComponent("tresor.ktresor") }; var sicherungen: URL { ordner.appendingPathComponent("Sicherungen") }; private var touch: URL { ordner.appendingPathComponent("touchid.json") }
    let fm = FileManager.default

    init(ordner: URL) {
        self.ordner = ordner; try? fm.createDirectory(at: ordner.appendingPathComponent("Sicherungen"), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]); try? fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: ordner.path)
        if fm.fileExists(atPath: datei.path) { zustand = .gesperrt; do { h = try Self.lies(datei) } catch { fehler = error.localizedDescription } }; hatTouch = fm.fileExists(atPath: touch.path)
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .mouseMoved, .scrollWheel]) { [weak self] e in self?.letzte = Date(); return e }
        uhr = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.ruheprobe() } }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.sperren() } }
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.sperren() } }
        Task.detached { let v = Self.pruefeFileVault(); await MainActor.run { self.fileVault = v } }
    }
    nonisolated static func pruefeFileVault() -> Bool? { let p = Process(), r = Pipe(); p.executableURL = URL(fileURLWithPath: "/usr/bin/fdesetup"); p.arguments = ["status"]; p.standardOutput = r; p.standardError = Pipe(); guard (try? p.run()) != nil else { return nil }; let d = r.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit(); let t = String(decoding: d, as: UTF8.self); return t.contains("is On") ? true : t.contains("is Off") ? false : nil }
    static func lies(_ u: URL) throws -> Huelle { guard let d = try? Data(contentsOf: u), let h = try? JSONDecoder().decode(Huelle.self, from: d), h.app == "klassentresor-mac" else { throw Hinweis("Das ist keine lesbare Tresordatei.") }; guard h.v == 1 else { throw Hinweis("Diese Datei stammt aus einer neueren Version.") }; return h }
    private func ruheprobe() { if KI.s.arbeitet { letzte = Date() }; if zustand == .offen, Date().timeIntervalSince(letzte) > Double(t.minuten) * 60 { sperren() } }

    func anlegen(_ p: String) async throws -> String { guard h == nil, !fm.fileExists(atPath: datei.path) else { throw Hinweis("Hier gibt es schon einen Tresor.") }; let (a, k, n) = try await Task.detached { try Krypto.neu(passwort: p) }.value; h = a; dek = k; t = Tresor(); try schreiben(); return n }
    func los() { letzte = Date(); withAnimation(.spring(duration: 0.45)) { zustand = .offen } }
    func oeffnen(passwort p: String) async throws { guard let h else { throw Hinweis(fehler.isEmpty ? "Kein Tresor gefunden." : fehler) }; try entpacke(try await Task.detached { try Krypto.mitPasswort(h, p) }.value) }
    func oeffnen(notschluessel n: String, neu: String) async throws { guard var x = h else { throw Hinweis("Kein Tresor gefunden.") }; let y = x; let k = try await Task.detached { try Krypto.mitNotschluessel(y, n) }.value; try Krypto.passwortSetzen(&x, k, neu); try entpacke(k); h = x; try schreiben(); alteWeg() }
    func oeffnenTouch() async throws { let u = touch; guard let d = try? JSONDecoder().decode(TouchDatei.self, from: Data(contentsOf: u)), d.id == h?.id else { throw Hinweis("Touch ID ist für diesen Tresor nicht eingerichtet.") }
        do { let k = try await Task.detached { try Krypto.touchOeffnen(d) }.value; try entpacke(k) } catch let e as Hinweis { throw e } catch { throw Hinweis("Touch ID hat nicht geöffnet. Nimm dein Passwort.") } }
    private func entpacke(_ k: SymmetricKey) throws { guard let h, let d = try? Krypto.auf(h.inhalt, k, h.id, "inhalt"), let x = try? JSONDecoder().decode(Tresor.self, from: d) else { throw Hinweis("Der Inhalt ist beschädigt. Spiele eine Sicherung ein.") }; dek = k; t = x; tagessicherung() }
    func touchEinrichten() throws { guard let dek, let h else { return }; do { try JSONEncoder().encode(Krypto.touchAnlegen(dek, id: h.id)).write(to: touch, options: .atomic); try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: touch.path); hatTouch = true } catch { throw Hinweis("Touch ID ließ sich nicht einrichten. Dein Passwort funktioniert weiter.") } }
    func touchAus() { try? fm.removeItem(at: touch); hatTouch = false }
    func sperren() { guard zustand == .offen else { return }; NotificationCenter.default.post(name: .vorSperre, object: nil); guard sichern() else { return }; withAnimation(.spring(duration: 0.4)) { zustand = .gesperrt }; dek = nil; t = Tresor(); schmutzig = false }

    private func merken() { schmutzig = true; warte?.cancel(); let w = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { _ = self?.sichern() } }; warte = w; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: w) }
    @discardableResult func sichern() -> Bool { warte?.cancel(); guard schmutzig, dek != nil else { return true }; do { try schreiben(); schmutzig = false; fehler = ""; gespeichert = Date(); return true } catch { fehler = "Speichern fehlgeschlagen: \(error.localizedDescription)"; return false } }
    private func schreiben() throws { guard var x = h, let dek else { return }; x.inhalt = try Krypto.zu(JSONEncoder().encode(t), dek, x.id, "inhalt"); try JSONEncoder().encode(x).write(to: datei, options: .atomic); try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: datei.path); h = x }
    private func tagessicherung() { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; let z = sicherungen.appendingPathComponent("tresor-\(f.string(from: Date())).ktresor"); if !fm.fileExists(atPath: z.path) { try? fm.copyItem(at: datei, to: z) }; let a = sicherungsliste(); for u in a.dropLast(7) { try? fm.removeItem(at: u) } }
    func sicherungsliste() -> [URL] { ((try? fm.contentsOfDirectory(at: sicherungen, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == "ktresor" }.sorted { $0.lastPathComponent < $1.lastPathComponent } }
    /// Gelöschtes darf nicht in alten Sicherungen weiterleben.
    func alteWeg() { schmutzig = true; guard sichern() else { return }; for u in sicherungsliste() { try? fm.removeItem(at: u) }; tagessicherung() }
    func passwortAendern(alt: String, neu: String) async throws { guard let y = h, let dek else { return }; _ = try await Task.detached { try Krypto.mitPasswort(y, alt) }.value; var x = y; try Krypto.passwortSetzen(&x, dek, neu); x.inhalt = h?.inhalt ?? x.inhalt; h = x; try schreiben(); alteWeg() }
    func exportieren(_ u: URL) throws { sichern(); try Data(contentsOf: datei).write(to: u, options: .atomic) }
    func einspielen(_ u: URL) throws { let n = try Self.lies(u); let d = try Data(contentsOf: u); if fm.fileExists(atPath: datei.path) { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd-HHmmss"; try fm.copyItem(at: datei, to: ordner.appendingPathComponent("ersetzt-\(f.string(from: Date())).ktresor")) }; try d.write(to: datei, options: .atomic); try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: datei.path); if n.id != h?.id { touchAus() }; h = n; fehler = ""; zustand = .gesperrt }

    func klasse(_ id: String) -> Klasse? { t.klassen.first { $0.id == id } }
    func aendere(_ id: String, _ f: (inout Klasse) -> Void) { guard let i = t.klassen.firstIndex(where: { $0.id == id }) else { return }; var k = t.klassen[i]; f(&k); t.klassen[i] = k }
    func name(_ s: Schueler) -> String { diskret ? s.deckname : s.name }; func rufname(_ s: Schueler) -> String { diskret ? s.deckname : s.schoen }
}
extension Notification.Name { static let vorSperre = Notification.Name("klassentresor-vor-sperre") }
