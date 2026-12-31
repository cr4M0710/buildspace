# Randnotiz

Mac-App (ab macOS 14): Notizen als farbige Reiter am Bildschirmrand. Auf buildspace unter „Programme“ (`PROGRAMS` in `app.js` auf `main`).

- `quelle/Kern.swift` Notizen, Zeitangaben, Rechnen, Zusammenführen (ohne Oberfläche) · `Ablage.swift` Verschlüsselung, Einstellungen · `Editor.swift` Schreibfeld · `Rand.swift` Reiter und Mausverfolgung · `Karte.swift` Notizkarte · `Dienste.swift` Diktat, Kurzbefehle · `Abgleich.swift` Apple Notizen und Erinnerungen · `Fenster.swift` Suche und Einstellungen
- `--selbsttest` prüft den Kern, `--probelauf <Ordner>` bedient die App mit Maus und Tastatur und fotografiert sie.
- Neue Version: `quelle/Info.plist` hochzählen und auf `randnotiz-bau` pushen. Die Action legt `Randnotiz.zip` und `fotos/` auf dem Zweig ab. Danach die ZIP auf `main` als `downloads/randnotiz-mac.zip` übernehmen und Version und Größe in `PROGRAMS` anpassen.
- Nicht automatisch geprüft: Diktat, Abgleich mit echten Apple-Apps, Beamer-Erkennung.
