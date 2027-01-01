# App-Symbole

Jedes Tool und jedes Spiel hat ein eigenes App-Symbol (Browser-Tab und Home-Bildschirm).

**Neues Tool:** in `motive.py` eine Funktion `@m('<slug>')` ergänzen, dann

    pip install playwright pillow fonttools brotli
    python3 tools/grafiken/app-icons/bauen.py <slug>

Das zeichnet `assets/app-icons/svg/<slug>.svg` und die PNGs (512, 192, 180, 32), trägt die Symbole in den `<head>` ein und legt `<slug>.webmanifest` an. Danach das Bild in 512 und 32 px ansehen. `tools/check-site.js` meldet einen Fehler, wenn ein Symbol fehlt.

**Gestaltung:** ein großes Motiv, das das Tool sofort erklärt, mittig mit Luft zum Rand; kräftiger Verlauf als Grund (`bg`), Licht von oben, weicher Schatten (`sh`), vollflächig ohne runde Ecken. Höchstens ein kurzer Text (Zahl, Zeichen). Keine Emojis, keine fremden Logos oder Figuren. Rechte Winkel mit `rw` (Viertelkreis mit Punkt). Nicht zweimal dasselbe Motiv. Bausteine wie Lupe, Blatt, Buch, Würfel, Münze, Stift, Sprechblase stehen in `formen.py`.

Die älteren Freizeit-Symbole (Kart Krawall, Noppenbach …) sind eigene SVG-Dateien in `assets/app-icons/svg/` ohne Eintrag in `motive.py`. Die Vereins-Apps mit HSG-Wappen behalten ihre Symbole im eigenen Ordner.
