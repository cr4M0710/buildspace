// Klassentresor – Anlegen, Wiederherstellungsschlüssel und Sperrbildschirm.
import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct Sperre: View { @EnvironmentObject var l: Lager
    @State var notschluessel: String?; @State private var pw = ""; @State private var pw2 = ""; @State private var dreh = 18.0; @State private var vergessen = false; @State private var code = ""; @State private var notiert = false; @State private var touchFehler = ""
    var body: some View { HStack(spacing: 0) {
        ZStack { LinearGradient(colors: [Color(hex: 0x2F66C4), Color(hex: 0x1D428A), Color(hex: 0x10244F)], startPoint: .topLeading, endPoint: .bottomTrailing); VStack(spacing: 34) { Tresortuer(drehung: dreh, g: 270); VStack(spacing: 6) { Text("Klassentresor").font(F.titel(34)).foregroundStyle(.white); Text("Noten und Rückmeldungen,\nnur auf diesem Mac.").font(.system(size: 15)).foregroundStyle(Color(hex: 0xD5E3FB)).multilineTextAlignment(.center) } } }.frame(maxWidth: .infinity, maxHeight: .infinity)
        ScrollView { VStack(alignment: .leading, spacing: 18) { if notschluessel != nil { schluessel } else if l.zustand == .neu { anlegen } else if vergessen { retten } else { oeffnen } }.frame(width: 360, alignment: .leading).padding(44).frame(minHeight: 700) }.scrollIndicators(.never).frame(width: 448).background(F.karte)
    }.task(id: l.zustand) { if l.zustand == .gesperrt && l.hatTouch && Krypto.touchMoeglich && NSApp.isActive { await touch() } } }
    private func aufdrehen() { withAnimation(ruhig ? nil : .spring(duration: 0.5)) { dreh += 120 } }
    private func kopf(_ t: String, _ u: String) -> some View { VStack(alignment: .leading, spacing: 6) { Text(t).font(F.titel(26)).foregroundStyle(F.tinte); Text(u).font(.system(size: 14)).foregroundStyle(F.leise).lineSpacing(2).fixedSize(horizontal: false, vertical: true) } }
    @ViewBuilder private var anlegen: some View {
        kopf("Tresor anlegen", "Dein Passwort verschlüsselt alle Einträge. Niemand kann es zurücksetzen. Gut sind vier zufällige Wörter.")
        Beschriftet(t: "Passwort, mindestens 12 Zeichen") { SecureField("", text: $pw).feld() }; Beschriftet(t: "Passwort wiederholen") { SecureField("", text: $pw2).feld() }
        LadeKnopf(titel: "Tresor anlegen", breit: true, gesperrt: pw.count < 12 ? "Das Passwort braucht mindestens 12 Zeichen." : pw != pw2 ? "Die beiden Passwörter sind verschieden." : nil) { let n = try await l.anlegen(pw); aufdrehen(); pw = ""; pw2 = ""; notschluessel = n }
        Divider(); Button("Sicherung einspielen …") { einspielen() }.buttonStyle(Neben(breit: true)); if !l.fehler.isEmpty { Text(l.fehler).font(.system(size: 12.5)).foregroundStyle(F.rot) }
    }
    @ViewBuilder private var schluessel: some View {
        kopf("Dein Wiederherstellungsschlüssel", "Er öffnet den Tresor, wenn du das Passwort vergisst. Schreib ihn auf und bewahre ihn getrennt vom Mac auf. Er wird nur jetzt gezeigt.")
        let t = (notschluessel ?? "").split(separator: "-").map(String.init)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) { ForEach(Array(t.enumerated()), id: \.offset) { x in Text(x.element).font(.system(size: 17, weight: .semibold, design: .monospaced)).foregroundStyle(F.tinte).frame(maxWidth: .infinity).frame(height: 44).background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(F.flach)) } }.accessibilityElement().accessibilityLabel(notschluessel ?? "")
        Toggle("Ich habe ihn aufgeschrieben", isOn: $notiert).toggleStyle(.checkbox).font(.system(size: 14)).foregroundStyle(F.tinte)
        if Krypto.touchMoeglich && !l.hatTouch { Button { do { try l.touchEinrichten() } catch { touchFehler = error.localizedDescription } } label: { Label("Touch ID einrichten", systemImage: "touchid") }.buttonStyle(Neben(breit: true)) } else if l.hatTouch { Label("Touch ID ist eingerichtet", systemImage: "checkmark.circle.fill").font(.system(size: 13.5)).foregroundStyle(F.gruen) }
        if !touchFehler.isEmpty { Text(touchFehler).font(.system(size: 12.5)).foregroundStyle(F.rot) }
        LadeKnopf(titel: "Mit Beispielklasse ausprobieren", breit: true, gesperrt: notiert ? nil : "Schreib zuerst den Schlüssel auf.") { l.los(); l.t.klassen = [Beispiel.klasse()]; notschluessel = nil }
        LadeKnopfLeise(titel: "Leer starten", gesperrt: !notiert) { l.los(); l.t.minuten = 5; notschluessel = nil }
    }
    @ViewBuilder private var oeffnen: some View {
        kopf("Tresor ist gesperrt", "Öffne ihn mit deinem Passwort" + (l.hatTouch ? " oder Touch ID." : "."))
        if !l.fehler.isEmpty { Text(l.fehler).font(.system(size: 13)).foregroundStyle(F.rot).fixedSize(horizontal: false, vertical: true) }
        if l.hatTouch && Krypto.touchMoeglich { Button { Task { await touch() } } label: { Label("Mit Touch ID öffnen", systemImage: "touchid") }.buttonStyle(Neben(breit: true)); if !touchFehler.isEmpty { Text(touchFehler).font(.system(size: 12.5)).foregroundStyle(F.leise) } }
        Beschriftet(t: "Passwort") { SecureField("", text: $pw).feld().onSubmit { Task { try? await auf() } } }
        LadeKnopf(titel: "Öffnen", breit: true) { try await auf() }.keyboardShortcut(.defaultAction)
        HStack { Button("Passwort vergessen?") { vergessen = true; pw = "" }; Spacer(); Button("Sicherung einspielen …") { einspielen() } }.buttonStyle(.plain).font(.system(size: 13, weight: .medium)).foregroundStyle(F.blau)
    }
    @ViewBuilder private var retten: some View {
        kopf("Mit Schlüssel öffnen", "Gib deinen Wiederherstellungsschlüssel ein und leg ein neues Passwort fest.")
        Beschriftet(t: "Wiederherstellungsschlüssel") { TextField("XXXX-XXXX-…", text: $code).feld() }; Beschriftet(t: "Neues Passwort, mindestens 12 Zeichen") { SecureField("", text: $pw).feld() }
        LadeKnopf(titel: "Öffnen und Passwort ändern", breit: true, gesperrt: pw.count < 12 ? "Das neue Passwort braucht mindestens 12 Zeichen." : nil) { try await l.oeffnen(notschluessel: code, neu: pw); aufdrehen(); code = ""; pw = ""; vergessen = false; try? await Task.sleep(nanoseconds: 420_000_000); l.los() }
        Button("Zurück") { vergessen = false }.buttonStyle(Neben(breit: true))
    }
    private func auf() async throws { let p = pw; try await l.oeffnen(passwort: p); pw = ""; aufdrehen(); try? await Task.sleep(nanoseconds: 420_000_000); l.los() }
    private func touch() async { touchFehler = ""; do { try await l.oeffnenTouch(); aufdrehen(); try? await Task.sleep(nanoseconds: 420_000_000); l.los() } catch { touchFehler = error.localizedDescription } }
    private func einspielen() { let p = NSOpenPanel(); p.allowedContentTypes = [UTType(filenameExtension: "ktresor") ?? .data]; p.message = "Wähle eine Tresordatei. Der jetzige Stand wird vorher beiseitegelegt."; if p.runModal() == .OK, let u = p.url { do { try l.einspielen(u) } catch { l.fehler = error.localizedDescription } } }
}
struct LadeKnopfLeise: View { let titel: String; let gesperrt: Bool; let tun: () -> Void; var body: some View { Button(titel) { tun() }.buttonStyle(Neben(breit: true)).disabled(gesperrt) } }
