# CLAUDE.md – buildspace

Persönliche Sammlung von Marc Stroh (Lehrer an einer IGS in Hessen, Mathematik, Arbeitslehre & Gesellschaftslehre, Jg. 5–10; Handball bei der HSG Wettenberg). Live unter https://buildspaceos.de (GitHub Pages, Branch `main`).

Reines HTML/CSS/JS, **kein Framework, kein Build-Schritt**. Was im Repo liegt, ist sofort die Website.

## Aufbau

- `index.html` – Startseite, lädt `posts-data.js` und danach `app.js`
- `posts-data.js` – **die** Liste aller Beiträge (`const posts = [ … ]`). Jede Karte auf der Seite kommt von hier.
- `app.js` – Routing, Seitenleiste (Menü, Suche, Einstellungen), Ordner-Navigation, Übersetzungen (`I18N`)
- `protect.js` – Login/Schutz für Classroom Management (Firebase)
- `style.css` – Design v4 (Abschnitt „v4“ am Ende gilt): Glas nur für schwebende Bedienelemente (Leiste, Seitenleiste, Suche), Inhalte auf deckenden Flächen (`--card`, `--line`), Überschriften in Familjen Grotesk, eine Markenfarbe `--tone`. Der Kopf der Startseite bleibt bewusst im alten Look (Glaskarte, gezeichneter Schriftzug aus `hero-draw.js`; Marc möchte ihn so behalten). Das Planeten-Bild steht fest hinter den Inhalten und wird beim Scrollen schwächer, auf Unterseiten nur schwach im Nachtmodus (`space.js`); `stars.js` malt die Sternschnuppen
- **Abschnittswechsel** (`style.css` ganz unten „Horizonte“, `space.js`): Promptlabor, Kontakt und Newsletter liegen auf eigenen gewölbten Flächen mit leuchtender Kante; die Kante geht beim Scrollen auf (`--auf`), Farbe je Bereich über `--grund`, hellste Stelle über `--licht`
- **Karten mit Vorschaubild**: `renderPostList` zeigt `assets/newsletter/previews/<slug>.jpg` (entsteht automatisch per GitHub Action); fehlt das Bild, erscheint das `emoji` des Eintrags
- **Aussehen & Rand-Leiste** (`app.js`: `applyLook`, `renderRail`; `style.css` ganz unten): Einstellungen › Aussehen speichert Glas-Unschärfe, Deckkraft, Abdunklung, Akzentfarbe, Sternschnuppen, Bewegung und „Leiste am Rand“ unter `myhome_look`. Das kleine Skript im `<head>` von `index.html` wendet dieselben Werte vor dem ersten Bild an – bei Änderungen beide Stellen anpassen. Die Rail (links, iPhone unten) klappt per oberstem Knopf die volle Seitenleiste auf.
- **Orbi** (Maskottchen): `orbi-figur.js` zeichnet die Figur live in 3D (WebGL-Shader, durchsichtiger Hintergrund, keine Bibliothek; Gesten `winken`, `huepfen`, `nicken`, `suchen`), `orbi.js` setzt sie in Willkommensfenster, Ecke und Tool-Finder. Der Finder schlägt automatisch Schul-Tools aus `posts-data.js` nach Jahrgang, Fach und Art vor; bei neuen Tools ist nichts einzutragen. Ersatzbild ohne WebGL: `assets/orbi/orbi.webp`; die alten Clips in `assets/orbi/*.mp4` werden nicht mehr benutzt
- `glas-linse.js` – Liquid-Glass-Linse der Leiste nach dem Vorbild der iOS-Tableiste (Symbole als Textur, WebGL-Brechung). Tippen: Kapsel gleitet sofort und dunkel in rund 0,3 s zum Ziel, der Eintrag öffnet erst beim Ankommen (sonst ruckelt es durch den Seitenaufbau); Halten/Ziehen: klare, abgehobene Linse; `liquid-nav.js` macht Hinweisschilder, Hover und das Aufklappen der Seitenleiste
- **Handball-Apps** (`hallendienst/`, `strafenkasse/`, `kabine/`): gemeinsamer Auftritt in `handball-look.css` (überschreibt nur das Aussehen, nur Bildschirm) und `handball-look.js` (hängt `glas-linse.js` an die Leiste unten). Emojis bleiben dort bewusst Emojis (Marcs Wunsch), nicht durch Liniensymbole ersetzen. Aussehen dort ändern, nicht in den drei Apps einzeln. Zähler an der Leiste: `.badge`, Beschriftung: `.nav-name`
- **Handball-Anzeigetafel** (`handball-anzeigetafel.html`): von Hand geschrieben, ohne Framework. Drei Bereiche: Handballspiel (`M`), Punktetafel für 2–6 Teams mit Timer (`T`) und Turnierplaner (`TU`, Liste `TL`; Spiele verweisen auf Team, Tabellenplatz oder Sieger/Verlierer eines anderen Spiels, `team_` löst das auf; `planBauen` erzeugt den Zeitplan). Die Startkarten zeigen ohne laufendes Spiel überall 0, keine Beispielstände (Marcs Wunsch). Uhren rechnen mit der echten Uhrzeit (`uhrMs`), Zeitstrafen ergeben sich aus Verlauf und Spieluhr (`strafen`). Speicherplätze in `K` nicht umbenennen, dort liegen gemerkte Kader. **Liste scannen** (`fScan`, `aufbereiten`, `lesen`, `listeDeuten`): Foto oder PDF wird auf dem Gerät gelesen, Texterkennung liegt in `assets/ocr/` (Tesseract, lädt erst beim Scannen), danach prüft man die Zeilen und übernimmt sie nach Nummer sortiert
- **Hallenplan-Vorlagen** (`lib()` in `hallenplan.html`): Aufstellungen und Spielzüge sind fachlich abgeglichen (6:0 in der Mitte am engsten, KM in der Lücke zwischen Innen- und Halbverteidigung, HR steht gegen RL). Abwehr im Spielzug mitbewegen: dritter Eintrag je Schritt in `chain` (`{HL:[x,y]}`). Niemand steht im 6-m-Raum
- `flott.js` – hält 3D-Spiele flüssig (siehe „Tempo“)
- `tools/check-site.js` – Link-Prüfer (siehe „Vor dem Abschluss prüfen“); `sw.js` cacht alle Tool-Seiten aus `posts-data.js` automatisch für offline
- Tool-/Spielseiten liegen als einzelne `.html`-Dateien **im Root** (z. B. `hallenplan.html`, `minigolf-winkel.html`). `protect.js` baut auf jeder Tool-Seite automatisch Zurück-Link, „QR-Aushang“ und „Für Lernende freigeben“ ein.

## Standardaufgabe: neues Tool / neuen Beitrag einstellen

Wenn Marc „stell das auf buildspace“, „neues Tool“ o. Ä. schreibt, immer alles erledigen:

0. **Mindeststandard** beachten (Abschnitt „Mindeststandard für Tools“).
1. **HTML-Datei anlegen** im Root, Dateiname = kurzer Slug, Kleinbuchstaben, Bindestriche, keine Umlaute (`bruch-memory.html`).
2. **Button-Muster**: im `<head>` `<script src="knopf.js"></script>` einbinden und Buttons mit `data-knopf`/`data-knopf-warum` markieren (siehe „Button-Muster“).
3. **Freigabe-Schutz einbauen**: vor `</body>` der neuen Seite `<script defer data-category="schule" src="protect.js"></script>` einfügen (`data-category` = `category` des Eintrags). Nur so gilt die zeitlich begrenzte Freigabe für Lernende („Für Lernende freigeben“, Kursmappe) auch auf der Tool-Seite und läuft automatisch ab. Externe Links sind davon ausgenommen. Trägt der Eintrag das Tag `vertretung`, den Dateinamen zusätzlich in `VERTRETUNG_FILES` in `protect.js` eintragen. Ist es ein Mehrspieler-Spiel (PeerJS), den Dateinamen zusätzlich in `MULTIPLAYER_FILES` eintragen – dort erscheint statt Login der Ein-Klick „Mitspielen“ (gilt nur für diese Seite und diesen Tab).
4. **Anleitung einbauen** (Schul-Tools): vor dem `protect.js`-Tag eine kurze Einführung mit 4–7 Schritten ergänzen, die die wichtigsten Bereiche markiert:
   ```html
   <script>window.TOUR = { steps: [
     { title: "Willkommen", text: "<p>Was das Tool macht.</p>" },
     { sel: "#startBtn", title: "Starten", text: "<p>…</p>" },
     { sel: "button.mode", has: "Allein", title: "Allein spielen", text: "<p>…</p>" }
   ]};</script>
   <script defer src="tour.js"></script>
   ```
   `tour.js` startet beim ersten Besuch automatisch (einmal pro Gerät), lässt sich überspringen und hängt oben rechts einen „?“-Knopf an. Felder und Optionen (`has`, `click`, `pos`, `btnStyle`, `button`) stehen oben in `tour.js`. Selektoren müssen auf dem Startbildschirm sichtbar sein, sonst erscheint der Schritt mittig.
5. **App-Symbol erstellen** (immer): Motiv in `tools/grafiken/app-icons/motive.py`, dann `python3 tools/grafiken/app-icons/bauen.py <slug>` (siehe „Zum Home-Bildschirm hinzugefügt“).
6. **Eintrag in `posts-data.js` ergänzen** – ans **Ende** des Arrays anhängen, im selben Format wie die bestehenden Einträge (3 Leerzeichen Einrückung, doppelte Anführungszeichen, Komma nach jedem Objekt).

### Felder eines Eintrags

```js
   {
    title: "Bruch-Memory",
    excerpt: "Ein Satz, was das Tool macht.",
    date: "JJJJ-MM-TT",          // heutiges Datum
    category: "schule",
    subcategory: "mathematik",
    url: "bruch-memory.html",
    emoji: "🧩",
    tags: ["spiel", "partnerarbeit"],
    titleEn: "Fraction Memory",
    excerptEn: "One sentence in English."
   },
```

- `category` / `subcategory` – nur diese Werte:
  - `schule` → `mathematik` | `arbeitslehre` | `gesellschaftslehre` (Politik & Wirtschaft, Erdkunde, Geschichte) | `faecheruebergreifend` (= „Classroom Management“) | `weiterefaecher` | `sonstiges`
  - `handball` → `verein` | `jugend` | `hallendienst` | `training`
  - `freizeit` → `subcategory: null`
- `tags` (optional, werden als Filter-Chips über der Liste jedes Fachs/Ordners angeboten – ab 5 Beiträgen; Gruppen ODER, zwischen Gruppen UND). Nur diese Werte (Reihenfolge: Art, Thema, Sozialform, Einsatz, Jahrgang):
  - Art: `spiel` | `tool`
  - Thema: Mathematik `zahlen` `bruchrechnung` `prozent` `gleichungen` `funktionen` (inkl. Koordinaten) `geometrie` `kopfrechnen` `wahrscheinlichkeit`; Arbeitslehre `berufsorientierung` `wirtschaft` `werkstatt` `ernaehrung` `ki` `projektarbeit`; Fächerübergreifend `organisation` `raetsel` (+ `ki`, `projektarbeit`); Gesellschaftslehre `politik` `erdkunde` `geschichte`; Weitere Fächer `geschichte` `naturwissenschaften` `sprachen`
  - Sozialform: `einzelarbeit` | `partnerarbeit` | `gruppenarbeit`
  - Einsatz: `mehrgeraete` (Seite steht in `MULTIPLAYER_FILES`), `klassenquiz` (Host zeigt Aufgaben am Beamer), `vertretung` = ohne Lehrkraft selbsterklärend nutzbar
  - Jahrgang: `jg5`–`jg10`, jedes Schul-Tool bekommt sie. Ein Tool darf **mehrere** Jahrgänge tragen und erscheint dann bei jedem davon; im Zweifel lieber einen Jahrgang mehr. Reine Lehrkraft-Werkzeuge (z. B. KI-Guide, Kurse & Projekte) und Freizeit/Handball bleiben ohne Jahrgang.
  - Neue Tags: Label in `I18N.<sprache>.tagLabels` und Gruppe in `TAG_GROUPS` (app.js) sowie `KNOWN_TAGS` in `tools/check-site.js` ergänzen.
- `folder` (optional): legt den Beitrag in einen Ordner **innerhalb** des Unterordners, z. B. `folder: "unterrichtsmaterialien"` unter Schule → Mathematik (dritte Ebene, siehe `renderSubfolderContent` in `app.js`; neue Ordner-Namen in `I18N.subfolders` eintragen). Beiträge mit `folder` erscheinen nicht in der Hauptliste des Unterordners, sondern nur im Ordner. Der Ordner „Unterrichtsmaterialien“ ist passwortgeschützt (nur voller Zugang): Beiträge darin tragen `gate: "material"` und `data-category="material"` im `protect.js`-Tag (siehe `GATED_FOLDERS` in `app.js`, `LABELS` in `protect.js`).
- `curriculum` (optional): verknüpft einen Beitrag mit einem Kapitel/Thema der interaktiven Curricula; er erscheint dort automatisch als Link (Feld wird beim Laden aus `posts-data.js` gelesen). Format `"<fach>:<id>"`, mehrere als Liste. Mathematik: `"mathematik:j6-k3"` (IDs = `id` der Kapitel in `kerncurriculum-mathematik.html`); Unterrichtseinheiten `ue-*.html` im Ordner „Unterrichtsmaterialien“ werden auch ohne Feld zugeordnet, wenn im `excerpt` „Kerncurriculum Kapitel N“ steht und genau ein Jahrgangs-Tag gesetzt ist. Gesellschaftslehre: `"gesellschaftslehre:j5-schule"` (IDs der Themen im JSON-Block `gldata` in `kerncurriculum-gesellschaftslehre.html`: j5-schule, j5-orientierung, j5-fruehzeit, j5-de-eu, …); SOL-Lernpfade heißen `sol-*.html` und erscheinen dort als „SOL ✓“.
- `related` (optional): Liste von `url`-Werten anderer Einträge, die **auf jeden Fall** unter „Passt dazu“ erscheinen sollen (gilt in beide Richtungen, nur Schul-Tools), z. B. `related: ["bruch-werkstatt.html"]`. Nur nötig, wenn Tags/Titel die Verbindung nicht hergeben.
- `titleEn` / `excerptEn` immer mitliefern.
- `featured: true` hat seit dem Liquid-Glass-Umbau keine sichtbare Wirkung mehr (Bereich „Empfohlen“ und Tag-Filter wurden entfernt); nicht setzen.
- Externe Links: `url` ist die volle https-Adresse, im `excerpt` am Ende „(Externe Seite, …)“ vermerken.

Ist Kategorie oder Jahrgang unklar, kurz nachfragen statt raten.

## „Passt dazu“ – automatische Verknüpfung der Tools (`verwandt.js`)

Jedes **Schul-Tool** ist automatisch mit allen dazu passenden Schul-Tools verlinkt (**nicht** im Bereich Freizeit und Handball – dort weder Knopf noch Verlinkung): `protect.js` lädt auf jeder Tool-Seite `verwandt.js` nach (nicht auf der Startseite, nicht bei `?embed=1`). Das Skript liest `posts-data.js` und zeigt einen Knopf **„Passt dazu“** (unten rechts über QR-Aushang/Freigeben, blendet sich mit ihnen aus). Ein Tipp öffnet das passende Tool **im aktuellen Tool** (eingebettet, Stand bleibt erhalten), „Ganz öffnen“ wechselt hinüber. Freigaben (Kategorie, Kursmappe, Vertretung) und `gate` werden beachtet.

Zuordnung (Punkte, siehe `score` in `verwandt.js`): gemeinsame Thema-Tags, gleiches `curriculum`-Kapitel, gleiches Fach/Ordner, passende Jahrgänge, gleiche Art/Einsatz, ähnliche Titelwörter, `related`. Nur innerhalb von Schule.

**Bei jedem neuen Tool:** nichts extra einbauen – es reicht ein sauberer Eintrag in `posts-data.js` mit **Thema-Tags, Jahrgängen und ggf. `curriculum`**, dann erscheint das Tool automatisch in allen passenden Tools und umgekehrt. Danach kurz prüfen, ob die Liste stimmt (z. B. im Browser `BuildspaceVerwandt.list()` auf der neuen Seite); fehlt eine sinnvolle Verbindung, `related` ergänzen. Abschalten für eine Seite: `data-verwandt="0"` am `protect.js`-Tag (eigener Knopf dann mit `BuildspaceVerwandt.open()`).

## Button-Muster (`knopf.js`)

Jede Seite lädt im `<head>` (nicht `defer`) `<script src="knopf.js"></script>` (Unterordner: `../knopf.js`). Das Skript gibt Buttons die vereinbarten Muster – **nur dort, wo sie dem Nutzer wirklich helfen**: Ladekreis → Haken (dauernde Aktionen wie Cloud-Speichern, Export), Halten zum Bestätigen (Unumkehrbares; ersetzt die Ja/Nein-Abfrage), Wischen zum Bestätigen (Geld/Strafen buchen), Wackeln bei Fehler (falsche Antwort, falscher Code), Herz-Pop (Favorit), Wächst in den nächsten Screen (View Transitions), „Kopiert“ mit Haken, gesperrter Button sagt beim Antippen, was fehlt, federnder Schalter. Animationen max. ca. 0,5 s mit Federkurve, „Bewegung reduzieren“ wird beachtet, Tippflächen werden auf 44 × 44 pt erweitert. **Keine Haptik, kein Liquid Glass** (bewusst so entschieden).

**Bei jedem neuen Tool:** `knopf.js` einbinden und passende Buttons markieren:
- `data-knopf="laden"` · `"halten"` · `"wischen"` · `"pruefen"` · `"herz"` · `"wachsen"` · `"schalter"` · `"kein"` (abschalten)
- Gesperrte Buttons: `data-knopf-warum="Wähle zuerst ein Thema."` – der Button bleibt antippbar und zeigt den Text.
- Automatisch erkannt (nichts zu tun): Kopieren (sobald die Seite etwas in die Zwischenablage legt), Buttons „Prüfen“/„Antwort abgeben“/„Beitreten“, `data-fav`, Hell/Dunkel (`#themeBtn`, `#theme-btn`) und Ton-Knöpfe, Checkbox-Schalter (`.switch`, `.toggle` …).
- Bestehende Seiten: Zuordnungen stehen in `REGELN` in `knopf.js` (Datei → Selektor → Muster). Bei „halten“ wird ein `confirm()` oder ein eigenes Ja/Nein-Fenster der Seite automatisch bestätigt; Seiten, die „Nochmal tippen“ verlangen, bekommen `{ taps: 2 }`.

## Zum Home-Bildschirm hinzugefügt

Liegt ein einzelnes Tool als App auf dem Home-Bildschirm, blendet `knopf.js` die Website-Extras aus (Zurück, QR-Aushang, Freigeben, Bewertung, „Passt dazu“). Wer die buildspace-Startseite als App nutzt, behält sie. Neue Website-Extras dort (`bs-app-css`) ergänzen. **Jedes Tool und jedes Spiel hat ein eigenes, hochwertiges App-Symbol** (Marcs Vorgabe, auch für alle neuen, ohne Nachfrage): Motiv in `tools/grafiken/app-icons/motive.py` ergänzen, `python3 tools/grafiken/app-icons/bauen.py <slug>` zeichnet SVG und PNGs nach `assets/app-icons/`, trägt sie in den `<head>` ein und legt `<slug>.webmanifest` an; danach in 512 und 32 px ansehen. Gestaltungsregeln in `LIESMICH.md` daneben. `check-site.js` meldet fehlende Symbole als Fehler. Ändert sich der Inhalt eines Tools stark, das Symbol mit anpassen. Ausnahmen mit eigenem Symbolordner: Vereins-Apps (HSG-Wappen) und Geoheft.

## Mehrere Geräte in einer Lobby (`lobby.js`)

Marc möchte, dass bei den Spielen in **Freizeit** jeder am eigenen Gerät in derselben Lobby mitspielen kann. Für neue Spiele (und alte ohne eigenen Online-Teil) gibt es dafür `lobby.js`: Raumcode, QR-Code, Link `?raum=CODE`, Spitzname, Spielerliste, Teams, Host-Einstellungen, Nachzügler, automatisches Wiederverbinden, Raum-Menü im Spiel. PeerJS lädt erst beim Öffnen eines Raums. Aufbau und Funktionen stehen oben in der Datei; Beispiele: `lueckenlos.html` (Rennen mit durchscheinenden Mitspielern), `sprudelsturm.html` (Echtzeit, Klasse `Net`).
- Im `<head>` `<script src="lobby.js"></script>`, Seite in `MULTIPLAYER_FILES` (`protect.js`), Tag `mehrgeraete`.
- Der Host ist die Zentrale und entscheidet (Ergebnis, Schaden, Punkte); Nachrichten von anderen Geräten immer prüfen, Namen nur als Text ausgeben, einzelne Nachrichten unter 16 KB.
- Ohne `lobby.js` muss das Spiel allein weiterlaufen (`window.BuildspaceLobby ? … : null`).
- Testen mit mindestens drei Browser-Fenstern: beitreten, Runde zu Ende spielen, Gerät neu laden, Host schließt den Raum.
- Eigene, ältere Online-Teile haben: Nachtwache (bis 4), Pummelparty, Kart Krawall, Blockwerk, Jelly Rush, Turnier-Arena, Spielesalon, Hitwerk.

## Gemeinsamer Look für Grafiken (`szene.js` 3D, `stil.js` 2D, `koerper.js` Geometrie)

Damit Spiele und Tools nicht aus einzelnen flachen Teilen bestehen, gibt es drei gemeinsame Stil-Dateien (wie `knopf.js` als lokale Datei eingebunden; `tools/schulspace.py` bettet sie ein):
- **`szene.js`** (Three.js ab r128, nach `three.min.js` laden): `BuildspaceSzene.aufwerten(renderer, scene, { himmel, boden: statischeMeshes, schattenRadius })` nach dem Aufbau der Welt, pro Bild `look.update(figur.position)`. Bringt Umgebungslicht, ACES-Filmlook, weiche Schatten, Bodenverdunkelung, Vignette; `BuildspaceSzene.rundbox()`/`kapsel()` für runde Figuren. Beispiel: `schokoladenfabrik.html`.
- **`stil.js`** (SVG, im `<head>`): `BuildspaceStil.f('schatten' | 'schatten-klein' | 'anheben')` als Filter-Attribut, `fill="url(#bs-papier) #fff"`, `BuildspaceStil.verlauf(farbe, cx, cy, r)` für Flächen, `url(#bs-glanz)` über Griffen, Klasse `bs-buehne` für den Zeichen-Container. Immer mit Rückfall schreiben (`const BS=window.BuildspaceStil||null, SF=n=>BS?BS.f(n):''`), damit die Seite ohne die Datei flach weiterläuft. Beispiel: `winkelwerkstatt.html`.
- **`koerper.js`** (SVG, im `<head>`): zeichnet geometrische Körper (Quader, Prisma, Pyramide, Zylinder, Kegel, Kugel, Halbkugel, Würfelbauten) mit Licht, Verläufen, Schatten, verdeckten Kanten und Maßlinien: `K.zeichne(teile, K.passe(teile, kasten, {yaw,pitch} | {schraeg:true}), {farbe, grund, schatten, stil:'druck'})` + `K.mass(…)`; Aufbau steht oben in der Datei. Beispiele: `flaechenwerkstatt.html` (Tab „Körper & Netze“ drehbar, „Volumen füllen“ im Schrägbild), `mathe-warmup-generator.html` (Druck). In den Lernpfaden (`rsa-lernpfad.html`, `mathewettbewerb-lernpfad.html`) stehen die damit erzeugten Zeichnungen fest im HTML. Gesuchte Größen in Aufgabenskizzen immer mit „?“ beschriften, nie den Wert verraten. **Neue Körper nie von Hand zeichnen.**
- **Rechter Winkel** (Marcs Vorgabe, gilt überall: Tools, Spiele, Arbeitsblätter, Spickzettel): immer **Viertelkreis mit Punkt in der Mitte**, nie als kleines Quadrat. Im Raum: `K.rechterWinkel(cam, S, A, B)` aus `koerper.js`; in der Ebene z. B. `ra(…)` in `flaechenwerkstatt.html`.
- **Zeichnungen mit Reglern**: fester Maßstab aus den größten Reglerwerten, nie bei jeder Änderung neu einpassen – sonst sieht es aus, als würden sich andere Seiten mitverändern. Beschriftungen immer nach allen Flächen zeichnen.
- **Flächen- und Körper-Werkstatt** (`flaechenwerkstatt.html`): fünf Hauptbereiche (`#nav`), Unterseiten in `SUBS`, Wechsel mit `geh('<tab>')`. Schalter `#bereich` (Alles / Nur Flächen / Nur Körper, Variable `BER`, Prüfung `hat('koerper')`) filtert Leiste, Start, Üben, Quiz und Arbeitsblatt; `?nur=flaechen` bzw. `?nur=koerper` legt ihn fest und blendet ihn aus. **Keine Emojis** (Marcs Wunsch): Symbole kommen aus dem SVG-Satz am Seitenanfang (`ic('name')`, Lucide). Jede Größe hat überall dieselbe Farbe (`DC`, `.v-a`, `.lbl.d-a`, `.f-a`). Bilder in `assets/flaechen-koerper/` sind eigene Blender-Renderings, Skripte in `tools/grafiken/flaechen-koerper/`; `tools/schulspace.py` bettet sie ein. `koerper-werkstatt.html` leitet nur noch weiter.
- **PDF mit html2canvas**: nur das Blatt kopieren (`ignoreElements`), sonst laufen Stile der Website-Knöpfe hinein und die Schrift ändert sich; Kästchen und Linien nie als CSS-Hintergrundmuster (fehlen im PDF), sondern als SVG oder mit `doc.line` (Beispiel `mathe-warmup-generator.html`).
- **Bei neuen Spielen/Tools mit Grafik** die passende Datei einbinden.

### Spielesalon (`spielesalon.html`)

Regeln und Bots stehen je Spiel in `regGame({ … })` (Zustand als reines JSON), die 3D-Ansicht getrennt davon in `VIEWS3D.<id>` (`build`, `sync` = letzten Zug animieren, `marks` = mögliche Züge, `tap`, `hint`, `win`). `Stage` ist die gemeinsame 3D-Bühne (Licht, Holz/Filz, Kamera, Animationen, Würfel) und regelt die Auflösung selbst, deshalb ohne `flott.js`/`szene.js`. Ohne WebGL oder über Menü › Ansicht läuft alles in 2D (`render`). Neue Spiele: `regGame`, `VIEWS3D`, `MENU_GROUPS` und Vorschaubild `assets/spielesalon/<id>.webp` (640 × 480) ergänzen; jedes Spiel braucht `kurz` (3–4 Sätze Kurzanleitung, stehen im Startfenster und oben in der Anleitung) und `opts` (eigene Einstellungen: `k`, `t`, `d` = Standard, `v` = Werte, `h` = Hilfetext, `main: 1` = immer sichtbar); gewählte Werte kommen in `init(n, o, seed)` an, müssen in den Zustand und für alte Spielstände auch fehlen dürfen. „Wer beginnt“, „Tempo der Bots“ und „Mögliche Züge zeigen“ gibt es für alle automatisch. Züge, die sich nicht aufzählen lassen, prüft `check(S, seat, m)` (Beispiel `steinrummy`: ein Zug ist der ganze Tisch danach, der Entwurf liegt in `SR.ui`). Geschützte Namen nur beschreibend (`sub: 'nach Kniffel-Art'`), eigene Namen und eigene Optik. Punkteblock über `sheet` (Beispiel Wizard). Kartenspiele laufen über `cardTable` (Kartenbilder werden gezeichnet, keine Bilddateien). **Steinrummy muss übersichtlich bleiben** (Marcs Wunsch): Jede Kombination behält ihren Platz (`place` in der 3D-Ansicht), nie den ganzen Tisch neu anordnen; fremde Züge laufen Stein für Stein ab (`zeig`), die Zeile oben (`log`) nennt sie und spielt sie auf Wunsch noch einmal ab. Die früheren Einzelseiten `wizard-kartenspiel.html`, `wizard-scoreboard.html` und `minispiele.html` sind entfernt und leiten nur noch hierher weiter (alte Links und QR-Codes).

### Noppenbach (`noppenbach.html`)

Bausteinabenteuer und Grundlage für weitere Ausbaustufen (Marcs Wunsch). Eigene Marke und eigene Figuren: **keine Namen, Logos oder Minifiguren von Lego** verwenden. Aufbau steht als Kommentar am Anfang des Skripts (Abschnitte 1–15).
- **Steine**: überall dieselbe Angabe `[x, y, z, breite, tiefe, höhe, farbe, art, drehung]` (1 Noppe = 1, Stein = 1,2, Platte = 0,4). Feste Welt über `Welt.b(…)` plus `Welt.fest(…)` für Zusammenstöße, Boden über `Welt.rect/kreis` und `BODEN`, Häuser über `haus({…})`. Verdeckte Noppen fallen automatisch weg.
- **Ablauf**: Alles Bleibende ist ein Ereignis `Spiel.tun('id')`; es wird gespeichert, im Raum geteilt und beim Laden sofort nachgeholt. Neue Aufgaben: Eintrag in `ZIELE`, Wirkung in `E` in `tun`, Id in der Prüfung in `Netz.nachricht`, Rücksetzen in `leeren()`.
- **Neue Inhalte**: Zerlegbares in `FORM` + `Dinge.neu`, Bauhaufen mit `new Bau({ id, l, haufen, box })`, Figuren in `HELDEN`/`LEUTE`/`KOPF`. Reihenfolge von `Dinge` nicht ändern, nur anhängen (Speicherstände).
- **Bild**: eigene Nachbearbeitung und eigene Grafikstufen (`STUFEN`), deshalb ohne `flott.js`/`szene.js`. Prüfen über `window.NOPPEN`.

### Kart Krawall (`kart-krawall.html`)

Objekt `PHY`: Das Reifenmodell (`stepKart`) rechnet Gas, Bremse, Seitenhalt und Drift, Jolt (`assets/jolt/`, 1.1.2, MIT) Federung, Kippen, Sprünge, Stöße und lose Teile. Im Mehrspieler fährt jedes Gerät seine eigenen Karts als Jolt-Fahrzeug, die Karts der anderen sind geführte Körper (`k.pup`). Lädt Jolt nicht, fährt die einfache Physik weiter (`PHY.on` ist dann `false`), beide Wege beim Ändern mitpflegen. Mehrspieler lokal testen: `?net=local` in mehreren Fenstern. `kart-krawall-jolt.html` leitet nur noch weiter.

### Echte Physik für lose Teile (`jolt-welt.js`, Jolt)

**Marcs Vorgabe:** Jolt Physics künftig in allen Spielen und Tools einsetzen, bei denen es sinnvoll ist, also wo in 3D etwas fällt, umkippt, wegfliegt, gestoßen oder zerlegt wird. Nicht bei Brettspielen mit festem Ergebnis, 2D-Tools oder reinen Rundgängen.
- `jolt-welt.js` (Aufbau steht oben in der Datei) kennt kein Three.js: `BuildspaceJolt.welt({ g, hoehe, koerper })` liefert eine Welt mit `teil`, `schieber` (Figuren, Fahrzeuge), `knall`, `schuss`, `schritt`. Boden und Wände entstehen nur dort, wo sich etwas bewegt; ändert sich die feste Welt, `neuBauen()` aufrufen.
- Lädt nebenher (rund 0,9 MB), das Spiel läuft bis dahin und auch ohne Jolt weiter. `assets/jolt/` nie doppelt ablegen.
- Lose Teile sind im Mehrspieler nur Schmuck: Jedes Gerät rechnet sie selbst, Treffer und Punkte dürfen nicht davon abhängen.
- Eingebaut: Kart Krawall (eigenes `PHY`, mit Fahrzeugfederung), Noppenbach (`Teilchen`: Trümmersteine), Sprudelsturm (`Lose`: Dosen, Fässer, Trümmer), Grand Tour Gleiberg (`LOSE`: Mülltonnen, Leitkegel, Kisten am Straßenrand), Kalthafen (`Kram`: Kanister, Eimer, Kartons), Nachtwache (`joltTeil`: Bretter, Splitter), Zufalls-Labor (Objekt `B`: Würfe werden vorausgerechnet und abgespielt; bei Würfel und Münze bestimmt das Modell `VERSUCH` das Ergebnis, beim Quader die Physik).
- Bewusst ohne: Pummelparty (cannon, Würfel und Sumo eigens abgestimmt), Jelly Rush (Host rechnet die Physik für alle), Blockwerk, Spielesalon, Lernspiele ohne bewegte Körper.

## Tempo (`flott.js`, `sw.js`)

- **3D-Seiten (Three.js)** laden direkt nach `three.min.js` `<script src="flott.js"></script>`: misst die Bildrate und senkt bei Ruckeln stufenweise Effekte und Auflösung (nie unter 1 Bildpunkt je CSS-Pixel). Bei Three.js als Modul `BuildspaceFlott.anpassen(renderer)` aufrufen. Prüfen: `BuildspaceFlott.stand()`. Nicht in Spielen, die ihre Auflösung selbst fein regeln (`nachtwache.html`, `sprudelsturm.html`, `spielesalon.html`, `noppenbach.html`).
- **Bibliotheken nie in den `<head>`**, sondern direkt vor das Hauptskript, damit die Oberfläche sofort erscheint. Was nur auf Knopfdruck gebraucht wird (jsPDF, JSZip, html2canvas), mit `async`.
- **`sw.js`** fragt pro Datei nur nach Änderungen (ETag) und liefert Unverändertes aus dem Cache. Bei Änderungen an `sw.js` selbst oder an der `SHELL`-Liste die Versionsnummer in `CACHE` erhöhen; für normale Änderungen ist das nicht nötig.

## Programme zum Herunterladen (`#/programme`)

Eigener Menüpunkt „Programme“ für Programme, die auf dem Computer laufen (nicht im Browser), z. B. Heft2PDF für den Mac. Diese stehen **nicht** in `posts-data.js`, sondern in der Liste `PROGRAMS` in `programme-daten.js` (Felder siehe Kopf der Datei und Heft2PDF-Eintrag, jeweils mit `…En`-Übersetzung). Die Liste zeigt nur kleine Einträge (`kurz`) mit zwei Symbolknöpfen: Anleitung, darunter Download (Marcs Wunsch). Ein Tipp öffnet die Detailseite `#/programme/<id>` (`renderProgram` in `app.js`) mit Bildern zum Durchwischen (`bilder`, 5–7 echte Aufnahmen in `assets/programme/bilder/<id>-N.webp`, 16:10) und ausführlicher Beschreibung (`intro`, `mehr`). Bei neuen Programmen und größeren Versionen beides mitliefern bzw. erneuern; die Aufnahmen kommen aus `fotos/` der Bau-Zweige. Dateien: ZIP und Anleitung (PDF) in `downloads/` (Kleinbuchstaben, z. B. `heft2pdf-mac.zip`), Symbol und Vorschaubild in `assets/programme/`. Bei einer neuen Programmversion ZIP/PDF ersetzen und `version` sowie die Dateigrößen in `PROGRAMS` anpassen. Zum Teilen hat jedes Programm eine eigene Seite `programme/<id>.html` mit Vorschau-Tags (og:image `assets/og/<id>.jpg`, 1200×630), die Besucher per JS nach `#/programme/<id>` weiterleitet; der „Teilen“-Knopf der Karte nutzt sie (`share` in `PROGRAMS`). **Padwerk** (Trackpad-App, Swift) hat seinen Quelltext in `tools/padwerk/`; gebaut wird auf dem Zweig `padwerk-bau` per GitHub Action, siehe `tools/padwerk/LIESMICH.md`. **Randnotiz** (Notizen am Bildschirmrand, Swift) liegt samt Quelltext nur auf dem Zweig `randnotiz-bau`, siehe `LIESMICH.md` dort; die fertige ZIP wird nach `downloads/randnotiz-mac.zip` übernommen. **Lichtsprung** (Fotos vom iPhone auf den Mac werfen, Swift und Web) ebenso auf dem Zweig `lichtsprung-bau`, ZIP nach `downloads/lichtsprung-mac.zip`. **Dockwerk** (Dock mit Widgets, Swift) ebenso auf dem Zweig `dockwerk-bau`, ZIP nach `downloads/dockwerk-mac.zip`. **Kachelfeld** (App-Übersicht wie das Launchpad) und **Dockinseln** (mehrere Docks), beide Swift, zusammen auf dem Zweig `inselfeld-bau`, ZIPs nach `downloads/kachelfeld-mac.zip` und `downloads/dockinseln-mac.zip`.

## Newsletter (`newsletter.html`)

Wöchentlicher Newsletter (So 18 Uhr) mit allen **Schul-Tools**, die neu in `posts-data.js` stehen (Freizeit und Handball bewusst nicht, Marcs Wunsch; `CATEGORIES` in `Code.gs`) – automatisch, nichts zu tun beim Einstellen neuer Tools. Backend: Google Apps Script in Marcs Google-Konto (`tools/newsletter/Code.gs`, Einrichtung `tools/newsletter/ANLEITUNG.md`), Double-Opt-in, Abmeldelink in jeder Mail. Die Web-App-URL steht in `NEWSLETTER_API` in `newsletter.html` **und** im Anmelde-Kasten im Seitenfuß von `index.html` (`#nl-box`, Variable `API`) – beide gleich halten. Beiträge mit `gate` werden nicht verschickt. Unter den neuen Tools steht ein Abschnitt **„Außerdem verbessert“**: Er listet Tool-Seiten, die sich seit dem letzten Versand geändert haben (Fingerabdruck im Blatt „Stand“) **und** zu denen es eine Commit-Nachricht im Format `<Tool-Name>: <was ist neu>` gibt – die Nachricht ist der Text im Newsletter. Deshalb Commit-Nachrichten für Tool-Änderungen so schreiben (z. B. `Bruch-Werkstatt: Schieberegler auch für Division`), verständlich für Lehrkräfte. Technische Sammel-Änderungen über viele Seiten mit `[still]` in der Nachricht kennzeichnen, dann erscheinen sie nicht. Jedes Tool bekommt im Newsletter ein **Vorschaubild**: Die GitHub Action „Newsletter – Vorschaubilder“ (`.github/workflows/vorschaubilder.yml`, Skript `tools/newsletter/previews.mjs`) fotografiert neue oder geänderte Tool-Seiten nach jedem Push und sonntags vor dem Versand und legt sie in `assets/newsletter/previews/` ab (`index.json` = Seite → Bild). Nichts von Hand zu tun. Während der Aufnahme ist `window.BS_FOTO` gesetzt (Seiten können dann z. B. ihr Menü ausblenden, Beispiel `noppenbach.html`); vor dem Bild werden Animationen angehalten, weil 3D-Spiele ohne Grafikkarte sonst in die Zeitgrenze laufen. Nach Änderungen an `Code.gs`: `node tools/newsletter/test.js` und Marc an „Neue Version bereitstellen“ erinnern.

## Mindeststandard für Tools (Vorbild `flaechenwerkstatt.html`)

Marcs Vorgabe: Die neu gestaltete Flächen- und Körper-Werkstatt ist der **Mindeststandard** für jedes neue Tool und für jedes, das größer überarbeitet wird. Bestehende Tools nicht ungefragt umbauen. Handball-Apps behalten ihre Emojis und ihren eigenen Auftritt, Freizeit-Spiele ihre eigene Welt; Sorgfalt und Prüfung gelten auch dort. Vor dem Bau `flaechenwerkstatt.html` ansehen (CSS-Variablen, Kopfleiste, Karten, Regler, Rückmeldungen, Druck) und daraus übernehmen.

- **Laufende Überarbeitung**: Reihenfolge und Stand aller Tools in `tools/werkstatt/STAND.md`. Gemeinsamer Stil der Werkstätten in `tools/werkstatt/stil.css`; `python3 tools/werkstatt/bauen.py stil` schreibt ihn in alle Seiten mit `<style id="werkstatt-stil">` (dort nie direkt ändern), `bauen.py symbole <datei>` baut den Symbolsatz neu. **Kurz-Check** (Standortbestimmung: je Thema eine Aufgabe, danach 4 Smileys, am Ende „Das übst du noch / festigst du noch / kannst du schon“) gehört in jede Werkstatt: `tools/werkstatt/kurzcheck.js`, eingebaut mit `bauen.seite(…, kurzcheck=True)` und einem Knopf `data-kc` auf der Startseite.
- **Klarer Aufbau**: Startseite mit großen Bildkarten zu den Bereichen, höchstens fünf Hauptbereiche in der Kopfleiste (iPhone: Symbol über Wort), darunter höchstens drei Unterseiten. Keine lange Reiterreihe. Jede Ansicht hat eine Hauptaktion; Zeichnung und Regler sind auf dem iPad zusammen sichtbar. Umfasst ein Tool zwei Themen, lässt sich eines ausblenden.
- **Keine Emojis** in der Oberfläche, auch nicht in Rückmeldungen, Quiz und Einführung. Symbole aus einem einheitlichen SVG-Liniensatz (Lucide, `ic('name')`), Auswahl über kleine Zeichnungen statt reiner Textknöpfe. Das Feld `emoji` in `posts-data.js` bleibt.
- **Gestaltung**: ruhiger heller Grund, weiße Karten, ein Blau als Hauptfarbe, Orange als zweite. Überschriften Bricolage Grotesque, Text Inter, Arbeitsblätter weiter Fredoka und Nunito in Schulblau. Hell/Dunkel-Schalter mit Sonne und Mond, Text und Zeichnungen in beiden gut lesbar.
- **Grafiken**: passende, hochauflösende Bilder, die beim Verstehen helfen, etwa Gegenstände aus dem Alltag mit echten Maßen. Selbst gerendert (Blender, Anleitung `tools/grafiken/flaechen-koerper/LIESMICH.md`), als WebP, mit Alternativtext. Auf Schulspace werden sie eingebettet: neuen Bilderordner in `tools/schulspace.py` ergänzen.
- **Inhalt**: vom Entdecken über das Verstehen (Animation mit antippbaren Schritten) zum Üben mit Tipp und Rechenweg, drei Stufen, kurze Übersicht der Regeln oder Formeln, Arbeitsblatt mit Lösungen. Zusammengehörendes hat überall dieselbe Farbe (Regler, Zeichnung, Formel).
- **Sprache**: kurze Sätze, du-Form, ohne Fachjargon der Bedienung. Rückmeldungen sagen, was richtig ist und wie es weitergeht.
- **Prüfen**: alle Ansichten bei 390, 820 und 1180 px Breite, hell und dunkel, selbst ansehen; nichts läuft über, keine Konsolenfehler; Aufgaben in großer Zahl automatisch nachrechnen; PDF rendern und ansehen.

## Regeln für Tool-Seiten

- **Eine eigenständige Datei**: CSS und JS inline, keine lokalen Abhängigkeiten. Externe Bibliotheken nur per CDN (bevorzugt cdnjs), mit fester Version.
- Sprache Deutsch, `<html lang="de">`, `<meta charset="UTF-8">`, `<title>` = Titel aus `posts-data.js`.
- **Muss auf iPad und iPhone gut funktionieren** (Marcs Hauptgeräte, Schüler-iPads): Touch-Bedienung, keine Hover-Abhängigkeit, ausreichend große Bedienelemente, responsives Layout, `<meta name="viewport" content="width=device-width, initial-scale=1.0">`.
- Speichern nur per `localStorage` (mit try/catch). Keine `window.storage`- oder Claude-API-Aufrufe – die gibt es auf GitHub Pages nicht. Einzige Ausnahme: `kompo7-formulierungshilfe.html` (optionale KI-Prüfung mit eigenem API-Schlüssel der Nutzenden, steht in `API_KEY_OPT_IN` in `tools/check-site.js` und in der Datenschutzerklärung).
- Unterricht: Differenzierung nach A/B/C-Kurs mitdenken, wenn es sich anbietet. Schülerdaten nur als Pseudonyme, keine echten Namen.
- Keine API-Keys, Passwörter oder Tokens in Dateien schreiben (die Firebase-Konfiguration ist öffentlich und okay). Kennwörter für `protect.js` nur als Hash: `node tools/passwort-setzen.js full "…"`.
- **Schriften nur lokal** aus `assets/fonts/` (`<link rel="stylesheet" href="assets/fonts/inter.css">`), **nie** `fonts.googleapis.com` (DSGVO). Fehlt eine Schrift: siehe `assets/fonts/README.md`.
- **Fremde Daten nie ungefiltert als HTML**: Namen und Texte von anderen Geräten (PeerJS), aus Firestore oder aus der Adresszeile immer escapen (`esc(…)`/`textContent`), bevor sie in `innerHTML` landen.
- Neue Firestore-Sammlung? Regel in `firebase/firestore.rules` ergänzen; ohne Regel ist die Sammlung gesperrt. Die Action „Firestore-Regeln einspielen“ spielt die Datei nach dem Push automatisch ein (Einrichtung `firebase/ANLEITUNG.md`). Die Datei ist die einzige Quelle: Regeln nie nur in der Konsole ändern.

## Nicht ohne ausdrücklichen Auftrag ändern

- `app.js`, `index.html`, `protect.js`, `cursor.js`, Firebase-Konfiguration
- Bestehende Einträge in `posts-data.js` (außer Marc bittet darum)
- Umbenennen oder Löschen bestehender HTML-Dateien (sonst brechen geteilte Links und QR-Codes)

Neue Tags, Kategorien oder Übersetzungen brauchen ggf. Änderungen in `app.js` (`I18N.tagLabels`, `subfolders`) – dann vorher kurz Bescheid geben.

## Schulspace-Fassungen

Schulspace nimmt nur eine einzelne HTML-Datei auf und entfernt PeerJS. `python3 tools/schulspace.py <datei.html> …` (Ziel per `OUT=…`) baut daraus eine Schulspace-Fassung: Schriften, `tour.js`, `cursor.js` und `knopf.js` eingebettet, `protect.js` entfernt, PeerJS entfernt und Online-Modi ausgeblendet (dateispezifisch in `PATCHES`). Die Dateien im Repo bleiben unverändert. Die Fassungen werden nicht ins Repo gelegt, sondern Marc als Datei gegeben.

### Schulspace automatisch mitaktualisieren

Marc möchte: **Ändert sich ein Tool, das schon auf Schulspace veröffentlicht ist, wird es dort ohne Nachfrage mitaktualisiert** (im bestehenden Eintrag, Link und QR-Code bleiben gleich). Welche Dateien veröffentlicht sind, steht in `tools/schulspace-ids.json` (Datei → Schulspace-ID und Adresse). Ablauf: Fassung mit `tools/schulspace.py` bauen → in Marcs Chrome `https://schulspace.de/content/edit/<id>` öffnen (Hinweisfenster „Verstanden – los geht's!“ schließen) → Datei per Upload in `#fileInput` legen, Inhalt in `#htmlCodeInput` übernehmen, `#fileInput` leeren → „Änderungen speichern“ → `…/u/mstroh/<slug>` kurz öffnen und prüfen. **Viele auf einmal** (z. B. nach Änderungen an `tour.js`, `knopf.js`, `flott.js`, die in allen Fassungen stecken): eine Bearbeiten-Seite öffnen, dort per JS ein eigenes Datei-Feld mit `multiple` anlegen, Fassungen stapelweise hochladen (max. 3,8 MB je Stapel) und je ID das Formular `#editForm` per `fetch` laden, nur `html_code` ersetzen, `file` weglassen, absenden und danach Code und übrige Felder vergleichen. Schulspace ersetzt CDN-Skripte selbst durch eigene Kopien (`/static/libs/…`). Andere fremde Server sind dort gesperrt; Bibliotheken ohne Schulspace-Kopie (Three.js-Modul in Blockwerk, pdf.js in Geoheft) bettet `tools/schulspace.py` aus `tools/lib/` ein. Die Jolt-Physik wird gepackt eingebettet, wenn in `PATCHES` bei der Datei `'jolt': True` steht (Beispiel Zufalls-Labor). Neue Tools werden **nicht** von selbst neu angelegt; nach einer Erstveröffentlichung den Eintrag in `tools/schulspace-ids.json` ergänzen (IDs stehen unter „Mein Bereich“ in den Bearbeiten-Links). Nicht zugeordnet (eigene Schulspace-Inhalte ohne buildspace-Datei): vertretungsmaterial-vorbereiten, arbeitsblatt-generator, sitzplan-erstellen, wizard-kartenspiel (ID 3297, auf buildspace entfernt).

## Vorübergehend deaktiviert

- **Kolleg:innen-Bereich** (`#/kollegen`, enthält die Auswertung von Feedback und Bestenlisten): ausgeblendet über `KOLLEGEN_AKTIV = false` in `app.js` und `protect.js`. Zum Wieder-Einschalten beide auf `true` setzen.

## Vor dem Abschluss prüfen

- `node tools/check-site.js` meldet keine Fehler (prüft Einträge, Dateien, `protect.js`, `VERTRETUNG_FILES`, Service Worker; läuft auch automatisch bei jedem Push als GitHub Action)
- Commit-Nachricht auf Deutsch, kurz: `Neues Tool: Bruch-Memory`
