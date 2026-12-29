# Grafiken der Flächen- und Körper-Werkstatt

Die Bilder in `assets/flaechen-koerper/` sind eigene 3D-Bilder, gerendert mit Blender (Cycles) als Python-Paket: `pip install bpy brotli fonttools pillow numpy`.

1. Ordner nach `/home/claude/render/` kopieren (die Skripte nutzen diesen Pfad) und dort arbeiten.
2. `python3 etiketten.py` zeichnet Etiketten, Lineal und Karopapier.
3. `python3 objekte.py <wuerfel|saft|sandwich|dose|kerze|waffel|orange> .8`, `python3 koerper.py 1`, `python3 flaechen.py 1` (die Zahl ist die Bildgröße, `.4` reicht zum Testen).
4. `python3 webp.py` blendet die Schatten am Rand aus und speichert als WebP.
