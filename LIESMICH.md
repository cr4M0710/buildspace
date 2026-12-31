# Lichtsprung

Mac-App (ab macOS 14) für die Menüleiste: Fotos und Dateien vom iPhone über den Bildschirmrand auf den Mac ziehen. Das iPhone braucht keine App, es öffnet per QR-Code eine Seite, die der Mac im WLAN bereitstellt.

- `web/licht.js` Effekte für beide Geräte (Regenbogen, Portal, Vulkan, Handball) · `web/handy.html` iPhone-Seite · `web/mac.html` durchsichtige Bühne auf dem Mac
- `quelle/Server.swift` Webseite, Leitung (WebSocket), Dateiannahme · `Buehne.swift` Fenster über dem Bildschirm · `Zentrale.swift` Einstellungen und Ablauf · `Fenster.swift` Einstellungen · `Probelauf.swift` Prüfung (`--probelauf <Ordner>`)
- Neuer Effekt: Name in `EFFEKTE` (Server.swift, licht.js) und `NAMEN` (handy.html), Zeichnung in `kulisse`, Bahn in `bahn`, Vorschaubild in `web/vorschau/`.
- Neue Version: `quelle/Info.plist` hochzählen und auf `lichtsprung-bau` pushen. Die Action legt `Lichtsprung.zip` und `fotos/` auf dem Zweig ab. Danach die ZIP auf `main` als `downloads/lichtsprung-mac.zip` übernehmen und Version und Größe in `PROGRAMS` (`app.js`) anpassen.
- Die Übertragung im WLAN ist mit einem Code geschützt, aber nicht verschlüsselt (http).
- Nicht automatisch geprüft: Bedienung mit dem Finger auf einem echten iPhone, Firewall-Nachfrage.
