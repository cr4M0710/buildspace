#!/usr/bin/env python3
"""App-Symbole bauen und in die Seiten eintragen.
  python3 tools/grafiken/app-icons/bauen.py <slug> …   einzelne Symbole
  python3 tools/grafiken/app-icons/bauen.py            alle mit Motiv in motive.py
  … --nur-eintragen                                    nur <head> und .webmanifest
Braucht einmalig: pip install playwright pillow fonttools brotli. Ablauf und Regeln: LIESMICH.md"""
import io, json, os, re, sys
HIER = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HIER)
from formen import ROOT, reset, defs
from motive import M
AUS = os.path.join(ROOT, 'assets', 'app-icons')
def svg(slug): reset(); s = M[slug](); return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024"><defs>%s</defs>%s</svg>' % (defs(), s)
def zeichnen(slugs):
    from playwright.sync_api import sync_playwright
    from PIL import Image
    with sync_playwright() as p:
        b = p.chromium.launch(args=['--no-sandbox']); g = b.new_page(viewport={'width': 1024, 'height': 1024})
        for s in slugs:
            q = svg(s); open(os.path.join(AUS, 'svg', s + '.svg'), 'w', encoding='utf8').write(q); g.set_content('<style>*{margin:0}svg{display:block}</style>' + q); i = Image.open(io.BytesIO(g.screenshot())).convert('RGB')
            for n in (512, 192, 180, 32): i.resize((n, n), Image.LANCZOS).save(os.path.join(AUS, '%s-%d.png' % (s, n)), optimize=True)
        b.close()
def eintragen(slug):
    f = os.path.join(ROOT, slug + '.html')
    if not os.path.exists(f): return 'keine Seite'
    h = open(f, encoding='utf8', newline='').read(); nl = '\r\n' if '\r\n' in h[:2000] else '\n'; k = h.lower().index('</head>'); kopf, rest = h[:k], h[k:]
    t = re.search(r'<title>(.*?)</title>', kopf, re.S); titel = re.sub(r'\s+', ' ', t.group(1)).strip() if t else slug; kurz = re.split(r'\s+[–—|(·-]|:', titel)[0].strip().replace('&amp;', '&').replace('Unterrichtseinheit ', 'UE '); titel = titel.replace('&amp;', '&')
    a = re.search(r'apple-mobile-web-app-title"\s+content="([^"]+)"', kopf); kurz = a.group(1).replace('&amp;', '&') if a else kurz; farbe = (re.search(r'name="theme-color"[^>]*content="(#[0-9a-fA-F]{6})"', kopf) or [0, '#1c3d74'])[1]
    kopf = re.sub(r'[ \t]*<link\b[^>]*\brel="(?:shortcut icon|icon|apple-touch-icon|manifest)"[^>]*>[ \t]*(?:\r?\n)?', '', kopf)
    neu = ['<link rel="icon" type="image/png" sizes="32x32" href="assets/app-icons/%s-32.png">' % slug, '<link rel="icon" type="image/png" sizes="192x192" href="assets/app-icons/%s-192.png">' % slug, '<link rel="apple-touch-icon" sizes="180x180" href="assets/app-icons/%s-180.png">' % slug, '<link rel="manifest" href="%s.webmanifest">' % slug]
    if 'apple-mobile-web-app-capable' not in kopf: neu.append('<meta name="apple-mobile-web-app-capable" content="yes">')
    if not a: neu.append('<meta name="apple-mobile-web-app-title" content="%s">' % kurz.replace('&', '&amp;').replace('"', '&quot;'))
    i = re.search(r'</title>[ \t]*(?:\r?\n)?', kopf).end() if t else len(kopf); kopf = kopf[:i] + ('' if kopf[:i].endswith('\n') else nl) + nl.join(neu) + nl + kopf[i:]
    if kopf + rest != h: open(f, 'w', encoding='utf8', newline='').write(kopf + rest)
    d = dict(name=titel, short_name=kurz, id=slug + '.html', lang='de', start_url=slug + '.html', scope=slug + '.html', display='standalone', orientation='any', background_color=farbe, theme_color=farbe, icons=[dict(src='assets/app-icons/%s-%d.png' % (slug, n), sizes='%dx%d' % (n, n), type='image/png', **({'purpose': 'any maskable'} if n == 512 else {})) for n in (180, 192, 512)])
    open(os.path.join(ROOT, slug + '.webmanifest'), 'w', encoding='utf8').write(json.dumps(d, ensure_ascii=False, indent=2) + '\n'); return 'ok'
if __name__ == '__main__':
    a = [x.removesuffix('.html') for x in sys.argv[1:] if not x.startswith('--')] or list(M); fehlt = [x for x in a if x not in M]
    if fehlt: sys.exit('Kein Motiv in motive.py: ' + ', '.join(fehlt))
    if '--nur-eintragen' not in sys.argv: zeichnen(a)
    if '--nur-zeichnen' not in sys.argv:
        for s in a: r = eintragen(s); r == 'ok' or print(s, r)
    print(len(a), 'Symbole fertig')
