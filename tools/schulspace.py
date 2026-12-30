#!/usr/bin/env python3
"""Baut Schulspace-Fassungen der buildspace-Tools.

Aufruf:  OUT=/pfad/zum/ziel python3 tools/schulspace.py kritzelei.html spielesalon.html …
Die Dateien im Repo bleiben unverändert; neue Online-Spiele brauchen ggf. einen Eintrag in PATCHES.

Schulspace kann nur eine einzelne HTML-Datei aufnehmen und entfernt PeerJS.
Deshalb: lokale Schriften und tour.js/cursor.js/knopf.js/flott.js/szene.js/stil.js/koerper.js einbetten, protect.js und
Icon-Links entfernen, relative Links absolut machen, PeerJS entfernen und
Online-Modi ausblenden (je Datei unten in PATCHES).
"""
import base64, gzip, re, sys, os

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.environ.get('OUT', os.path.join(REPO, '..', 'schulspace'))
SITE = 'https://buildspaceos.de/'

def read(p): return open(os.path.join(REPO, p), encoding='utf-8').read()

def font_css(css_rel):
    css = read(css_rel)
    base = os.path.dirname(css_rel)
    out = []
    for block in re.findall(r'@font-face\s*{[^}]*}', css):
        m = re.search(r'url\(["\']?([^)"\']+)["\']?\)', block)
        if not m or 'latin-ext' in m.group(1): continue      # nur Latein (inkl. ä ö ü ß), klein halten
        data = base64.b64encode(open(os.path.join(REPO, base, m.group(1)), 'rb').read()).decode()
        block = block.replace(m.group(0), "url(data:font/woff2;base64," + data + ")")
        block = re.sub(r'\s*unicode-range:[^;]*;', '', block)
        out.append(block)
    return '\n'.join(out)

NOTE_CSS = ".ss-note{margin:10px auto;max-width:640px;padding:8px 14px;border-radius:12px;font:14px/1.45 system-ui,-apple-system,sans-serif;background:rgba(255,255,255,.12);color:inherit;border:1px solid rgba(127,127,127,.35);text-align:center}"

def convert(name, patch):
    s = read(name)
    n0 = len(s)
    # 1) PeerJS-Skripte (CDN + document.write-Fallback)
    s = re.sub(r'[ \t]*<script[^>]*src="[^"]*peerjs[^"]*"[^>]*>\s*</script>[ \t]*\n?', '', s)
    s = re.sub(r'[ \t]*<script>window\.Peer\|\|document\.write\([^\n]*peerjs[^\n]*</script>[ \t]*\n?', '', s)
    # übrige PeerJS-/Firebase-Adressen im Code entschärfen (werden ohnehin nicht mehr geladen)
    s = re.sub(r'https://[a-z0-9./@-]*peerjs[a-z0-9./@-]*', '', s)
    s = re.sub(r"https://www\.gstatic\.com/firebasejs/[0-9.]+/", '', s)
    # 2) Schriften einbetten
    def fontrep(m): return '<style>\n' + font_css(m.group(1)) + '\n</style>'
    s = re.sub(r'<link[^>]*href="(assets/fonts/[^"]+\.css)"[^>]*>', fontrep, s)
    # 3) Icons / Favicon (gibt es auf Schulspace nicht)
    s = re.sub(r'[ \t]*<link[^>]*rel="(?:icon|apple-touch-icon|shortcut icon)"[^>]*>[ \t]*\n?', '', s)
    s = re.sub(r'[ \t]*<link[^>]*href="favicon\.ico"[^>]*>[ \t]*\n?', '', s)
    s = re.sub(r'[ \t]*<link[^>]*rel="manifest"[^>]*>[ \t]*\n?', '', s)
    # 3b) Vorschau-Tags für Link-Vorschauen (og:/twitter:) – verweisen auf Bilder auf buildspace, die Schulspace entfernt
    s = re.sub(r'[ \t]*<meta[^>]*(?:property|name)="(?:og|twitter):[^"]*"[^>]*>[ \t]*\n?', '', s)
    # 4) protect.js (Login/Freigabe von buildspace) entfällt
    s = re.sub(r'[ \t]*<script[^>]*src="protect\.js"[^>]*>\s*</script>[ \t]*\n?', '', s)
    # 5) tour.js / cursor.js / knopf.js einbetten
    for js in ('tour.js', 'cursor.js', 'knopf.js', 'flott.js', 'szene.js', 'stil.js', 'koerper.js', 'jolt-welt.js', 'qrcode-generator.js'):
        code = re.sub(r'^/\*.*?\*/\s*', '', read(js), count=1, flags=re.S).replace('</script', '<\\/script')
        s = re.sub(r'<script[^>]*src="' + re.escape(js) + r'"[^>]*>\s*</script>', lambda m: '<script>\n' + code + '\n</script>', s)
    # 5b) Jolt-Physik: Module von Adressen sind auf Schulspace gesperrt -> gepackt als Text einbetten und direkt ausführen
    lade = "import(ORT + 'assets/jolt/jolt-physics.wasm-compat.js').then(m => m.default())"
    if lade in s and patch and patch.get('jolt'):
        kern = read('assets/jolt/jolt-physics.wasm-compat.js')
        assert kern.count('export default') == 1 and kern.count('import.meta.url') >= 1
        kern = kern.replace('import.meta.url', '""').replace('export default', 'return')
        b64 = base64.b64encode(gzip.compress(kern.encode('utf-8'), 9)).decode()
        s = s.replace(lade, "(async () => { const t = atob(document.getElementById('ss-jolt').textContent.trim()), u = new Uint8Array(t.length); for (let i = 0; i < t.length; i++) u[i] = t.charCodeAt(i); const c = await new Response(new Blob([u]).stream().pipeThrough(new DecompressionStream('gzip'))).text(); return new Function(c)()(); })()")
        i = s.index('<script', s.index('<body'))
        s = s[:i] + '<script type="text/plain" id="ss-jolt">' + b64 + '</script>\n' + s[i:]
    # 6) relative Links auf buildspace
    s = re.sub(r'href="([a-z0-9-]+\.html)"', lambda m: 'href="' + SITE + m.group(1) + '" target="_blank" rel="noopener"', s)
    # 6b) Spickzettel-Bilder (in JS zusammengesetzte Pfade) von buildspace laden
    for q in ('`', "'", '"'):
        s = s.replace(q + 'assets/spickzettel/', q + SITE + 'assets/spickzettel/')
    # 6c) Bilder der Flächen- und Körper-Werkstatt als Daten einbetten (fremde Server sind auf Schulspace gesperrt)
    def bild(m):
        with open(os.path.join(REPO, m.group(0)), 'rb') as f:
            return 'data:image/webp;base64,' + base64.b64encode(f.read()).decode()
    m = re.search(r"const P_='(assets/[a-z-]+/)';", s)   # Bildordner als Konstante (Zahlen-Werkstatt)
    if m: s = re.sub(r"P_\+'([a-z]+\.webp)'", lambda x: "'" + m.group(1) + x.group(1) + "'", s)
    s = re.sub(r'assets/(?:flaechen-koerper|brueche|prozent|dezimal|stellenwert|strahl|geometrie|dreieck|winkel|potenz|pythagoras|parabel|zahlen|zufall|waage)/[a-z]+\.webp', bild, s)
    # 7) dateispezifische Anpassungen
    if patch:
        for a, b in patch.get('replace', []):
            assert s.count(a) == 1, (name, a[:60], s.count(a))
            s = s.replace(a, b)
        css = patch.get('css', '')
        if css:
            s = s.replace('</head>', '<style>/* Schulspace: ohne Online-Modus */\n' + NOTE_CSS + '\n' + css + '\n</style>\n</head>', 1)
        js = patch.get('js', '')
        if js:
            i = s.rindex('</body>')   # das letzte: davor kann </body> auch in einem JS-Text stehen
            s = s[:i] + '<script>/* Schulspace */\n' + js + '\n</script>\n' + s[i:]
    # Prüfen: keine lokalen Abhängigkeiten mehr, kein PeerJS-Tag
    left = re.findall(r'(?:src|href)="(?!https?:|data:|#|mailto:|javascript:|\$\{|\'\+)([^"]+\.(?:js|css|png|ico|html))"', s)
    assert not left, (name, left)
    assert not re.search(r'<script[^>]*src="[^"]*peerjs', s), name
    os.makedirs(OUT, exist_ok=True)
    out = os.path.join(OUT, name)
    open(out, 'w', encoding='utf-8').write(s)
    return out, n0, len(s)

TOUR_FILTER = """(function(){var T=window.TOUR;if(!T||!T.steps)return;var bad=%s;T.steps=T.steps.filter(function(st){return !(st.sel&&bad.some(function(b){return st.sel.indexOf(b)>-1}))&&!/online|beitreten|raumcode|hosten|mehrspieler|mitspielen per|per code|qr-code/i.test((st.title||'')+' '+(st.has||''));});})();"""

def tour_filter(bad): return TOUR_FILTER % repr(bad).replace("'", '"')

def note(sel_js, text, where='afterend'):
    return "(function(){var t=document.querySelector(%r);if(!t)return;var n=document.createElement('p');n.className='ss-note';n.textContent=%r;t.insertAdjacentElement(%r,n);})();" % (sel_js, text, where)

HINT = 'Mit mehreren Geräten online spielen geht auf buildspaceos.de.'

PATCHES = {
 'kritzelei.html': {
   'css': '#cardOnline{display:none!important}.start-grid{grid-template-columns:1fr!important;max-width:620px;margin-inline:auto}',
   'replace': [('Online mit Raumcode oder zusammen an einem Gerät, zum Beispiel am iPad mit Beamer.', 'Alle spielen zusammen an einem Gerät, zum Beispiel am iPad mit Beamer.')],
   'js': note('#cardLocal', HINT),
 },
 'stundenblick.html': {   # Live per QR-Code braucht Firebase -> ausblenden, alles andere läuft ohne Netz
   'css': '[data-m="live"],[data-a="join"]{display:none!important}header.top{padding-left:14px!important}',
   'replace': [
     ("<p>Einzige Ausnahme ist „Live per QR-Code“: Die Antworten laufen über Firebase (Google) und sind nur für dein Gerät lesbar. Sobald du die Abfrage beendest, werden sie dort gelöscht und bleiben nur hier.</p>", "<p>Live-Abstimmung per QR-Code auf mehreren Geräten gibt es auf buildspaceos.de.</p>"),
     ("live per QR-Code, Gerät herumgeben, am Board, ohne Geräte oder drucken", "Gerät herumgeben, am Board, ohne Geräte oder drucken"),
   ],
 },
 'lernwerk.html': {   # ohne Konto und Live-Modus; Links und QR-Codes für Lernende öffnen die Fassung auf buildspaceos.de
   'css': '#authBox,#loginCard,#pLive,.modal [data-m="live"],#cpLogin{display:none!important}',
   'replace': [
     ('  try { if (!window.QRCode) await loadScript(QR_LIB); el.innerHTML', '  try { el.innerHTML'),
     ('const QR_LIB = "https://cdnjs.cloudflare.com/ajax/libs/qrcodejs/1.0.0/qrcode.min.js";\n', ''),
     ('  load() {\n    if (this._p) return this._p;', '  load() {\n    return Promise.reject({ code: "load" });   // Schulspace: kein Konto, Speicherung nur auf diesem Gerät\n    if (this._p) return this._p;'),
     ('async function shareModal(a) {\n  const base = location.origin + location.pathname;', 'async function shareModal(a) {\n  const base = "https://buildspaceos.de/lernwerk.html";'),
     ('async function colleagueModal(a) {\n  const base = location.origin + location.pathname;', 'async function colleagueModal(a) {\n  const base = "https://buildspaceos.de/lernwerk.html";'),
     ('Ohne Anmeldung steckt der ganze Inhalt im Link. Spätere Änderungen brauchen einen neuen Link. <a href="#" id="shLogin">Mit Google anmelden</a> für kurze, dauerhafte Links.', 'Der ganze Inhalt steckt im Link und öffnet sich auf buildspaceos.de. Spätere Änderungen brauchen einen neuen Link.'),
     ('  $("#shLogin", m.el).onclick = (e) => { e.preventDefault(); m.close(); Fb.signIn(); };\n', ''),
     ('Der Link ist zu lang für einen QR-Code. Melde dich an, dann wird der Link kurz.', 'Der Inhalt ist zu groß für einen QR-Code. Verschicke stattdessen den Link.'),
     (' Mit Anmeldung wird er kurz – oder sende die Datei.', ' Sende sonst einfach die Datei.'),
     ('Ohne Anmeldung steckt der Inhalt im Link – spätere Änderungen', 'Der Inhalt steckt im Link – spätere Änderungen'),
     ('"Sie liegt evtl. in deinem Konto – melde dich an."', '"Sie wurde gelöscht oder liegt auf einem anderen Gerät."'),
     # Druckansicht: eingebettete Schriften statt Links auf assets/fonts
     ('${["nunito", "fredoka"].map((f) => `<link rel="stylesheet" href="${esc(new URL("assets/fonts/" + f + ".css", location.href).href)}">`).join("")}<style>', '<style>${$$("style").map((x) => x.textContent).filter((x) => /^\\s*@font-face/.test(x)).slice(0, 2).join("")}'),
     (' – mit Google-Anmeldung, Cloud-Speicher und Schüler-Link per QR-Code.', ' – mit Schüler-Link per QR-Code.'),
     (' und <b>Live</b> (alle iPads spielen gemeinsam)', ''),
   ],
   'js': tour_filter(['#loginBig']),
 },
 'gleichungs-waage.html': {
   'css': '.leiste>div{padding-right:146px!important}@media (max-width:1139px){.leiste>div{padding-right:14px!important}}#modes .pick[data-mode="net"],#netTabs{display:none!important}#modes{grid-template-columns:repeat(auto-fit,minmax(200px,1fr))!important}',
   'replace': [('Allein, zu zweit an einem Gerät oder an zwei Geräten mit Code.', 'Allein oder zu zweit abwechselnd an einem Gerät.')],
   'js': note('#modes', HINT),
 },
 'funktionsleiter.html': {   # nur „Allein klettern“; das Klassenspiel braucht PeerJS
   'css': '#joinB,#hostB{display:none!important}.wege{grid-template-columns:minmax(0,560px)!important}.leiste>div{padding-right:146px!important}',
   'js': tour_filter(['#joinB', '#hostB']),
 },
 'zufalls-labor.html': {'jolt': True, 'css': '.leiste>div{padding-right:146px!important}@media (max-width:1139px){.leiste>div{padding-right:14px!important}}'},
 'millionenquiz.html': {},   # blendet das Klassenspiel ohne PeerJS selbst aus
 'spielesalon.html': {
   'css': '.card:has(#inCode),#joinNote,#mFriends{display:none!important}',
   'replace': [('allein gegen Bots, zu zweit an einem Gerät oder mit Freunden per Code.</p>', 'gegen Bots in drei Stufen oder zu zweit an einem Gerät.</p>')],
   'js': tour_filter(['#inCode', '#btnJoin']) + note('#gGrid', HINT),
 },
 'turnier-arena.html': {
   'css': '#btnHost,#joinNote,.card:has(#inCode){display:none!important}.grid2:has(#btnSolo){grid-template-columns:1fr!important}',
   'replace': [('<p>13 Minispiele · K.-o.-System · allein gegen Bots oder mit Freunden per QR-Code</p>', '<p>13 Minispiele · K.-o.-System · gegen Bots</p>')],
   'js': tour_filter(['#btnHost', '#inCode', '#btnJoin']) + note('.grid2', HINT),
 },
 'escape-room-baukasten-3d.html': {
   # eingebettete PeerJS-Bibliothek entfernen -> netAvailable() ist false, Team-Modus erscheint nicht
   'replace': [],
   'css': '.card:has(#join-room){display:none!important}',
   'js': tour_filter(['#join-room']),
 },
 'blockwerk.html': {
   'css': '#acct-box,#btn-taskworld,#btn-multi,#pause .mp-box,.mp-box:has(#btn-host){display:none!important}',
   'replace': [
     ("function loadPeerJS() {\n  if (window.Peer) return Promise.resolve();", "function loadPeerJS() {\n  return Promise.reject({ type: 'peerjs' });   // Schulspace: kein Mehrspieler\n  if (window.Peer) return Promise.resolve();"),
     ("function ensureFbPart(file, ok) {\n  if (ok()) return Promise.resolve();", "function ensureFbPart(file, ok) {\n  return Promise.reject({ code: 'load' });   // Schulspace: kein Konto, Welten nur auf diesem Gerät\n  if (ok()) return Promise.resolve();"),
   ],
   'js': tour_filter(['#acct-box', '#btn-multi', '#btn-taskworld']) + note('#btn-single', 'Deine Welten werden auf diesem Gerät gespeichert. Konto, Aufgabenwelten und Mehrspieler gibt es auf buildspaceos.de.'),
 },
}

if __name__ == '__main__':
    for name in sys.argv[1:]:
        p = PATCHES.get(name)
        if name == 'escape-room-baukasten-3d.html':
            s = read(name)
            a = s.index('<script>\n(()=>{function e(e,t,n,r){Object.defineProperty')
            b = s.index('</script>', a) + len('</script>')
            assert 'peerjs.min.js.map' in s[a:b]
            p = dict(p); p['replace'] = [(s[a:b], '<!-- Schulspace: PeerJS entfernt -->')]
        if name == 'blockwerk.html':
            # Schulspace lässt keine Module von fremden Servern zu: Three.js fest einbauen
            s = read(name)
            im = s[s.index('<script type="importmap">'):]; im = im[:im.index('</script>') + len('</script>')]
            p = dict(p); p['replace'] = p['replace'] + [
                (im, '<script>\n' + read('tools/lib/three-0.160.0.min.js') + '\n</script>'),
                ("import * as THREE from 'three';", 'const THREE = window.THREE;'),
            ]
        if name == 'spielesalon.html':   # Vorschaubilder der Spiele einbetten
            import json
            d = os.path.join(REPO, 'assets/spielesalon')
            b = {f[:-5]: 'data:image/webp;base64,' + base64.b64encode(open(os.path.join(d, f), 'rb').read()).decode() for f in sorted(os.listdir(d)) if f.endswith('.webp')}
            p = dict(p); p['replace'] = p['replace'] + [('<main id="sMenu"', '<script>window.SALON_BILDER=' + json.dumps(b) + ';</script>\n<main id="sMenu"')]
        if name == 'lernwerk.html':
            p = dict(p); p['replace'] = p['replace'] + [('<div id="app"></div>', '<div id="app"></div>\n<script>\n' + read('tools/lib/qrcodejs-1.0.0.min.js') + '\n</script>')]
        if name == 'geoheft.html':
            # PDF-Import: pdf.js liegt als Text in der Seite und wird erst beim Einfügen einer PDF gestartet
            laden = "for(const i of ['ss-pdfw','ss-pdfjs']){const s=document.createElement('script');s.textContent=document.getElementById(i).textContent;document.head.appendChild(s)}"
            texte = ''.join('<script type="text/plain" id="%s">%s</script>\n' % (i, read('tools/lib/' + f)) for i, f in
                            (('ss-pdfw', 'pdf-3.11.174.worker.min.js'), ('ss-pdfjs', 'pdf-3.11.174.min.js')))
            p = dict(p or {}); p['replace'] = p.get('replace', []) + [('await loadScript(PDFJS);', laden), ('</body>', texte + '</body>')]
        out, n0, n1 = convert(name, p)
        print(f'{name}: {n0//1024} KB -> {n1//1024} KB')
