# Dockinseln und Kachelfeld

Zwei Mac-Apps (ab macOS 14, Liquid Glass ab macOS 26), Swift ohne Abhängigkeiten.

- **Dockinseln** (`dockinseln/`): beliebig viele schwebende Docks. `Modell.swift` Inhalte und Speichern · `Insel.swift` eine Insel: Zeichnen, Lupe, Ziehen, Menü, Effekte · `Fenster.swift` Einstellungen · `main.swift` Start, Abgleich mit den Bildschirmen, Probelauf
- **Kachelfeld** (`kachelfeld/`): App-Übersicht als Launchpad-Ersatz. `Modell.swift` Apps suchen, Seiten, Ordnen, Rechner · `Feld.swift` Vollbild-Ansicht · `Fenster.swift` Einstellungen · `main.swift` Start, Kürzel, Ecke, Trackpad-Geste, Probelauf
- **Gemeinsam** (`gemeinsam/`): Federn und Lupe, Symbolstile, Speichern, Bedienelemente, Probe-Werkzeug
- Push auf `inselfeld-bau` baut beide, bedient sie mit nachgespielter Maus und legt `*.zip` und `fotos/` ab. Ergebnis in `fotos/<App>/protokoll.txt`.
- Nicht automatisch geprüft: echte Trackpad-Geste, mehrere Bildschirme, Zähler, 120 Hz.
