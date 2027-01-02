/* Programme zum Herunterladen (#/programme, Darstellung: renderPrograms in app.js).
   Neue Programme hier anhängen. Dateien liegen in downloads/, Symbol und Vorschaubild in
   assets/programme/, Bilder zum Durchwischen in assets/programme/bilder/ (WebP, 16:10, höchstens 1440 × 900).
   kurz = Satz in der Liste · intro und mehr [Überschrift, Text] = ausführliche Beschreibung
   bilder = [Datei, Bildunterschrift, englische Bildunterschrift] */
const PROGRAMS = [
  {
    id: "heft2pdf",
    title: "Heft2PDF",
    version: "2.3",
    platform: "macOS 11 oder neuer",
    platformEn: "macOS 11 or later",
    icon: "assets/programme/heft2pdf-icon.png",
    shot: "assets/programme/heft2pdf-vorschau.jpg",
    kurz: "Blättert ein digitales Heft von selbst durch und macht daraus eine scharfe, durchsuchbare PDF.",
    kurzEn: "Pages through a digital workbook by itself and turns it into a sharp, searchable PDF.",
    intro: "Heft2PDF macht von jeder Seite eines digitalen Hefts ein Bildschirmfoto, blättert selbst weiter und fügt am Ende alles zu einer PDF zusammen. Das klappt mit jedem Programm und jeder Webseite, in der du ein Heft Seite für Seite ansehen kannst.",
    introEn: "Heft2PDF takes a screenshot of every page of a digital workbook, turns the page by itself and joins everything into one PDF at the end. It works with any program or website that shows a workbook page by page.",
    mehr: [
      ["Seite einmal markieren",
       "Du ziehst einen Rahmen um eine Heftseite, mehr Vorbereitung braucht es nicht. Die App sagt dir gleich, ob das Ergebnis scharf, lesbar oder unscharf wird."],
      ["Umblättern, wie es dein Heft braucht",
       "Zur Wahl stehen Pfeiltasten, Bild ab, Leertaste oder ein Klick auf den Weiter-Knopf. Die Wartezeit stellst du ein, falls das Heft langsam lädt."],
      ["Hört von selbst auf",
       "Ändert sich die Seite nicht mehr, ist das Heft zu Ende. Du kannst auch eine feste Seitenzahl angeben oder jederzeit stoppen. Bereits aufgenommene Seiten bleiben erhalten."],
      ["Text erkennen",
       "Auf Wunsch wird die PDF durchsuchbar. Aufgaben lassen sich markieren und in ein Arbeitsblatt kopieren. Die Erkennung läuft nur auf deinem Mac. Formeln, Brüche und Handschrift erkennt sie nur teilweise."],
      ["Drei Qualitätsstufen",
       "„Beste“ für viel Kleingedrucktes, „Ausgewogen“ für die meisten Hefte, „Kleine Datei“ zum Verschicken. Einzelne Seiten kannst du zusätzlich als Bilder behalten."]
    ],
    mehrEn: [
      ["Mark the page once",
       "Draw a frame around one page, and that is all the preparation you need. The app tells you right away whether the result will be sharp, readable or blurry."],
      ["Turns pages the way your workbook needs",
       "Choose arrow keys, page down, the space bar or a click on the “next” button. You can lengthen the waiting time if the workbook loads slowly."],
      ["Stops by itself",
       "When the page no longer changes, the workbook is finished. You can also set a fixed number of pages or stop at any time. Pages already captured are kept."],
      ["Text recognition",
       "The PDF can be made searchable, so you can select tasks and copy them into a worksheet. Recognition runs only on your Mac. Formulas, fractions and handwriting are only partly recognised."],
      ["Three quality levels",
       "Best for lots of small print, balanced for most workbooks, small file for sending. You can also keep the single pages as images."]
    ],
    bilder: [
      ["assets/programme/bilder/heft2pdf-1.webp", "Seite mit dem gelben Rahmen auswählen", "Select the page with the yellow frame"],
      ["assets/programme/bilder/heft2pdf-2.webp", "Name, Qualität und Texterkennung", "Name, quality and text recognition"],
      ["assets/programme/bilder/heft2pdf-3.webp", "Während der Aufnahme zählt ein kleines Fenster mit", "A small window keeps count while capturing"],
      ["assets/programme/bilder/heft2pdf-4.webp", "Fertig: PDF öffnen oder gleich das nächste Heft", "Done: open the PDF or start the next workbook"],
      ["assets/programme/bilder/heft2pdf-5.webp", "Die App führt dich durch die zwei Freigaben", "The app guides you through the two permissions"]
    ],
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "Im Ordner <b>Installieren.command</b> doppelklicken. Meldet macOS „nicht verifizierter Entwickler“: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Heft2PDF startet von selbst und zeigt, welche zwei Freigaben es braucht."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Double-click <b>Installieren.command</b> in the folder. If macOS reports an “unidentified developer”: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Heft2PDF starts by itself and shows the two permissions it needs."
    ],
    note: "Bitte nur für Hefte nutzen, die du speichern darfst (eigenes Material oder passende Lizenz).",
    noteEn: "Please only use it for workbooks you are allowed to save (your own material or a suitable licence).",
    download: { href: "downloads/heft2pdf-mac.zip", name: "Heft2PDF-Mac.zip", size: "0,5 MB", type: "ZIP" },
    share: "programme/heft2pdf.html",
    manual: { href: "downloads/heft2pdf-anleitung.pdf", name: "Heft2PDF-Anleitung.pdf", size: "1,2 MB", type: "PDF" }
  },
  {
    id: "cockpit",
    title: "Cockpit",
    version: "3.2",
    platform: "macOS 11 oder neuer · iPad als Web-App",
    platformEn: "macOS 11 or later · iPad as web app",
    icon: "assets/programme/cockpit-icon.png",
    shot: "assets/programme/cockpit-vorschau.jpg",
    kurz: "Die Startzentrale für den Schulalltag: Apps, Kalender, Aufgaben, Whiteboard und PDFs in einem Fenster.",
    kurzEn: "A launchpad for the school day: apps, calendar, tasks, whiteboard and PDFs in one window.",
    intro: "Cockpit bündelt, was du im Schulalltag ständig brauchst, in einem Fenster: deine Apps und Webseiten, den heutigen Tag, Aufgaben, Lesezeichen und Dateien. Es läuft als App auf dem Mac und als Web-App auf iPad und iPhone.",
    introEn: "Cockpit brings together what you need all the time at school in one window: your apps and websites, today's schedule, tasks, bookmarks and files. It runs as an app on the Mac and as a web app on iPad and iPhone.",
    mehr: [
      ["Alles mit einem Klick öffnen",
       "IServ, WebUntis, iDoceo, Edumaps, Mail, Kalender, Erinnerungen, Jamf und Apple School Manager liegen als Kacheln bereit. Eigene Apps und Links kommen dazu. Auf dem Mac öffnen Internetseiten auf Wunsch als Tabs direkt im Cockpit, samt deinen Chrome-Lesezeichen."],
      ["Kalender",
       "Tag, Woche, Monat und Jahr, mit Terminen aus dem Mac-Kalender und Abos aus WebUntis und IServ. Eigene Termine legst du direkt an."],
      ["Projekte und To-dos",
       "Drei Spalten: In Planung, In Bearbeitung, Fertig. Karten ziehst du mit Maus, Finger oder Stift weiter. Mitteilungen erinnern an Termine und Fälliges."],
      ["KI-Schnellzeile",
       "Ein Text, ein Klick, und er liegt bei Claude, ChatGPT oder DeepL Write bereit. Vorlagen gibt es für Elternbrief, Arbeitsblatt, Mail und Stundenidee. Bitte keine Schülerdaten eingeben."],
      ["Whiteboard und Dateien",
       "Schreib mit Stift oder Finger auf ein Whiteboard oder direkt in PDFs und Bilder, zum Beispiel zum Korrigieren."],
      ["Startseite nach deinem Geschmack",
       "Widgets und Apps verschiebst du frei und änderst ihre Größe wie auf iPhone und iPad. Es gibt Wetter, Erinnerungen, Timer, Countdown, Notizen und die Aufrufe der buildspace-Seite."],
      ["Eine Suche für alles",
       "Sie findet Apps, Projekte, Notizen, Lesezeichen, Dateien und alle Tools auf buildspace."],
      ["Überall gleich",
       "Mit dem Google-Konto ist dasselbe Cockpit auf Mac, iPad und im Browser da. WhatsApp-Chats direkt im Fenster gibt es nur in der Mac-App."]
    ],
    mehrEn: [
      ["Open everything with one click",
       "IServ, WebUntis, iDoceo, Edumaps, Mail, Calendar, Reminders, Jamf and Apple School Manager are ready as tiles. You can add your own apps and links. On the Mac, web pages can open as tabs inside Cockpit, along with your Chrome bookmarks."],
      ["Calendar",
       "Day, week, month and year, with events from the Mac calendar and subscriptions from WebUntis and IServ. You can add your own events too."],
      ["Projects and to-dos",
       "Three columns: planned, in progress, done. Move cards with mouse, finger or pen. Notifications remind you of appointments and due tasks."],
      ["Quick AI bar",
       "One text, one click, and it is waiting in Claude, ChatGPT or DeepL Write. Templates cover letters to parents, worksheets, emails and lesson ideas. Please do not enter student data."],
      ["Whiteboard and files",
       "Write on a whiteboard with pen or finger, or directly on PDFs and images, for example when marking."],
      ["A start page to your taste",
       "Move and resize widgets and apps freely, as on iPhone and iPad. There are widgets for weather, reminders, timer, countdown, notes and the buildspace page views."],
      ["One search for everything",
       "It finds apps, projects, notes, bookmarks, files and every tool on buildspace."],
      ["The same everywhere",
       "Sign in with Google to get the same Cockpit on Mac, iPad and in the browser. WhatsApp chats right in the window are only available in the Mac app."]
    ],
    bilder: [
      ["assets/programme/bilder/cockpit-1.webp", "Startseite mit Tagesplan, Wetter und deinen Apps", "Start page with the day's plan, weather and your apps"],
      ["assets/programme/bilder/cockpit-2.webp", "Kalender mit Zeitleiste und nächsten Terminen", "Calendar with timeline and upcoming events"],
      ["assets/programme/bilder/cockpit-3.webp", "Projekte und To-dos in drei Spalten", "Projects and to-dos in three columns"],
      ["assets/programme/bilder/cockpit-4.webp", "PDFs mit dem Stift beschriften", "Annotate PDFs with the pen"],
      ["assets/programme/bilder/cockpit-5.webp", "Startseite anpassen wie Widgets auf dem iPad", "Customise the start page like iPad widgets"],
      ["assets/programme/bilder/cockpit-6.webp", "Eine Suche für alles", "One search for everything"],
      ["assets/programme/bilder/cockpit-7.webp", "Hintergrund und Farben einstellen", "Set background and colours"]
    ],
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "Im Ordner <b>Installieren.command</b> doppelklicken. Meldet macOS „nicht verifizierter Entwickler“: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Cockpit startet von selbst. Namen eintippen, unter <b>Kalender › Quellen</b> verbinden und die Adressen mit orangem Punkt (IServ, Jamf) eintragen. Fürs iPad: <b>Öffnen</b> › Teilen › Zum Home-Bildschirm."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Double-click <b>Installieren.command</b> in the folder. If macOS reports an “unidentified developer”: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Cockpit starts by itself. Enter your name, connect under <b>Calendar › Sources</b> and fill in the addresses with an orange dot (IServ, Jamf). For the iPad: <b>Open</b> › Share › Add to Home Screen."
    ],
    note: "Alles bleibt auf deinem Gerät. Cockpit speichert keine Zugangsdaten und liest Termine nur, ohne sie zu ändern. Von Version 1.x einfach drüber installieren, deine Daten bleiben.",
    noteEn: "Everything stays on your device. Cockpit stores no login details and only reads appointments without changing them. Install over version 1.x; your data is kept.",
    open: { href: "cockpit/" },
    download: { href: "downloads/cockpit-mac.zip", name: "Cockpit-Mac.zip", size: "2,9 MB", type: "ZIP" },
    manual: { href: "downloads/cockpit-anleitung.pdf", name: "Cockpit-Anleitung.pdf", size: "4,0 MB", type: "PDF" },
    share: "programme/cockpit.html"
  },
  {
    id: "padwerk",
    title: "Padwerk",
    version: "1.0",
    platform: "macOS 14 oder neuer · MacBook-Trackpad oder Magic Trackpad",
    platformEn: "macOS 14 or later · MacBook trackpad or Magic Trackpad",
    icon: "assets/programme/padwerk-icon.png",
    shot: "assets/programme/padwerk-vorschau.jpg",
    kurz: "Macht dein Trackpad zum Bedienfeld mit Reglern am Rand, Tasten und gezeichneten Formen.",
    kurzEn: "Turns your trackpad into a control pad with edge sliders, buttons and drawn shapes.",
    intro: "Halte die rechte ⌘-Taste, und dein Trackpad wird zum Bedienfeld: Die Ränder sind Regler, oben liegen Tasten, in der Mitte zeichnest du Formen. Lässt du los, ist es sofort wieder ein normales Trackpad.",
    introEn: "Hold the right ⌘ key and your trackpad becomes a control pad: the edges are sliders, buttons sit along the top, and you draw shapes in the middle. Let go and it is a normal trackpad again straight away. The app itself is in German.",
    mehr: [
      ["Regler am Rand",
       "Finger auflegen und schieben, schon ändert sich die Lautstärke oder die Helligkeit. Auch Zoom, Scrollen, Tabs, Apps oder Schreibtische lassen sich so wechseln."],
      ["Bis zu acht Tasten",
       "Jede Taste kann Apps, Dateien und Webseiten öffnen, Kurzbefehle starten, Tastenkürzel drücken oder einen fertigen Text einsetzen."],
      ["Formen zeichnen",
       "Ein Kreis öffnet die Suche, ein Haken kopiert. Eigene Formen bringst du Padwerk bei, indem du sie dreimal vorzeichnest. Statt der Formen geht auch ein Tastenfeld mit bis zu 20 Feldern."],
      ["Für jede App anders",
       "In PowerPoint blättern, in Safari Tabs wechseln: Die passende Belegung gilt automatisch, sobald die App vorne ist."],
      ["Fertige Vorlagen",
       "Für Unterricht am Beamer, Korrigieren, Texte schreiben, Fenster ordnen, Filme und mehr. Danach änderst du, was du willst."]
    ],
    mehrEn: [
      ["Sliders at the edge",
       "Put a finger down and slide to change the volume or brightness. You can also use it to zoom, scroll or switch tabs, apps and desktops."],
      ["Up to eight buttons",
       "Each button can open apps, files and websites, start Shortcuts, press a keyboard shortcut or insert a text snippet."],
      ["Draw shapes",
       "A circle opens search, a tick copies. Teach Padwerk your own shapes by drawing them three times. Instead of shapes you can use a grid of up to 20 buttons."],
      ["Different for every app",
       "Flip slides in PowerPoint, switch tabs in Safari: the matching layout applies as soon as the app is in front."],
      ["Ready-made templates",
       "For teaching with a projector, marking, writing, arranging windows, films and more. Then change whatever you like."]
    ],
    bilder: [
      ["assets/programme/bilder/padwerk-1.webp", "Regler am Rand belegen", "Set up an edge slider"],
      ["assets/programme/bilder/padwerk-2.webp", "Formen in der Mitte mit Aktionen verknüpfen", "Link shapes in the middle to actions"],
      ["assets/programme/bilder/padwerk-3.webp", "Vorlage für den Unterricht am Beamer", "Template for teaching with a projector"],
      ["assets/programme/bilder/padwerk-4.webp", "Vorlagen als Startpunkt", "Templates as a starting point"],
      ["assets/programme/bilder/padwerk-5.webp", "Formen, die Padwerk erkennt", "Shapes Padwerk recognises"],
      ["assets/programme/bilder/padwerk-6.webp", "Einstellungen im dunklen Design", "Settings in dark mode"]
    ],
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Padwerk</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Padwerk führt dich zur Freigabe <b>Bedienungshilfen</b>. Einschalten, rechte ⌘-Taste halten, am Rand streichen."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Padwerk</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Padwerk takes you to the <b>Accessibility</b> permission. Turn it on, hold the right ⌘ key and slide along an edge."
    ],
    note: "Padwerk speichert keine Berührungen und geht nicht ins Internet. Deine Belegungen liegen nur auf deinem Mac.",
    noteEn: "Padwerk records no touches and never goes online. Your layouts stay on your Mac.",
    download: { href: "downloads/padwerk-mac.zip", name: "Padwerk-Mac.zip", size: "0,9 MB", type: "ZIP" },
    manual: { href: "downloads/padwerk-anleitung.pdf", name: "Padwerk-Anleitung.pdf", size: "0,4 MB", type: "PDF" },
    share: "programme/padwerk.html"
  },
  {
    id: "randnotiz",
    title: "Randnotiz",
    version: "1.1",
    platform: "macOS 14 oder neuer",
    platformEn: "macOS 14 or later",
    icon: "assets/programme/randnotiz-icon.png",
    shot: "assets/programme/randnotiz-vorschau.jpg",
    kurz: "Notizen und Aufgaben als farbige Reiter am Bildschirmrand, immer da und nie im Weg.",
    kurzEn: "Notes and tasks as coloured tabs at the edge of your screen, always there and never in the way.",
    intro: "Deine Notizen stecken als farbige Reiter am Bildschirmrand. Maus an den Rand, und die Notiz fährt über jede App aus. Maus weg, und sie ist wieder verschwunden. Gespeichert wird von selbst.",
    introEn: "Your notes sit as coloured tabs at the edge of the screen. Move the mouse to the edge and the note slides out over any app. Move away and it is gone again. Everything is saved automatically. The app itself is in German.",
    mehr: [
      ["Aufgaben, die sich melden",
       "Schreib „Material kopieren morgen 7:15“, und der Reiter leuchtet zur passenden Zeit, bis du abhakst."],
      ["Für die Schule gemacht",
       "Vorlagen für Stunde, Elterngespräch und Konferenz liegen in jeder leeren Notiz bereit."],
      ["Timer und Rechnen",
       "Die Restzeit steht am Rand, auch wenn die Notiz zu ist. Tippst du „24*3,50=“, ergänzt Randnotiz das Ergebnis."],
      ["Diktieren und suchen",
       "Mikrofon anklicken und sprechen, die Umwandlung läuft nur auf deinem Mac. Die Suche findet auch archivierte Notizen."],
      ["Vor der Klasse",
       "Wird der Bildschirm auf Beamer oder Apple TV gespiegelt, blendet Randnotiz die Notizen aus. Bei vertraulichen Notizen drückst du zur Sicherheit selbst ⌃⌥H."],
      ["Auch auf dem iPhone",
       "Auf Wunsch landen Texte in Apple Notizen und Aufgaben in Apple Erinnerungen. Notizen mit Bildern, Tabellen oder Dateien werden nicht abgeglichen."]
    ],
    mehrEn: [
      ["Tasks that remind you",
       "Write a time into a task and its tab glows at the right moment until you tick it off."],
      ["Made for school",
       "Templates for lessons, parent meetings and staff meetings are waiting in every empty note."],
      ["Timer and sums",
       "The remaining time shows at the edge even when the note is closed. Type “24*3,50=” and Randnotiz adds the result."],
      ["Dictate and search",
       "Click the microphone and speak; the conversion runs only on your Mac. Search also finds archived notes."],
      ["In front of the class",
       "When the screen is mirrored to a projector or Apple TV, Randnotiz hides your notes. For confidential notes, press ⌃⌥H yourself to be safe."],
      ["On your iPhone too",
       "If you like, texts go to Apple Notes and tasks to Apple Reminders. Notes with images, tables or files are not synced."]
    ],
    bilder: [
      ["assets/programme/bilder/randnotiz-1.webp", "Reiter am Rand und eine offene Notiz", "Tabs at the edge and an open note"],
      ["assets/programme/bilder/randnotiz-2.webp", "Checkliste und schnelle Notiz im hellen Design", "Checklist and quick note in light mode"],
      ["assets/programme/bilder/randnotiz-3.webp", "Fällige Aufgaben leuchten", "Due tasks glow"],
      ["assets/programme/bilder/randnotiz-4.webp", "Vorlagen in einer leeren Notiz", "Templates in an empty note"],
      ["assets/programme/bilder/randnotiz-5.webp", "Suche über alle Notizen", "Search across all notes"],
      ["assets/programme/bilder/randnotiz-6.webp", "Abgleich mit dem iPhone", "Sync with the iPhone"]
    ],
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Randnotiz</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Maus an den rechten Bildschirmrand bewegen und auf einen Namen zeigen."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Randnotiz</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Move the mouse to the right edge of the screen and point at a name."
    ],
    note: "Die Notizen liegen verschlüsselt auf deinem Mac, ohne Konto. Der iPhone-Abgleich ist anfangs aus und läuft über deine iCloud. Bei erweitertem Bildschirm bleiben die Notizen sichtbar, ⌃⌥H blendet sie aus.",
    noteEn: "Your notes are stored encrypted on your Mac, with no account. iPhone sync is off at first and uses your own iCloud. On an extended display your notes stay visible; ⌃⌥H hides them.",
    download: { href: "downloads/randnotiz-mac.zip", name: "Randnotiz-Mac.zip", size: "1,5 MB", type: "ZIP" },
    manual: { href: "downloads/randnotiz-anleitung.pdf", name: "Randnotiz-Anleitung.pdf", size: "0,5 MB", type: "PDF" },
    share: "programme/randnotiz.html"
  },
  {
    id: "lichtsprung",
    title: "Lichtsprung",
    version: "1.0",
    platform: "macOS 14 oder neuer · iPhone ohne App",
    platformEn: "macOS 14 or later · no iPhone app needed",
    icon: "assets/programme/lichtsprung-icon.png",
    shot: "assets/programme/lichtsprung-vorschau.jpg",
    kurz: "Wirf Fotos vom iPhone mit einem Lichteffekt auf den Mac, ohne App auf dem iPhone.",
    kurzEn: "Throw photos from your iPhone onto your Mac with a light effect, no iPhone app needed.",
    intro: "Halte das iPhone neben den Mac und zieh ein Foto über den Rand. Es fliegt mit einem Lichteffekt hinüber und liegt als Datei auf dem Schreibtisch. Auf dem iPhone brauchst du keine App.",
    introEn: "Hold the iPhone next to the Mac and drag a photo over the edge. It flies across with a light effect and lands as a file on your desktop. There is no app to install on the iPhone. The Mac app itself is in German.",
    mehr: [
      ["Einmal scannen, fertig",
       "Ein QR-Code verbindet beide Geräte im selben WLAN. Leg die Seite auf den Home-Bildschirm, dann ist sie beim nächsten Mal sofort da."],
      ["Vier Effekte",
       "Regenbogen, Portal mit Rakete, Vulkan und ein Handballtor mit Torwart. Wechseln kannst du am Mac oder am iPhone."],
      ["Nicht nur Fotos",
       "Videos, PDFs und andere Dateien gehen genauso. Mehrere ausgewählte Bilder fliegen als Stapel. Wer nicht ziehen möchte, tippt auf „Alle senden“."],
      ["Gleich einsetzen",
       "Auf Wunsch liegt das Foto nach der Ankunft in der Zwischenablage. Den Zielordner wählst du selbst, vorhandene Dateien werden nie überschrieben."],
      ["Direkter Weg",
       "Die Dateien gehen vom iPhone zum Mac und nicht über das Internet. Manche Schulnetze sperren Verbindungen zwischen Geräten, dann hilft oft der persönliche Hotspot."]
    ],
    mehrEn: [
      ["Scan once and go",
       "A QR code connects both devices on the same Wi-Fi. Add the page to your Home Screen and it is there right away next time."],
      ["Four effects",
       "Rainbow, a portal with a rocket, a volcano and a handball goal with a keeper. Switch on the Mac or on the iPhone."],
      ["Not just photos",
       "Videos, PDFs and other files work too. Several selected pictures fly as a stack. If you prefer not to drag, tap “Alle senden”."],
      ["Use it right away",
       "If you like, the photo is on the clipboard as soon as it arrives. You choose the target folder, and existing files are never overwritten."],
      ["The direct route",
       "Files go from the iPhone to the Mac, not over the internet. Some school networks block connections between devices; a personal hotspot often helps."]
    ],
    bilder: [
      ["assets/programme/bilder/lichtsprung-1.webp", "Vom iPhone über den Rand auf den Mac", "From the iPhone over the edge onto the Mac"],
      ["assets/programme/bilder/lichtsprung-2.webp", "Fotos auswählen und Effekt festlegen", "Choose photos and pick an effect"],
      ["assets/programme/bilder/lichtsprung-3.webp", "Effekt Portal mit Rakete", "Portal effect with rocket"],
      ["assets/programme/bilder/lichtsprung-4.webp", "Effekt Regenbogen", "Rainbow effect"],
      ["assets/programme/bilder/lichtsprung-5.webp", "Effekt Vulkan", "Volcano effect"],
      ["assets/programme/bilder/lichtsprung-6.webp", "Effekt Handball", "Handball effect"]
    ],
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Lichtsprung</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "QR-Code mit der iPhone-Kamera scannen, Fotos auswählen und zum Rand ziehen."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Lichtsprung</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Scan the QR code with the iPhone camera, choose photos and drag them to the edge."
    ],
    note: "Die Dateien gehen direkt vom iPhone zum Mac, nicht über das Internet. Die Übertragung ist mit einem Code geschützt, aber nicht verschlüsselt: Im Schul-WLAN bitte keine Fotos von Schülerinnen und Schülern senden.",
    noteEn: "Files go straight from the iPhone to the Mac, not over the internet. The transfer is protected by a code but not encrypted, so please don't send photos of students over a school network.",
    download: { href: "downloads/lichtsprung-mac.zip", name: "Lichtsprung-Mac.zip", size: "1,2 MB", type: "ZIP" },
    manual: { href: "downloads/lichtsprung-anleitung.pdf", name: "Lichtsprung-Anleitung.pdf", size: "0,2 MB", type: "PDF" },
    share: "programme/lichtsprung.html"
  },
  {
    id: "dockwerk",
    title: "Dockwerk",
    version: "1.1",
    platform: "macOS 14 oder neuer",
    platformEn: "macOS 14 or later",
    icon: "assets/programme/dockwerk-icon.png",
    shot: "assets/programme/dockwerk-vorschau.jpg",
    kurz: "Ein eigenes Dock mit Widgets: Wetter, Termine, Schulstunde, Musik und Timer neben deinen Apps.",
    kurzEn: "Your own Dock with widgets: weather, events, lesson time, music and timer next to your apps.",
    intro: "Dockwerk ist eine eigene Leiste am unteren Bildschirmrand, mit deinen Apps und kleinen Widgets. Es ersetzt Apples Dock oder läuft daneben. Beim Beenden kommt Apples Dock wieder zurück.",
    introEn: "Dockwerk is your own bar at the bottom of the screen, with your apps and small widgets. It replaces Apple's Dock or runs next to it. Apple's Dock comes back when you quit. The app itself is in German.",
    mehr: [
      ["Widgets, die etwas zeigen",
       "Uhr, Wetter, Termine, Erinnerungen, Musik, Fokus-Timer, Klänge und die Werte deines Macs. Bei den meisten öffnet ein Klick eine Karte mit mehr."],
      ["Wie lange noch?",
       "Dockwerk zeigt, welche Stunde gerade läuft und wie viele Minuten sie noch dauert. Die Zeiten deiner Schule trägst du einmal ein."],
      ["Räume für Alltag, Schule und Fokus",
       "Jeder Raum ist eine eigene Leiste. Du wechselst mit zwei Fingern oder lässt Dockwerk zu festen Zeiten selbst wechseln."],
      ["Auch oben in der Menüleiste",
       "Wetter, Schulstunde oder der nächste Termin passen ganz klein nach oben. Ein Klick öffnet die Karte."],
      ["Dein Aussehen",
       "Hell, dunkel, farbig oder klar. Größe, Farben und Lupe stellst du selbst ein, und mit Vorlagen geht es schneller."],
      ["Alles, was ein Dock können muss",
       "Apps und Ordner hineinziehen, umsortieren, herausziehen. Minimierte Fenster liegen rechts, und ein Startpaket öffnet mehrere Apps, Dateien und Webseiten zusammen."]
    ],
    mehrEn: [
      ["Widgets that tell you something",
       "Clock, weather, events, reminders, music, focus timer, sounds and your Mac's stats. Clicking most of them opens a card with more."],
      ["How much longer?",
       "Dockwerk shows which lesson is on and how many minutes are left. You enter your school's times once."],
      ["Rooms for everyday life, school and focus",
       "Each room is a bar of its own. Switch with two fingers or let Dockwerk switch at set times."],
      ["In the menu bar too",
       "Weather, lesson time or the next event also fit at the top in miniature. A click opens the card."],
      ["Your look",
       "Light, dark, coloured or clear. Size, colours and magnification are up to you, and templates speed things up."],
      ["Everything a Dock needs",
       "Drag in apps and folders, reorder them, drag them out. Minimised windows sit on the right, and a start pack opens several apps, files and websites together."]
    ],
    bilder: [
      ["assets/programme/bilder/dockwerk-1.webp", "Wetter, Schulstunden und die Werte deines Macs", "Weather, lessons and your Mac's stats"],
      ["assets/programme/bilder/dockwerk-2.webp", "Leisten für jeden Anlass", "Bars for every occasion"],
      ["assets/programme/bilder/dockwerk-3.webp", "Widgets aussuchen", "Choose widgets"],
      ["assets/programme/bilder/dockwerk-4.webp", "Mit Vorlagen schneller starten", "Start faster with templates"],
      ["assets/programme/bilder/dockwerk-5.webp", "Kleine Widgets oben in der Menüleiste", "Small widgets in the menu bar"],
      ["assets/programme/bilder/dockwerk-6.webp", "Musik steuern", "Control your music"],
      ["assets/programme/bilder/dockwerk-7.webp", "Dunkles Design", "Dark mode"]
    ],
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Dockwerk</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Wählen, ob Dockwerk Apples Dock ersetzt. Dann unter Einstellungen › <b>Inhalte</b> deinen Ort und deine Stundenzeiten eintragen."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Dockwerk</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Choose whether Dockwerk replaces Apple's Dock. Then set your town and lesson times under Einstellungen › <b>Inhalte</b>."
    ],
    note: "Dockwerk sammelt nichts. Ins Internet gehen nur die Wetterabfrage und Ortssuche bei Open-Meteo und das Laden des Albumbilds von Spotify. Termine und Erinnerungen bleiben auf deinem Mac.",
    noteEn: "Dockwerk collects nothing. It only goes online for weather and town search at Open-Meteo and to load album covers from Spotify. Events and reminders stay on your Mac.",
    download: { href: "downloads/dockwerk-mac.zip", name: "Dockwerk-Mac.zip", size: "2,8 MB", type: "ZIP" },
    manual: { href: "downloads/dockwerk-anleitung.pdf", name: "Dockwerk-Anleitung.pdf", size: "1,2 MB", type: "PDF" },
    share: "programme/dockwerk.html"
  },
  {
    id: "kachelfeld",
    title: "Kachelfeld",
    version: "1.0",
    platform: "macOS 14 oder neuer",
    platformEn: "macOS 14 or later",
    icon: "assets/programme/kachelfeld-icon.png",
    shot: "assets/programme/kachelfeld-vorschau.jpg",
    kurz: "Alle Apps im Vollbild, so wie früher im Launchpad, mit Suche, Ordnern und eigenem Aussehen.",
    kurzEn: "All your apps in full screen, the way Launchpad used to be, with search, folders and your own look.",
    intro: "Kachelfeld zeigt alle deine Apps im Vollbild, so wie früher das Launchpad. Du blätterst durch Seiten, legst Ordner an und findest jede App, sobald du lostippst.",
    introEn: "Kachelfeld shows all your apps in full screen, the way Launchpad used to. Flip through pages, make folders and find any app as soon as you start typing. The app itself is in German.",
    mehr: [
      ["Öffnen, wie es dir passt",
       "Mit vier oder fünf Fingern auf dem Trackpad, mit ctrl + alt + K, über eine Bildschirmecke oder mit einem Klick im Dock."],
      ["Ordnen mit einem Klick",
       "Kachelfeld sortiert deine Apps nach Zweck in Ordner. Du siehst erst eine Vorschau, und „Rückgängig“ stellt alles wieder her."],
      ["Suchen, rechnen, fragen",
       "Das Suchfeld findet Apps und rechnet Aufgaben wie 3,5·(12+4) aus. Gibt es keine passende App, geht deine Frage ans Web oder an Claude."],
      ["Selbst sortieren",
       "Zieh eine App auf eine andere, und ein Ordner entsteht. Was du nicht brauchst, blendest du aus."],
      ["Einheitliche Symbole",
       "Original, in Rauch, als Punktraster oder in einer Farbe. Dazu stellst du Raster, Namen und Hintergrund ein. Im Dock bleiben die Symbole, wie sie sind."]
    ],
    mehrEn: [
      ["Open it your way",
       "With four or five fingers on the trackpad, with ctrl + alt + K, from a screen corner or with a click in the Dock."],
      ["Tidy up with one click",
       "Kachelfeld sorts your apps into folders by purpose. You see a preview first, and undo brings everything back."],
      ["Search, calculate, ask",
       "The search field finds apps and works out sums such as 3,5·(12+4). If no app matches, your question goes to the web or to Claude."],
      ["Sort it yourself",
       "Drag one app onto another to make a folder. Hide what you don't need."],
      ["Matching icons",
       "Original, smoke, dot matrix or a single colour. You can also set the grid, names and background. Icons in the Dock stay as they are."]
    ],
    bilder: [
      ["assets/programme/bilder/kachelfeld-1.webp", "Alle Apps auf einen Blick", "All your apps at a glance"],
      ["assets/programme/bilder/kachelfeld-2.webp", "Nach dem Ordnen liegen Apps in Ordnern", "After tidying, apps sit in folders"],
      ["assets/programme/bilder/kachelfeld-3.webp", "Ein geöffneter Ordner", "An open folder"],
      ["assets/programme/bilder/kachelfeld-4.webp", "Symbole in Rauch", "Icons in smoke"],
      ["assets/programme/bilder/kachelfeld-5.webp", "Symbole in einer Farbe", "Icons in a single colour"],
      ["assets/programme/bilder/kachelfeld-6.webp", "Das Suchfeld rechnet mit", "The search field does sums"],
      ["assets/programme/bilder/kachelfeld-7.webp", "Vorschau vor dem Ordnen", "Preview before tidying"]
    ],
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Kachelfeld</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Mit <b>ctrl + alt + K</b> öffnen. Für die Trackpad-Geste Apples eigene App-Geste ausschalten: Systemeinstellungen › Trackpad › <b>Weitere Gesten</b>."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Kachelfeld</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Open it with <b>ctrl + alt + K</b>. To use the trackpad gesture, turn off Apple's own apps gesture: System Settings › Trackpad › <b>More Gestures</b>."
    ],
    note: "Kachelfeld sammelt nichts und geht selbst nicht ins Internet. Nur „Im Web suchen“ und „Claude fragen“ geben deinen Suchtext an DuckDuckGo oder Claude in deinem Browser weiter.",
    noteEn: "Kachelfeld collects nothing and does not go online itself. Only “Im Web suchen” and “Claude fragen” pass your search text to DuckDuckGo or Claude in your browser.",
    download: { href: "downloads/kachelfeld-mac.zip", name: "Kachelfeld-Mac.zip", size: "979 KB", type: "ZIP" },
    manual: { href: "downloads/kachelfeld-anleitung.pdf", name: "Kachelfeld-Anleitung.pdf", size: "263 KB", type: "PDF" },
    share: "programme/kachelfeld.html"
  },
  {
    id: "dockinseln",
    title: "Dockinseln",
    version: "1.0",
    platform: "macOS 14 oder neuer",
    platformEn: "macOS 14 or later",
    icon: "assets/programme/dockinseln-icon.png",
    shot: "assets/programme/dockinseln-vorschau.jpg",
    kurz: "Beliebig viele kleine Docks, genau da, wo du sie brauchst. Apples Dock bleibt, wie es ist.",
    kurzEn: "As many small docks as you like, exactly where you need them. Apple's Dock stays as it is.",
    intro: "Mit Dockinseln legst du beliebig viele kleine Docks auf den Bildschirm. Jede Insel hat eigene Apps, Ordner, Dateien und Webseiten und ein eigenes Aussehen. Drei Inseln sind zum Start schon da.",
    introEn: "Dockinseln puts as many small docks on your screen as you like. Each island has its own apps, folders, files and websites and its own look. Three islands are there from the start. The app itself is in German.",
    mehr: [
      ["Frei verschieben",
       "Zieh eine Insel am Griff an ihren Platz, in der Mitte und an den Kanten rastet sie ein. Sie liegt waagerecht oder senkrecht und lässt sich einklappen."],
      ["Füllen wie das Dock",
       "Apps, Ordner, Dateien oder Links einfach daraufziehen. Zum Entfernen ziehst du ein Symbol heraus, und ein Rechtsklick nimmt die letzte Änderung zurück."],
      ["Da, wo du sie brauchst",
       "Eine Insel bleibt über den Fenstern, liegt auf dem Schreibtisch oder versteckt sich am Rand. Bei mehreren Bildschirmen wählst du, auf welchem sie erscheint."],
      ["Eigenes Aussehen",
       "Liquid Glass (ab macOS 26), Unschärfe oder Farbe, dazu Rand, Größe, Lupe und einheitliche Symbole. Wer mag, schaltet Schnee, Strahlen oder Feuerwerk ein."],
      ["Alle auf einmal weg",
       "ctrl + alt + I blendet alle Inseln aus und wieder ein, zum Beispiel vor einer Präsentation."]
    ],
    mehrEn: [
      ["Move them freely",
       "Drag an island by its handle; it snaps to the centre and the edges. It can be horizontal or vertical and can be collapsed."],
      ["Fill them like the Dock",
       "Just drag apps, folders, files or links onto an island. Drag an icon out to remove it, and right-click to undo the last change."],
      ["Right where you need them",
       "An island stays above windows, rests on the desktop or hides at the edge. With several screens you choose where it appears."],
      ["A look of their own",
       "Liquid Glass (macOS 26 or later), blur or colour, plus border, size, magnification and matching icons. Add snow, rays or fireworks if you like."],
      ["Hide them all at once",
       "ctrl + alt + I hides all islands and brings them back, for example before a presentation."]
    ],
    bilder: [
      ["assets/programme/bilder/dockinseln-1.webp", "Inseln neben Apples Dock", "Islands alongside Apple's Dock"],
      ["assets/programme/bilder/dockinseln-2.webp", "Die Lupe vergrößert beim Zeigen", "Icons grow when you point at them"],
      ["assets/programme/bilder/dockinseln-3.webp", "Auch senkrecht am Rand", "Vertical at the edge too"],
      ["assets/programme/bilder/dockinseln-4.webp", "Hintergrund, Symbole und Farben wählen", "Choose background, icons and colours"],
      ["assets/programme/bilder/dockinseln-5.webp", "Platz und Bildschirm festlegen", "Set position and screen"],
      ["assets/programme/bilder/dockinseln-6.webp", "Mit Effekt", "With an effect"],
      ["assets/programme/bilder/dockinseln-7.webp", "Einstellungen im dunklen Design", "Settings in dark mode"]
    ],
    steps: [
      "ZIP herunterladen und mit Doppelklick entpacken.",
      "<b>Dockinseln</b> in den Ordner <b>Programme</b> ziehen und öffnen. Beim ersten Mal blockiert macOS den Start: Systemeinstellungen › Datenschutz &amp; Sicherheit › <b>Dennoch öffnen</b>.",
      "Drei Inseln sind schon da. Am Griff ziehen verschiebt sie, ein Rechtsklick öffnet die Einstellungen, <b>ctrl + alt + I</b> blendet alle aus und ein."
    ],
    stepsEn: [
      "Download the ZIP and double-click to unpack it.",
      "Drag <b>Dockinseln</b> into the <b>Applications</b> folder and open it. macOS blocks the first launch: System Settings › Privacy &amp; Security › <b>Open Anyway</b>.",
      "Three islands are already there. Drag the handle to move them, right-click for settings, and press <b>ctrl + alt + I</b> to hide or show them all."
    ],
    note: "Dockinseln geht nicht ins Internet und sammelt nichts.",
    noteEn: "Dockinseln does not go online and collects nothing.",
    download: { href: "downloads/dockinseln-mac.zip", name: "Dockinseln-Mac.zip", size: "940 KB", type: "ZIP" },
    manual: { href: "downloads/dockinseln-anleitung.pdf", name: "Dockinseln-Anleitung.pdf", size: "896 KB", type: "PDF" },
    share: "programme/dockinseln.html"
  }
];
