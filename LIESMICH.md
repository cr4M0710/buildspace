# Dockwerk

Mac-App (ab macOS 14, Liquid Glass ab macOS 26): eigene Dock-Leiste mit Widgets, Räumen und Lupe. Kann Apples Dock ersetzen.

- `quelle/Anordnung.swift` Federn und Lupe (reine Rechnung) · `Modell.swift` Inhalte, Räume, Vorlagen, Speichern · `Leiste.swift` Fenster, Zeichnen pro Bild, Ziehen, Klicks, Ablegen · `Zentrale.swift` Bildschirme, Räume nach Zeit, Ausweichen · `Widgets.swift` Widgets in der Leiste · `Blase.swift` Karten darüber · `Daten.swift` Messwerte, Wetter, Musik, Kalender, Fokus, Schulstunden · `Klang.swift` Hintergrundklänge · `AppleDock.swift` Apples Dock ausblenden, zurückholen, Wächter-Prozess · `Fenster.swift` Galerie und Einstellungen
- Neues Widget: `Art` ergänzen (Titel, Größen, Stile), Ansicht in `WidgetSicht`, Karte in `BlasenInhalt`, Eintrag in `GalerieS.gruppen`. Knöpfe im Widget nur über `zonen(_:)`.
- `--selbsttest` prüft die Rechnung, `--probelauf <Ordner>` bedient die App und fotografiert sie. Ergebnis in `fotos/protokoll.txt`.
- Neue Version: `quelle/Info.plist` hochzählen und auf `dockwerk-bau` pushen. Die Action legt `Dockwerk.zip` und `fotos/` auf dem Zweig ab. Danach die ZIP auf `main` als `downloads/dockwerk-mac.zip` übernehmen und Version und Größe in `PROGRAMS` (`app.js`) anpassen.
- Nicht automatisch geprüft: echte Musik-Apps, Kalender und Erinnerungen, Zähler, mehrere Bildschirme, 120 Hz.
