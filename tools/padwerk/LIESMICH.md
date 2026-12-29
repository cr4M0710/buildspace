# Padwerk

Mac-App (ab macOS 14): Taste halten, und das Trackpad wird zum Bedienfeld mit Reglern, Tasten und gezeichneten Formen.

- `quelle/` Swift: `Kern.swift` (Zonen, Gesten, Formerkennung, ohne Mac-Teile), `Mac.swift` (Trackpad über das private MultitouchSupport, Tastenwächter, Haptik, Ton), `Aktionen.swift`, `Anzeige.swift`, `main.swift` (App und Fenster), `Selbsttest.swift`, `Probelauf.swift`
- `ui/` Einstellungsfenster (HTML im WKWebView). `daten.js` = alle Aktionen, Regler, Formen, Vorlagen und die Prüfung der Konfiguration. Neue Aktion: dort eintragen und in `Aktionen.swift` ausführen.
- `test/ansicht.py <Ordner>` bedient und fotografiert das Fenster im Browser, `test/daten.mjs` prüft Vorlagen.

**Neue Version:** `quelle/Info.plist` hochzählen, auf dem Zweig `padwerk-bau` pushen. Die Action „Padwerk bauen“ baut und prüft auf einem echten Mac und legt `downloads/padwerk-mac.zip` auf dem Zweig ab. Danach nach `main` übernehmen und Version und Größe in `PROGRAMS` (`app.js`) anpassen.

Die App ist nicht bei Apple beglaubigt: beim ersten Start „Dennoch öffnen“, nach jedem Update die Bedienungshilfen neu freigeben.
