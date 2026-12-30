// Randnotiz – Fenster mit Suche, Archiv, Papierkorb und Einstellungen.
import AppKit
import SwiftUI
import ServiceManagement
import Carbon.HIToolbox

enum Bereich: String, CaseIterable, Identifiable {
    case suche = "Suche", archiv = "Archiv", papierkorb = "Papierkorb", allgemein = "Allgemein", aussehen = "Aussehen", abgleich = "iPhone-Abgleich", diktat = "Diktat", tasten = "Kurzbefehle", schutz = "Datenschutz", hilfe = "Hilfe"
    var id: String { rawValue }
    var symbol: String { ["Suche": "magnifyingglass", "Archiv": "archivebox", "Papierkorb": "trash", "Allgemein": "gearshape", "Aussehen": "paintpalette", "iPhone-Abgleich": "iphone", "Diktat": "mic", "Kurzbefehle": "keyboard", "Datenschutz": "lock", "Hilfe": "questionmark.circle"][rawValue]! }
}

@MainActor final class Fenster: NSObject, ObservableObject, NSWindowDelegate {
    static let s = Fenster()
    @Published var bereich: Bereich? = .suche
    @Published var wahl: String?
    private(set) var win: NSWindow?
    func zeigen(_ b: Bereich?) {
        if let b { bereich = b }
        Rand.s.schliessen(sofort: true)
        if win == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 600), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            w.title = "Randnotiz"; w.titlebarAppearsTransparent = true; w.isReleasedWhenClosed = false; w.delegate = self
            w.contentMinSize = NSSize(width: 780, height: 500)
            w.contentView = NSHostingView(rootView: FensterAnsicht(f: self, ablage: Ablage.s, rand: Rand.s, abgleich: Abgleich.s))
            w.center(); w.setFrameAutosaveName("Randnotiz"); win = w
        }
        thema()
        NSApp.setActivationPolicy(.regular)
        win?.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
    }
    func thema() { win?.appearance = [nil, NSAppearance(named: .aqua), NSAppearance(named: .darkAqua)][min(max(Ablage.s.e.thema, 0), 2)]; win?.sharingType = Ablage.s.e.verstecktBeiAufnahme ? .none : .readOnly }
    func windowWillClose(_ n: Notification) { NSApp.setActivationPolicy(.accessory) }
}

struct FensterAnsicht: View {
    @ObservedObject var f: Fenster
    @ObservedObject var ablage: Ablage
    @ObservedObject var rand: Rand
    @ObservedObject var abgleich: Abgleich
    @State private var frage = ""
    @FocusState private var suchFokus: Bool

    var body: some View {
        NavigationSplitView {
            List(selection: $f.bereich) {
                Section("Notizen") { eintraege([.suche, .archiv, .papierkorb]) }
                Section("Einstellungen") { eintraege([.allgemein, .aussehen, .abgleich, .diktat, .tasten, .schutz, .hilfe]) }
            }.listStyle(.sidebar).navigationSplitViewColumnWidth(min: 190, ideal: 200, max: 240)
            .safeAreaInset(edge: .bottom) { Button { NSApp.terminate(nil) } label: { Label("Randnotiz beenden", systemImage: "power").frame(maxWidth: .infinity, alignment: .leading) }.buttonStyle(.plain).foregroundStyle(.secondary).padding(14) }
        } detail: {
            switch f.bereich ?? .suche {
            case .suche: notizen("Suche", "Findet aktive und archivierte Notizen.", ablage.notizen.filter { $0.geloescht == nil })
            case .archiv: notizen("Archiv", "Abgelegte Notizen. Sie haben keinen Reiter am Rand.", ablage.notizen.filter { $0.archiviert && $0.geloescht == nil })
            case .papierkorb: notizen("Papierkorb", "Wird nach 30 Tagen von selbst geleert.", ablage.notizen.filter { $0.geloescht != nil })
            case .allgemein: allgemein
            case .aussehen: aussehen
            case .abgleich: iphone
            case .diktat: diktat
            case .tasten: kurzbefehle
            case .schutz: schutz
            case .hilfe: hilfe
            }
        }.tint(Color(1)).onChange(of: ablage.e.thema) { _, _ in f.thema() }.onChange(of: ablage.e.verstecktBeiAufnahme) { _, _ in f.thema() }
    }
    private func eintraege(_ l: [Bereich]) -> some View { ForEach(l) { Label($0.rawValue, systemImage: $0.symbol).tag($0) } }
    private func kopf(_ t: String, _ u: String) -> some View { VStack(alignment: .leading, spacing: 3) { Text(t).font(.system(size: 22, weight: .bold)); Text(u).foregroundStyle(.secondary) } }

    // MARK: Listen
    private func notizen(_ t: String, _ u: String, _ alle: [Notiz]) -> some View {
        let worte = frage.split(separator: " ").map(String.init)
        let l = alle.filter { n in worte.allSatisfy { w in (n.name + "\n" + n.text).range(of: w, options: [.caseInsensitive, .diacriticInsensitive]) != nil } }
        let n = f.wahl.flatMap { id in l.first { $0.id == id } }
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                kopf(t, u).padding(.horizontal, 16)
                HStack { Image(systemName: "magnifyingglass").foregroundStyle(.secondary); TextField("Notizen durchsuchen", text: $frage).textFieldStyle(.plain).focused($suchFokus)
                    if !frage.isEmpty { Button { frage = "" } label: { Image(systemName: "xmark.circle.fill") }.buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel("Suche leeren") } }
                    .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.06))).padding(.horizontal, 16)
                List(selection: $f.wahl) {
                    ForEach(l) { n in zeile(n).tag(n.id) }
                        .onMove(perform: f.bereich == .suche && frage.isEmpty ? { von, nach in if let v = von.first { ablage.verschiebe(l[v].id, vor: nach < l.count ? l[nach].id : nil) } } : nil)
                }.listStyle(.inset).scrollContentBackground(.hidden)
                .overlay { if l.isEmpty { Text(frage.isEmpty ? "Hier ist nichts." : "Nichts gefunden.").foregroundStyle(.secondary) } }
                if f.bereich == .suche { Text("Ziehen ändert die Reihenfolge der Reiter.").font(.caption).foregroundStyle(.secondary).padding(.horizontal, 16).padding(.bottom, 10) }
            }.frame(width: 290)
            Divider()
            if let n { vorschau(n) } else { Text("Wähle links eine Notiz.").foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity) }
        }.padding(.top, 8).onAppear { suchFokus = true }.id(f.bereich)
    }
    private func zeile(_ n: Notiz) -> some View {
        HStack(alignment: .top, spacing: 9) {
            RoundedRectangle(cornerRadius: 2).fill(Color(n.farbe)).frame(width: 4)
            VStack(alignment: .leading, spacing: 2) {
                HStack { Text(n.name.isEmpty ? "Ohne Namen" : n.name).fontWeight(.semibold).lineLimit(1); Spacer(); Text(n.geaendert, format: .relative(presentation: .named)).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                Text(treffer(n)).font(.callout).foregroundStyle(.secondary).lineLimit(2)
                if n.archiviert, f.bereich == .suche { Text("Archiviert").font(.caption).foregroundStyle(.secondary) }
            }
        }.padding(.vertical, 4)
    }
    private func treffer(_ n: Notiz) -> String {
        let z = n.zeilen.map(\.inhalt).filter { !$0.isEmpty }
        if let w = frage.split(separator: " ").first, let i = z.firstIndex(where: { $0.range(of: w, options: [.caseInsensitive, .diacriticInsensitive]) != nil }) { return z[i] }
        return z.isEmpty ? "Leer" : z.prefix(3).joined(separator: ", ")
    }
    private func vorschau(_ n: Notiz) -> some View {
        VStack(spacing: 0) {
            HStack {
                Circle().fill(Color(n.farbe)).frame(width: 10, height: 10); Text(n.name).font(.headline); Spacer()
                if n.geloescht != nil {
                    Button("Wiederherstellen") { ablage.aendere(n.id) { $0.geloescht = nil } }
                    HalteKnopf(text: "Endgültig löschen") { ablage.loeschenEndgueltig(n.id) }
                } else if n.archiviert { Button("Zurückholen") { ablage.aendere(n.id) { $0.archiviert = false } } }
                else { Button("Am Rand öffnen") { f.win?.close(); rand.oeffnen(n.id, tasten: true) }; Button("Archivieren") { ablage.aendere(n.id) { $0.archiviert = true } } }
                Menu { Button("Als Text kopieren") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(n.klartext, forType: .string) }; Button("Als Markdown sichern …") { exportiere([n]) } } label: { Image(systemName: "square.and.arrow.up") }.menuStyle(.borderlessButton).fixedSize().accessibilityLabel("Teilen")
            }.padding(14)
            Divider()
            if n.geloescht == nil { Vorschaufeld(id: n.id, ablage: ablage) } else { ScrollView { Text(n.klartext).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(18) } }
        }
    }

    // MARK: Einstellungen
    private func fuss(_ t: Text) -> some View { t.font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading) }
    private func form<C: View>(_ t: String, _ u: String, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 0) { kopf(t, u).padding(.horizontal, 24).padding(.top, 10); Form { c() }.formStyle(.grouped) }.frame(maxWidth: 640, maxHeight: .infinity, alignment: .topLeading).frame(maxWidth: .infinity)
    }
    private var allgemein: some View {
        form("Allgemein", "Wo die Reiter sitzen und wie sie sich verhalten.") {
            Section {
                Picker("Seite", selection: $ablage.e.seite) { ForEach(Seite.allCases, id: \.self) { Text($0.name).tag($0) } }.pickerStyle(.segmented)
                Picker("Bildschirm", selection: $ablage.e.schirm) { Text("Hauptbildschirm").tag(UInt32(0)); ForEach(NSScreen.screens.dropFirst(), id: \.self) { Text($0.localizedName).tag(Rand.nummer($0)) } }
                LabeledContent("Position") { Slider(value: $ablage.e.pos, in: 0.05...0.95) }
            } footer: { fuss(Text("Du kannst die Reiter auch einfach mit der Maus an eine andere Seite ziehen.")) }
            Section {
                LabeledContent("Öffnen nach") { HStack { Slider(value: $ablage.e.warten, in: 0.05...0.8); Text(String(format: "%.1f s", ablage.e.warten).replacingOccurrences(of: ".", with: ",")).monospacedDigit().foregroundStyle(.secondary) } }
                Toggle("Rechnen: „3*28=“ ergänzt das Ergebnis", isOn: $ablage.e.rechnen)
                Toggle("Ton, wenn etwas fällig ist", isOn: $ablage.e.ton)
                Toggle("Beim Anmelden starten", isOn: Binding(get: { SMAppService.mainApp.status == .enabled }, set: { x in try? x ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister(); ablage.objectWillChange.send() }))
            }
        }
    }
    private var aussehen: some View {
        form("Aussehen", "Gilt für alle Notizen.") {
            Section {
                Picker("Darstellung", selection: $ablage.e.thema) { Label("Hell", systemImage: "sun.max").tag(1); Label("Dunkel", systemImage: "moon").tag(2); Text("Automatisch").tag(0) }.pickerStyle(.segmented)
                Picker("Schrift", selection: $ablage.e.schrift) { Text("Standard").tag(0); Text("Rund").tag(1); Text("Serifen").tag(2); Text("Mono").tag(3) }
                LabeledContent("Textgröße") { HStack { Slider(value: $ablage.e.groesse, in: 12...24, step: 1); Text("\(Int(ablage.e.groesse))").monospacedDigit().foregroundStyle(.secondary) } }
                LabeledContent("Breite der Notiz") { Slider(value: $ablage.e.breite, in: 330...760) }
                LabeledContent("Höhe der Notiz") { Slider(value: $ablage.e.hoehe, in: 300...1100) }
            }
            Section { Toggle("Reiter erst zeigen, wenn die Maus am Rand ist", isOn: $ablage.e.unsichtbar) } footer: { fuss(Text("Fällige Notizen leuchten trotzdem.")) }
        }
    }
    private var iphone: some View {
        form("iPhone-Abgleich", "Deine Notizen auf dem iPhone, ohne dort etwas zu installieren.") {
            Section { Toggle("Mit dem iPhone abgleichen", isOn: Binding(get: { ablage.e.abgleich }, set: { ablage.e.abgleich = $0; abgleich.einAus() })) } footer: { fuss(Text("Beide Geräte brauchen denselben Apple Account, und Notizen und Erinnerungen müssen in iCloud eingeschaltet sein. Randnotiz öffnet dafür Apple Notizen im Hintergrund.")) }
            Section {
                LabeledContent { Button("Öffnen") { app("com.apple.Notes") } } label: { Text("Text ⇄ Apple Notizen"); Text(abgleich.standNotizen) }
                LabeledContent { Button("Öffnen") { app("com.apple.reminders") } } label: { Text("Aufgaben ⇄ Apple Erinnerungen"); Text(abgleich.standAufgaben) }
                Button("Jetzt abgleichen") { abgleich.los() }.disabled(!ablage.e.abgleich || abgleich.arbeitet)
            }
            Section("Welche Notizen?") {
                ForEach(ablage.notizen.filter { $0.geloescht == nil }) { n in
                    Toggle(isOn: Binding(get: { n.abgleich }, set: { x in ablage.aendere(n.id, zeit: false) { $0.abgleich = x } })) { Text(n.name); if let h = n.fern.hinweis { Text("Nicht abgeglichen: \(h)") } }
                }
            }
        }
    }
    private func app(_ id: String) { if let u = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) { NSWorkspace.shared.openApplication(at: u, configuration: .init()) } }
    private var diktat: some View {
        form("Diktat", "Sprechen statt tippen.") {
            Section { Picker("Sprache", selection: $ablage.e.sprache) { Text("Deutsch").tag("de-DE"); Text("Englisch").tag("en-US"); Text("Französisch").tag("fr-FR"); Text("Spanisch").tag("es-ES"); Text("Türkisch").tag("tr-TR") } } footer: { fuss(Text("Die Umwandlung läuft nur auf deinem Mac. Es wird nichts aufgenommen und nichts verschickt. Beim ersten Mal muss macOS das Sprachpaket laden: Systemeinstellungen › Tastatur › Diktat.")) }
            Section { LabeledContent("Aus jeder App", value: "\(Tasten.text(ablage.e.kDiktat)) halten und sprechen") }
        }
    }
    private var kurzbefehle: some View {
        form("Kurzbefehle", "Gelten in jeder App. Zum Ändern anklicken und neu drücken.") {
            Section {
                tk("Notiz öffnen", $ablage.e.kNeu); tk("Diktieren (halten)", $ablage.e.kDiktat); tk("Alles ein- und ausblenden", $ablage.e.kWeg); tk("Notizen suchen", $ablage.e.kSuche); tk("Zwischenablage in die Notiz legen", $ablage.e.kAblage)
            } footer: { fuss(Text("Mit ⌫ schaltest du einen Kurzbefehl ab.")) }
            Section("In der Notiz") {
                LabeledContent("Fett, kursiv", value: "⌘B, ⌘I"); LabeledContent("Aufgabe an und aus", value: "⌘L"); LabeledContent("Aufgabe tippen", value: "[]"); LabeledContent("Aufzählung tippen", value: "- und Leertaste"); LabeledContent("Schließen", value: "esc")
            }
        }
    }
    private func tk(_ t: String, _ k: Binding<Kuerzel>) -> some View { LabeledContent { Aufnahme(k: k) } label: { Text(t); if Tasten.s.belegt.contains(t) { Text("Schon belegt, bitte anders wählen").foregroundStyle(.orange) } } }
    private var schutz: some View {
        form("Datenschutz", "Deine Notizen bleiben auf deinem Mac.") {
            Section {
                Toggle("Ausblenden, wenn der Bildschirm gespiegelt wird", isOn: $ablage.e.beamerSchutz)
            } header: { Text("Beamer und Apple TV") } footer: { fuss(Text(rand.beamer ? "Gerade wird gespiegelt, die Notizen sind ausgeblendet. \(Tasten.text(ablage.e.kWeg)) zeigt sie trotzdem." : "So sieht die Klasse deine Notizen nicht. \(Tasten.text(ablage.e.kWeg)) zeigt sie trotzdem.")) }
            Section { Toggle("In Bildschirmfreigaben und Aufnahmen ausblenden", isOn: $ablage.e.verstecktBeiAufnahme) } footer: { fuss(Text("Neuere Versionen von macOS lassen manche Programme trotzdem mitschneiden. Verlass dich bei vertraulichen Notizen nicht allein darauf, sondern blende sie mit \(Tasten.text(ablage.e.kWeg)) aus.")) }
            Section {
                LabeledContent("Verschlüsselt gespeichert", value: "Schlüssel im Schlüsselbund"); LabeledContent("Konto, Server, Auswertung", value: "Keine")
                Button("Alle Notizen als Markdown sichern …") { exportiere(ablage.notizen.filter { $0.geloescht == nil }) }
            } footer: { fuss(Text("Die gesicherten Dateien sind nicht verschlüsselt. Ein Umzug auf einen anderen Mac geht am sichersten darüber.")) }
        }
    }
    private func exportiere(_ l: [Notiz]) {
        let p = NSOpenPanel(); p.canChooseDirectories = true; p.canChooseFiles = false; p.canCreateDirectories = true; p.prompt = "Hier sichern"
        guard p.runModal() == .OK, let o = p.url else { return }
        var fehler: Error?
        for n in l {
            let sauber = n.name.components(separatedBy: CharacterSet(charactersIn: "/:\\")).joined(separator: "-"), basis = sauber.isEmpty ? "Notiz" : sauber
            var u = o.appendingPathComponent(basis + ".md"), i = 2
            while FileManager.default.fileExists(atPath: u.path) { u = o.appendingPathComponent("\(basis) \(i).md"); i += 1 }
            do { try n.markdown.write(to: u, atomically: true, encoding: .utf8) } catch { fehler = error }
        }
        if let fehler { NSAlert(error: fehler).runModal() } else { NSWorkspace.shared.open(o) }
    }
    private var hilfe: some View {
        form("Hilfe", "Das Wichtigste in einer Minute.") {
            Section("Notizen") {
                h("cursorarrow.motionlines", "Öffnen", "Maus an den Rand mit den farbigen Reitern, dann auf einen Namen. Maus weg, und die Notiz fährt ein.")
                h("pin", "Offen lassen", "Mit der Nadel oben rechts bleibt die Notiz stehen.")
                h("arrow.up.and.down.and.arrow.left.and.right", "Umziehen", "Zieh die Reiter an eine andere Seite. Die Größe änderst du an der freien unteren Ecke der Notiz.")
            }
            Section("Aufgaben") {
                h("checkmark.square", "Aufgaben", "[] tippen oder „Aufgabe“ klicken. Zeilen verschiebst du am Kästchen oder am linken Rand.")
                h("bell", "Erinnerung", "Schreib die Zeit dazu, etwa „Material kopieren morgen 7:15“. Dann leuchtet der Reiter, bis du abhakst.")
                h("timer", "Timer", "Die Restzeit steht am Rand, auch wenn die Notiz zu ist.")
            }
        }
    }
    private func h(_ s: String, _ t: String, _ x: String) -> some View { Label { VStack(alignment: .leading, spacing: 2) { Text(t).fontWeight(.semibold); Text(x).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) } } icon: { Image(systemName: s).foregroundStyle(Color(1)) }.padding(.vertical, 3) }
}

struct Vorschaufeld: View {
    let id: String
    @ObservedObject var ablage: Ablage
    @Environment(\.colorScheme) var schema
    var body: some View { EditorFeld(id: id, ablage: ablage, dunkel: schema == .dark).id(id) }
}

/// Unumkehrbares: gedrückt halten, bis die Fläche gefüllt ist.
struct HalteKnopf: View {
    var text: String, tu: () -> Void
    @State private var voll = false
    var body: some View {
        Text(text).font(.system(size: 13)).foregroundStyle(.red).padding(.horizontal, 10).padding(.vertical, 4)
            .background(GeometryReader { g in ZStack(alignment: .leading) { Color.red.opacity(0.1); Color.red.opacity(0.28).frame(width: voll ? g.size.width : 0) } }.clipShape(RoundedRectangle(cornerRadius: 6)))
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: 0.9, perform: { voll = false; tu() }, onPressingChanged: { p in withAnimation(p ? .linear(duration: 0.9) : .easeOut(duration: 0.15)) { voll = p } })
            .help("Gedrückt halten").accessibilityAddTraits(.isButton).accessibilityAction { tu() }
    }
}

struct Aufnahme: View {
    @Binding var k: Kuerzel
    @State private var hoert = false
    @State private var wache: Any?
    var body: some View {
        Button(hoert ? "Tasten drücken …" : Tasten.text(k)) { hoert ? ende() : beginn() }.frame(minWidth: 130).onDisappear { ende() }
    }
    private func beginn() {
        hoert = true
        wache = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
            if e.keyCode == 53 { ende(); return nil }
            if e.keyCode == 51 { k = Kuerzel(code: .max, mods: 0); ende(); return nil }
            var m: UInt32 = 0
            if e.modifierFlags.contains(.control) { m |= UInt32(controlKey) }; if e.modifierFlags.contains(.option) { m |= UInt32(optionKey) }; if e.modifierFlags.contains(.command) { m |= UInt32(cmdKey) }
            if m == 0 { NSSound.beep(); return nil }
            if e.modifierFlags.contains(.shift) { m |= UInt32(shiftKey) }
            k = Kuerzel(code: UInt32(e.keyCode), mods: m); ende(); return nil
        }
    }
    private func ende() { hoert = false; if let w = wache { NSEvent.removeMonitor(w); wache = nil } }
}
