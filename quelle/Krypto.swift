// Klassentresor – Verschlüsselung. AES-256-GCM für alle Daten, der Datenschlüssel ist dreifach verpackt:
// Passwort (PBKDF2), Wiederherstellungsschlüssel (HKDF) und auf Wunsch Touch ID (Secure Enclave).
import Foundation
import CryptoKit
import CommonCrypto
import LocalAuthentication

struct Hinweis: LocalizedError { let t: String; init(_ t: String) { self.t = t }; var errorDescription: String? { t } }

struct Huelle: Codable { var app = "klassentresor-mac"; var v = 1; var id = UUID().uuidString; var salz = Data(); var runden = 600_000; var pw = Data(); var rec = Data(); var inhalt = Data() }
struct TouchDatei: Codable { var id: String; var schluessel: Data; var gegen: Data; var dek: Data }

enum Krypto {
    static let zeichen = Array("23456789ABCDEFGHJKLMNPQRSTUVWXYZ")      // 32 Zeichen ohne 0, O, 1, I
    static func zufall(_ n: Int) throws -> Data { var b = [UInt8](repeating: 0, count: n); guard SecRandomCopyBytes(kSecRandomDefault, n, &b) == errSecSuccess else { throw Hinweis("Der Mac liefert gerade keine Zufallszahlen.") }; return Data(b) }
    static func neuerNotschluessel() throws -> String { let z = try zufall(32).map { zeichen[Int($0 & 31)] }; return stride(from: 0, to: 32, by: 4).map { String(z[$0..<$0 + 4]) }.joined(separator: "-") }
    static func ausPasswort(_ p: String, _ salz: Data, _ runden: Int) throws -> SymmetricKey {
        guard (100_000...5_000_000).contains(runden), salz.count >= 16 else { throw Hinweis("Die Tresordatei ist beschädigt.") }
        let pw = Array(p.precomposedStringWithCompatibilityMapping.utf8); var aus = [UInt8](repeating: 0, count: 32)
        let r = pw.withUnsafeBufferPointer { q in q.baseAddress!.withMemoryRebound(to: CChar.self, capacity: pw.count) { c in
            salz.withUnsafeBytes { s in CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), c, pw.count, s.bindMemory(to: UInt8.self).baseAddress!, salz.count, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), UInt32(runden), &aus, 32) } } }
        guard r == kCCSuccess else { throw Hinweis("Das Passwort konnte nicht verarbeitet werden.") }
        return SymmetricKey(data: aus)
    }
    static func ausNotschluessel(_ s: String, _ id: String) -> SymmetricKey { let n = s.uppercased().filter { zeichen.contains($0) }; return HKDF<SHA256>.deriveKey(inputKeyMaterial: SymmetricKey(data: Data(n.utf8)), salt: Data(id.utf8), info: Data("klassentresor-notschluessel".utf8), outputByteCount: 32) }
    static func zu(_ d: Data, _ k: SymmetricKey, _ id: String, _ art: String) throws -> Data { guard let c = try AES.GCM.seal(d, using: k, authenticating: Data((id + "|" + art).utf8)).combined else { throw Hinweis("Verschlüsseln fehlgeschlagen.") }; return c }
    static func auf(_ d: Data, _ k: SymmetricKey, _ id: String, _ art: String) throws -> Data { try AES.GCM.open(AES.GCM.SealedBox(combined: d), using: k, authenticating: Data((id + "|" + art).utf8)) }
    static func roh(_ k: SymmetricKey) -> Data { k.withUnsafeBytes { Data($0) } }

    static func neu(passwort: String) throws -> (Huelle, SymmetricKey, String) {
        var h = Huelle(); let dek = SymmetricKey(size: .bits256), n = try neuerNotschluessel()
        try passwortSetzen(&h, dek, passwort); h.rec = try zu(roh(dek), ausNotschluessel(n, h.id), h.id, "rec"); return (h, dek, n)
    }
    static func passwortSetzen(_ h: inout Huelle, _ dek: SymmetricKey, _ p: String) throws { guard p.count >= 12 else { throw Hinweis("Das Passwort braucht mindestens 12 Zeichen.") }; h.salz = try zufall(16); h.runden = 600_000; h.pw = try zu(roh(dek), ausPasswort(p, h.salz, h.runden), h.id, "pw") }
    static func mitPasswort(_ h: Huelle, _ p: String) throws -> SymmetricKey { guard !p.isEmpty else { throw Hinweis("Gib dein Passwort ein.") }; let k = try ausPasswort(p, h.salz, h.runden); guard let d = try? auf(h.pw, k, h.id, "pw") else { throw Hinweis("Das Passwort stimmt nicht.") }; return SymmetricKey(data: d) }
    static func mitNotschluessel(_ h: Huelle, _ s: String) throws -> SymmetricKey { guard let d = try? auf(h.rec, ausNotschluessel(s, h.id), h.id, "rec") else { throw Hinweis("Der Wiederherstellungsschlüssel stimmt nicht.") }; return SymmetricKey(data: d) }

    // Touch ID: privater Schlüssel liegt in der Secure Enclave und gibt nur nach Fingerabdruck ein Ergebnis heraus
    static func verpacke(_ dek: SymmetricKey, fuer p: P256.KeyAgreement.PublicKey, id: String) throws -> (gegen: Data, dek: Data) { let e = P256.KeyAgreement.PrivateKey(); return (e.publicKey.x963Representation, try zu(roh(dek), gemeinsam(e.sharedSecretFromKeyAgreement(with: p), id), id, "touch")) }
    static func gemeinsam(_ s: SharedSecret, _ id: String) -> SymmetricKey { s.hkdfDerivedSymmetricKey(using: SHA256.self, salt: Data(id.utf8), sharedInfo: Data("klassentresor-touchid".utf8), outputByteCount: 32) }
    static var touchMoeglich: Bool { SecureEnclave.isAvailable && LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) }
    static func touchAnlegen(_ dek: SymmetricKey, id: String) throws -> TouchDatei {
        guard let a = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, [.privateKeyUsage, .biometryCurrentSet], nil) else { throw Hinweis("Touch ID lässt sich hier nicht einrichten.") }
        let k = try SecureEnclave.P256.KeyAgreement.PrivateKey(accessControl: a); let w = try verpacke(dek, fuer: k.publicKey, id: id)
        return TouchDatei(id: id, schluessel: k.dataRepresentation, gegen: w.gegen, dek: w.dek)
    }
    static func touchOeffnen(_ t: TouchDatei) throws -> SymmetricKey {
        let c = LAContext(); c.localizedReason = "den Klassentresor öffnen"
        let k = try SecureEnclave.P256.KeyAgreement.PrivateKey(dataRepresentation: t.schluessel, authenticationContext: c)
        return SymmetricKey(data: try auf(t.dek, gemeinsam(k.sharedSecretFromKeyAgreement(with: P256.KeyAgreement.PublicKey(x963Representation: t.gegen)), t.id), t.id, "touch"))
    }
}
