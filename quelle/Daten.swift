// Dockwerk – Daten für die Widgets. Gemessen und geladen wird nur, solange die Leiste zu sehen ist und jemand die Werte zeigt.
import AppKit
import SwiftUI
import EventKit
import IOKit.ps
import CoreImage

/// Führt AppleScript in einem eigenen Prozess aus, damit die Leiste nie wartet.
func skript(_ s: String) async -> String? {
    await withCheckedContinuation { c in
        DispatchQueue.global(qos: .userInitiated).async {
            let p = Process(), o = Pipe(); p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript"); p.arguments = ["-e", s]; p.standardOutput = o; p.standardError = FileHandle.nullDevice
            guard (try? p.run()) != nil else { c.resume(returning: nil); return }
            let d = o.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
            c.resume(returning: p.terminationStatus == 0 ? String(decoding: d, as: UTF8.self).trimmingCharacters(in: .newlines) : nil)
        }
    }
}

// MARK: Takt
@MainActor final class Takt: ObservableObject {
    static let s = Takt()
    @Published var jetzt = Date()
    private var uhr: Timer?, n = 0
    var fest: Date?                                  // nur für Bilder und Prüfungen
    var laeuft: Bool { uhr != nil }
    func an(_ ja: Bool) {
        if ja, uhr == nil {
            jetzt = fest ?? Date()
            let t = Timer(fire: Date(timeIntervalSince1970: ceil(Date().timeIntervalSince1970)), interval: 1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.schlag() } }
            t.tolerance = 0.05; RunLoop.main.add(t, forMode: .common); uhr = t; schlag()
        } else if !ja { uhr?.invalidate(); uhr = nil }
    }
    private func schlag() {
        jetzt = fest ?? Date(); n += 1
        let a = Zentrale.s.gebraucht
        if n % 2 == 1, !a.isDisjoint(with: [.cpu, .ram, .netz, .speicher, .akku]) { System.s.messen() }
        if a.contains(.wetter) { Wetter.s.falls() }
        if n % 30 == 1, !a.isDisjoint(with: [.termine, .aufgaben]) { Kal.s.laden() }
        if a.contains(.musik) { Musik.s.schlag() }
        if n % 5 == 0 { Zentrale.s.zaehlerLesen() }
    }
}

// MARK: System
@MainActor final class System: ObservableObject {
    static let s = System()
    @Published var cpu = 0.0; @Published var ram = 0.0; @Published var ramText = ""; @Published var frei: Int64 = 0; @Published var ganz: Int64 = 1; @Published var akku = 1.0; @Published var laedt = false; @Published var hatAkku = false; @Published var rest: Int?; @Published var rein = 0.0; @Published var raus = 0.0
    @Published var vCpu = [Double](repeating: 0, count: 40); @Published var vRam = [Double](repeating: 0, count: 40); @Published var vRein = [Double](repeating: 0, count: 40); @Published var vRaus = [Double](repeating: 0, count: 40)
    @Published var prozesse: [(name: String, cpu: Double, mb: Double)] = []
    private var alt: (UInt64, UInt64)?, netzAlt: [String: (UInt32, UInt32)] = [:], zeit = Date.distantPast, plattenZeit = Date.distantPast
    var probe = false

    func messen() {
        if probe { return }
        var l = host_cpu_load_info(), n = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        if withUnsafeMutablePointer(to: &l, { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &n) } }) == KERN_SUCCESS {
            let t = l.cpu_ticks, an = UInt64(t.0) + UInt64(t.1) + UInt64(t.3), alle = an + UInt64(t.2)
            if let a = alt, alle > a.1, an >= a.0 { cpu = Double(an - a.0) / Double(alle - a.1); schieb(&vCpu, cpu) }
            alt = (an, alle)
        }
        var v = vm_statistics64(), m = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        if withUnsafeMutablePointer(to: &v, { $0.withMemoryRebound(to: integer_t.self, capacity: Int(m)) { host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &m) } }) == KERN_SUCCESS {
            let seite = Double(getpagesize()), app = max(0, Double(v.internal_page_count) - Double(v.purgeable_count)), belegt = (app + Double(v.wire_count) + Double(v.compressor_page_count)) * seite, summe = Double(ProcessInfo.processInfo.physicalMemory)
            ram = min(1, belegt / summe); ramText = String(format: "%.1f von %.0f GB", belegt / 1_073_741_824, summe / 1_073_741_824).replacingOccurrences(of: ".", with: ","); schieb(&vRam, ram)
        }
        netz(); strom()
        if Date().timeIntervalSince(plattenZeit) > 60, let r = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) {
            plattenZeit = Date(); frei = r.volumeAvailableCapacityForImportantUsage ?? 0; ganz = max(1, Int64(r.volumeTotalCapacity ?? 1))
        }
    }
    private func schieb(_ a: inout [Double], _ x: Double) { a.removeFirst(); a.append(x) }
    private func netz() {
        var z: UnsafeMutablePointer<ifaddrs>?; guard getifaddrs(&z) == 0 else { return }; defer { freeifaddrs(z) }
        var neu: [String: (UInt32, UInt32)] = [:], i = z
        while let p = i { let a = p.pointee; i = a.ifa_next
            guard let s = a.ifa_addr, s.pointee.sa_family == UInt8(AF_LINK), let d = a.ifa_data else { continue }
            let n = String(cString: a.ifa_name); guard n.hasPrefix("en") else { continue }
            let f = d.assumingMemoryBound(to: if_data.self).pointee; neu[n] = (f.ifi_ibytes, f.ifi_obytes)
        }
        let dt = Date().timeIntervalSince(zeit); zeit = Date()
        if dt > 0.5, dt < 10 {
            var a = 0.0, b = 0.0
            for (n, w) in neu { if let v = netzAlt[n] { a += Double(w.0 &- v.0); b += Double(w.1 &- v.1) } }    // 32-Bit-Zähler laufen über, &- rechnet richtig weiter
            rein = a / dt; raus = b / dt; schieb(&vRein, rein); schieb(&vRaus, raus)
        }
        netzAlt = neu
    }
    private func strom() {
        guard let b = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let l = IOPSCopyPowerSourcesList(b)?.takeRetainedValue() as? [CFTypeRef] else { return }
        hatAkku = false
        for q in l { guard let d = IOPSGetPowerSourceDescription(b, q)?.takeUnretainedValue() as? [String: Any], let c = d[kIOPSCurrentCapacityKey] as? Int, let m = d[kIOPSMaxCapacityKey] as? Int, m > 0 else { continue }
            hatAkku = true; akku = Double(c) / Double(m); laedt = d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
            let r = d[laedt ? kIOPSTimeToFullChargeKey : kIOPSTimeToEmptyKey] as? Int ?? -1; rest = r > 0 ? r : nil
        }
    }
    func prozesseLesen() {
        if probe { return }
        DispatchQueue.global(qos: .userInitiated).async {
            let p = Process(), o = Pipe(); p.executableURL = URL(fileURLWithPath: "/bin/ps"); p.arguments = ["-Aceo", "pcpu=,rss=,comm=", "-r"]; p.environment = ["LC_ALL": "C"]; p.standardOutput = o
            guard (try? p.run()) != nil else { return }
            let t = String(decoding: o.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            let z = t.split(separator: "\n").prefix(6).compactMap { l -> (name: String, cpu: Double, mb: Double)? in
                let w = l.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true); guard w.count == 3, let c = Double(w[0]), let r = Double(w[1]) else { return nil }
                return (String(w[2]).trimmingCharacters(in: .whitespaces), c, r / 1024) }
            DispatchQueue.main.async { MainActor.assumeIsolated { System.s.prozesse = z } }
        }
    }
}
func tempo(_ b: Double) -> String { b < 1000 ? "\(Int(b)) B/s" : b < 1e6 ? "\(Int(b / 1000)) KB/s" : String(format: "%.1f MB/s", b / 1e6).replacingOccurrences(of: ".", with: ",") }
/// Ohne „/s“, für enge Widgets.
func tempoKurz(_ b: Double) -> String { String(tempo(b).dropLast(2)) }
func giga(_ b: Int64) -> String { let g = Double(b) / 1e9; return g >= 1000 ? String(format: "%.1f TB", g / 1000).replacingOccurrences(of: ".", with: ",") : "\(Int(g)) GB" }

// MARK: Wetter (Open-Meteo, ohne Anmeldung)
struct WetterDaten: Codable {
    struct Jetzt: Codable { var temperature_2m: Double; var apparent_temperature: Double; var weather_code: Int; var is_day: Int; var wind_speed_10m: Double; var relative_humidity_2m: Double }
    struct Stunden: Codable { var time: [Double]; var temperature_2m: [Double]; var weather_code: [Int]; var precipitation_probability: [Double?]; var is_day: [Int] }
    struct Tage: Codable { var time: [Double]; var weather_code: [Int]; var temperature_2m_max: [Double]; var temperature_2m_min: [Double]; var precipitation_probability_max: [Double?]; var sunrise: [Double]; var sunset: [Double] }
    var current: Jetzt, hourly: Stunden, daily: Tage
    /// Die nächsten Stunden ab t.
    func naechste(_ t: Date, _ n: Int) -> [Int] { Array(hourly.time.indices.filter { hourly.time[$0] > t.timeIntervalSince1970 }.prefix(n)) }
}
func himmel(_ c: Int, tag: Bool) -> (text: String, symbol: String) {
    switch c {
    case 0: ("Klar", tag ? "sun.max.fill" : "moon.stars.fill"); case 1: ("Heiter", tag ? "sun.max.fill" : "moon.stars.fill"); case 2: ("Wolkig", tag ? "cloud.sun.fill" : "cloud.moon.fill"); case 3: ("Bedeckt", "cloud.fill")
    case 45, 48: ("Nebel", "cloud.fog.fill"); case 51, 53, 55: ("Niesel", "cloud.drizzle.fill"); case 56, 57, 66, 67: ("Eisregen", "cloud.sleet.fill")
    case 61, 63: ("Regen", "cloud.rain.fill"); case 65: ("Starkregen", "cloud.heavyrain.fill"); case 71, 73, 75, 77: ("Schnee", "cloud.snow.fill")
    case 80, 81, 82: ("Schauer", tag ? "cloud.sun.rain.fill" : "cloud.moon.rain.fill"); case 85, 86: ("Schneeschauer", "cloud.snow.fill"); case 95, 96, 99: ("Gewitter", "cloud.bolt.rain.fill")
    default: ("Wetter", "cloud.fill")
    }
}
@MainActor final class Wetter: ObservableObject {
    static let s = Wetter()
    @Published var d: WetterDaten?
    @Published var fehler = false
    private var zuletzt = Date.distantPast, ort: Ort?, laedt = false
    var probe = false
    func falls() {
        if probe || laedt { return }
        let o = Speicher.s.e.ort, neu = o != ort
        guard neu || Date().timeIntervalSince(zuletzt) > (fehler ? 60 : 900) else { return }
        if neu { d = nil }; ort = o; zuletzt = Date(); laedt = true
        Task { @MainActor in
            defer { laedt = false }
            let u = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=\(o.lat)&longitude=\(o.lon)&current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m,relative_humidity_2m&hourly=temperature_2m,weather_code,precipitation_probability,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset&timezone=auto&timeformat=unixtime&forecast_days=7")!
            var r = URLRequest(url: u); r.timeoutInterval = 15
            if let (x, _) = try? await URLSession.shared.data(for: r), let w = try? JSONDecoder().decode(WetterDaten.self, from: x), !w.daily.time.isEmpty { if o == Speicher.s.e.ort { d = w }; fehler = false } else { fehler = true }
        }
    }
    static func suche(_ t: String) async -> [(ort: Ort, zusatz: String)] {
        struct A: Codable { struct R: Codable { var name: String; var latitude: Double; var longitude: Double; var admin1: String?; var country: String? }; var results: [R]? }
        var c = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!; c.queryItems = [.init(name: "name", value: t), .init(name: "count", value: "6"), .init(name: "language", value: "de")]
        guard let (x, _) = try? await URLSession.shared.data(from: c.url!), let a = try? JSONDecoder().decode(A.self, from: x) else { return [] }
        return (a.results ?? []).map { (Ort(name: $0.name, lat: $0.latitude, lon: $0.longitude), [$0.admin1, $0.country].compactMap { $0 }.joined(separator: ", ")) }
    }
}

// MARK: Musik
@MainActor final class Musik: ObservableObject {
    static let s = Musik()
    enum Quelle: String { case spotify = "com.spotify.client", music = "com.apple.Music" }
    @Published var titel = ""; @Published var wer = ""; @Published var album = ""; @Published var laeuft = false; @Published var dauer = 0.0; @Published var bild: NSImage?; @Published var ton = NSColor(hex: 0x2A3340)
    @Published var stelle = 0.0; @Published var stelleUm = Date()
    var quelle: Quelle?
    private var kennung = "", gestartet = false, n = 0
    var da: Bool { !titel.isEmpty }
    func position(_ t: Date = Date()) -> Double { min(max(0, stelle + (laeuft ? max(0, t.timeIntervalSince(stelleUm)) : 0)), max(dauer, 0)) }

    func start() {
        let z = DistributedNotificationCenter.default()
        for (n, q) in [("com.spotify.client.PlaybackStateChanged", Quelle.spotify), ("com.apple.Music.playerInfo", .music)] {
            z.addObserver(forName: .init(n), object: nil, queue: .main) { m in
                let i = m.userInfo ?? [:], name = i["Name"] as? String ?? "", wer = i["Artist"] as? String ?? "", album = i["Album"] as? String ?? "", st = i["Player State"] as? String ?? ""
                let ms = (i["Duration"] as? Double) ?? (i["Total Time"] as? Double) ?? 0, pos = i["Playback Position"] as? Double
                MainActor.assumeIsolated { Musik.s.melde(q, name, wer, album, st, ms / 1000, pos) }
            }
        }
    }
    private func melde(_ q: Quelle, _ name: String, _ w: String, _ a: String, _ st: String, _ d: Double, _ pos: Double?) {
        if st == "Stopped" { if q == quelle { titel = ""; laeuft = false; bild = nil }; return }
        if q != quelle, laeuft, st != "Playing" { return }        // die andere App pausiert nur
        quelle = q; let neu = name != titel || w != wer; titel = name; wer = w; album = a; laeuft = st == "Playing"; if d > 0 { dauer = d }
        if let p = pos { stelle = p; stelleUm = Date() } else if neu { stelle = 0; stelleUm = Date() }
        if Zentrale.s.gebraucht.contains(.musik) { Task { await fragen() } }
    }
    /// Beim Start und ab und zu nachsehen, was die laufende App spielt.
    var probe = false
    func schlag() {
        if probe { return }; n += 1
        if !gestartet || n % 20 == 0 { gestartet = true; if quelle == nil { quelle = [.spotify, .music].first { q in !NSRunningApplication.runningApplications(withBundleIdentifier: q.rawValue).isEmpty } }
            if let q = quelle { if NSRunningApplication.runningApplications(withBundleIdentifier: q.rawValue).isEmpty { titel = ""; laeuft = false; bild = nil; quelle = nil } else { Task { await fragen() } } } }
    }
    private func fragen() async {
        guard let q = quelle, !NSRunningApplication.runningApplications(withBundleIdentifier: q.rawValue).isEmpty else { return }
        let extra = q == .spotify ? "artwork url of current track" : "\"\""
        guard let t = await skript("tell application id \"\(q.rawValue)\"\nif player state is stopped then return \"\"\nset z to (ASCII character 10)\nreturn name of current track & z & artist of current track & z & album of current track & z & (player position as text) & z & (duration of current track as text) & z & (player state as text) & z & \(extra)\nend tell") else { return }
        let f = t.components(separatedBy: "\n"); guard f.count >= 6, q == quelle else { return }
        func zahl(_ s: String) -> Double { Double(s.replacingOccurrences(of: ",", with: ".")) ?? 0 }
        titel = f[0]; wer = f[1]; album = f[2]; stelle = zahl(f[3]); stelleUm = Date(); let d = zahl(f[4]); dauer = q == .spotify ? d / 1000 : d; laeuft = f[5].contains("play")
        let k = "\(q.rawValue)|\(titel)|\(wer)|\(album)"; if k == kennung { return }; kennung = k
        var neu: NSImage?
        if q == .spotify, f.count > 6, let u = URL(string: f[6]), u.scheme == "https", let (x, _) = try? await URLSession.shared.data(from: u) { neu = NSImage(data: x) }
        else if q == .music {
            let p = FileManager.default.temporaryDirectory.appendingPathComponent("dockwerk-cover").path
            if await skript("tell application id \"com.apple.Music\" to set d to raw data of artwork 1 of current track\nset f to open for access POSIX file \"\(p)\" with write permission\nset eof f to 0\nwrite d to f\nclose access f\nreturn \"ok\"") != nil { neu = NSImage(contentsOfFile: p) }
        }
        if k == kennung { setze(neu) }
    }
    func setze(_ b: NSImage?) { withAnimation(.easeInOut(duration: 0.4)) { bild = b; ton = b.flatMap(Self.grundton) ?? NSColor(hex: 0x2A3340) } }
    static func grundton(_ b: NSImage) -> NSColor? {
        guard let c = b.cgImage(forProposedRect: nil, context: nil, hints: nil), let f = CIFilter(name: "CIAreaAverage", parameters: [kCIInputImageKey: CIImage(cgImage: c), kCIInputExtentKey: CIVector(cgRect: CGRect(x: 0, y: 0, width: c.width, height: c.height))]), let o = f.outputImage else { return nil }
        var p = [UInt8](repeating: 0, count: 4); CIContext().render(o, toBitmap: &p, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        let n = NSColor(srgbRed: CGFloat(p[0]) / 255, green: CGFloat(p[1]) / 255, blue: CGFloat(p[2]) / 255, alpha: 1)
        return NSColor(hue: n.hueComponent, saturation: min(1, n.saturationComponent * 1.35), brightness: min(max(n.brightnessComponent, 0.16), 0.42), alpha: 1)    // immer dunkel genug für weiße Schrift
    }
    private func tu(_ b: String) { guard let q = quelle else { return }; Task { _ = await skript("tell application id \"\(q.rawValue)\" to \(b)"); try? await Task.sleep(nanoseconds: 250_000_000); await fragen() } }
    func spiel() {
        if quelle == nil { let q: Quelle = NSWorkspace.shared.urlForApplication(withBundleIdentifier: Quelle.spotify.rawValue) != nil ? .spotify : .music; if let u = NSWorkspace.shared.urlForApplication(withBundleIdentifier: q.rawValue) { NSWorkspace.shared.openApplication(at: u, configuration: NSWorkspace.OpenConfiguration()) }; return }
        stelle = position(); stelleUm = Date(); laeuft.toggle(); tu("playpause")      // Anzeige sofort, App folgt
    }
    func weiter() { tu("next track") }
    func zurueck() { tu("previous track") }
    func springe(_ s: Double) { stelle = s; stelleUm = Date(); tu("set player position to \(Int(s))") }
    func oeffnen() { if let q = quelle, let u = NSWorkspace.shared.urlForApplication(withBundleIdentifier: q.rawValue) { NSWorkspace.shared.openApplication(at: u, configuration: NSWorkspace.OpenConfiguration()) } }
}

// MARK: Kalender und Erinnerungen
struct Termin: Identifiable, Equatable { var id: String; var titel: String; var von: Date; var bis: Date; var ganztags: Bool; var farbe: NSColor; var ort: String? }
struct Aufgabe: Identifiable, Equatable { var id: String; var titel: String; var wann: Date?; var fertig = false }
@MainActor final class Kal: ObservableObject {
    static let s = Kal()
    private let lager = EKEventStore()
    @Published var termine: [Termin] = []; @Published var aufgaben: [Aufgabe] = []
    @Published var darfTermine = EKEventStore.authorizationStatus(for: .event) == .fullAccess; @Published var darfAufgaben = EKEventStore.authorizationStatus(for: .reminder) == .fullAccess
    var probe = false
    private var hoert = false
    func laden() {
        if probe { return }
        if !hoert { hoert = true; NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: lager, queue: .main) { _ in MainActor.assumeIsolated { Kal.s.laden() } } }
        darfTermine = EKEventStore.authorizationStatus(for: .event) == .fullAccess; darfAufgaben = EKEventStore.authorizationStatus(for: .reminder) == .fullAccess
        if darfTermine { let t = tag(Date(), tage: 7); if t != termine { termine = t } }
        if darfAufgaben {
            lager.fetchReminders(matching: lager.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)) { r in
                let a = (r ?? []).map { Aufgabe(id: $0.calendarItemIdentifier, titel: $0.title ?? "", wann: $0.dueDateComponents.flatMap { Calendar.current.date(from: $0) }) }
                    .sorted { ($0.wann ?? .distantFuture, $0.titel) < ($1.wann ?? .distantFuture, $1.titel) }
                DispatchQueue.main.async { MainActor.assumeIsolated { if Kal.s.aufgaben != a { withAnimation(.spring(duration: 0.3)) { Kal.s.aufgaben = a } } } }
            }
        }
    }
    func tag(_ d: Date, tage: Int = 1) -> [Termin] {
        if probe { return termine.filter { tage > 1 || Calendar.current.isDate($0.von, inSameDayAs: d) } }
        guard darfTermine else { return [] }
        let a = Calendar.current.startOfDay(for: d), b = Calendar.current.date(byAdding: .day, value: tage, to: a)!
        return lager.events(matching: lager.predicateForEvents(withStart: a, end: b, calendars: nil)).map { Termin(id: ($0.eventIdentifier ?? "") + "\($0.startDate.timeIntervalSince1970)", titel: $0.title ?? "Termin", von: $0.startDate, bis: $0.endDate, ganztags: $0.isAllDay, farbe: $0.calendar.color ?? .systemRed, ort: $0.location) }.sorted { ($0.ganztags ? 1 : 0, $0.von) < ($1.ganztags ? 1 : 0, $1.von) }
    }
    /// Kommende und laufende Termine, ganztägige nur für heute und erst danach.
    func naechste(_ t: Date, _ n: Int) -> [Termin] {
        let z = termine.filter { !$0.ganztags && $0.bis > t }.sorted { $0.von < $1.von }, g = termine.filter { $0.ganztags && $0.von <= t && $0.bis > t }
        let heute = z.filter { Calendar.current.isDate($0.von, inSameDayAs: t) || $0.von < t }, rest = z.filter { !heute.contains($0) }
        return Array((heute + g + rest).prefix(n))
    }
    func fragen(_ e: EKEntityType) {
        if EKEventStore.authorizationStatus(for: e) == .denied { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_\(e == .event ? "Calendars" : "Reminders")")!); return }
        Task { @MainActor in NSApp.activate(ignoringOtherApps: true); if e == .event { _ = try? await lager.requestFullAccessToEvents() } else { _ = try? await lager.requestFullAccessToReminders() }; laden() }
    }
    func fertig(_ a: Aufgabe) {
        if let i = aufgaben.firstIndex(of: a) { withAnimation(.spring(duration: 0.3)) { aufgaben[i].fertig = true } }
        if probe { return }
        if let r = lager.calendarItem(withIdentifier: a.id) as? EKReminder { r.isCompleted = true; try? lager.save(r, commit: true) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { MainActor.assumeIsolated { Kal.s.laden() } }
    }
    func neu(_ t: String) { let r = EKReminder(eventStore: lager); r.title = t; r.calendar = lager.defaultCalendarForNewReminders(); try? lager.save(r, commit: true); laden() }
}
func inZeit(_ d: Date, _ jetzt: Date) -> String {
    let m = Int(ceil(d.timeIntervalSince(jetzt) / 60)); if m <= 0 { return "jetzt" }; if m < 60 { return "in \(m) Min" }
    let k = Calendar.current; if k.isDate(d, inSameDayAs: jetzt) { return d.formatted(date: .omitted, time: .shortened) }
    if k.isDateInTomorrow(d) || k.isDate(d, inSameDayAs: jetzt.addingTimeInterval(86400)) { return "morgen " + d.formatted(date: .omitted, time: .shortened) }
    return d.formatted(.dateTime.weekday(.abbreviated).hour().minute())
}

// MARK: Fokus
@MainActor final class Fokus: ObservableObject {
    static let s = Fokus()
    @Published var laeuft = false; @Published var pause = false; @Published var ende = Date(); @Published var rest: TimeInterval = 25 * 60; @Published var runden = 0; @Published var minuten = 0
    private var uhr: Timer?, tag = ""
    var laenge: TimeInterval { Double(pause ? Speicher.s.e.pauseMin : Speicher.s.e.fokusMin) * 60 }
    func uebrig(_ t: Date) -> TimeInterval { laeuft ? max(0, ende.timeIntervalSince(t)) : rest }
    func anteil(_ t: Date) -> Double { min(1, max(0, 1 - uebrig(t) / max(laenge, 1))) }
    func start() { heute(); rest = laenge }
    private func heute() { let h = Date().formatted(.iso8601.year().month().day()); if h != tag { tag = h; let d = Speicher.s.defaults; let g = d.string(forKey: "fokusTag") == h; runden = g ? d.integer(forKey: "fokusRunden") : 0; minuten = g ? d.integer(forKey: "fokusMinuten") : 0 } }
    func umschalten() {
        if laeuft { rest = uebrig(Date()); laeuft = false; uhr?.invalidate(); return }
        ende = Date().addingTimeInterval(rest > 0 ? rest : laenge); laeuft = true; uhr?.invalidate()
        let t = Timer(fire: ende, interval: 0, repeats: false) { _ in MainActor.assumeIsolated { Fokus.s.fertig() } }; RunLoop.main.add(t, forMode: .common); uhr = t
    }
    func fertig() {
        heute(); laeuft = false; uhr?.invalidate()
        if !pause { runden += 1; minuten += Speicher.s.e.fokusMin; let d = Speicher.s.defaults; d.set(tag, forKey: "fokusTag"); d.set(runden, forKey: "fokusRunden"); d.set(minuten, forKey: "fokusMinuten") }
        pause.toggle(); rest = laenge; NSSound(named: "Glass")?.play(); Zentrale.s.zeigeFokus()
    }
    func neu(pause p: Bool = false) { uhr?.invalidate(); laeuft = false; pause = p; rest = laenge }
}
func dauer(_ s: TimeInterval) -> String { let n = Int(ceil(s)); return n >= 3600 ? String(format: "%d:%02d:%02d", n / 3600, n / 60 % 60, n % 60) : String(format: "%02d:%02d", n / 60, n % 60) }

// MARK: Schulstunden
struct StundenLage: Equatable {
    var jetzt: Schulstunde?, naechste: Schulstunde?, rest = 0, anteil = 0.0
    init(_ l: [Schulstunde], _ d: Date, _ k: Calendar = .current) {
        let t = k.component(.weekday, from: d); if t == 1 || t == 7 { return }
        let s = k.component(.hour, from: d) * 3600 + k.component(.minute, from: d) * 60 + k.component(.second, from: d), o = l.filter { $0.bis > $0.von }.sorted { $0.von < $1.von }
        jetzt = o.first { $0.von * 60 <= s && s < $0.bis * 60 }; naechste = o.first { $0.von * 60 > s }
        if let j = jetzt { rest = Int(ceil(Double(j.bis * 60 - s) / 60)); anteil = Double(s - j.von * 60) / Double((j.bis - j.von) * 60) } else if let n = naechste { rest = Int(ceil(Double(n.von * 60 - s) / 60)) }
    }
}
