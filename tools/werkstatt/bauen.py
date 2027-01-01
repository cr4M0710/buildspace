"""Baut Werkstatt-Seiten nach dem Mindeststandard (Vorbild flaechenwerkstatt.html) als eine eigenständige Datei.
Neu bauen:  seite(slug, titel, …) aus einem kurzen Skript aufrufen.
Stil nachziehen:  python3 tools/werkstatt/bauen.py stil   (schreibt stil.css in alle Seiten mit <style id="werkstatt-stil">)
Symbole nachziehen: python3 tools/werkstatt/bauen.py symbole <datei.html>   (Lucide, Ordner in LUCIDE)"""
import re, sys, os, glob
HIER = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HIER))
LUCIDE = os.environ.get('LUCIDE', '/home/claude/t/node_modules/lucide-static/icons/')
lies = lambda p: open(p, encoding='utf8').read()
STIL = lambda: lies(HIER + '/stil.css')

def symbol(n):
    s = lies(LUCIDE + n + '.svg'); s = s[s.index('<svg'):]
    return f'<symbol id="i-{n}" viewBox="0 0 24 24">' + re.sub(r'\s+', ' ', s[s.index('>') + 1:s.rindex('</svg>')]).strip() + '</symbol>'

def sprite(text):
    da = lambda n: os.path.exists(LUCIDE + n + '.svg')
    namen = set(re.findall(r'\{\{([a-z0-9-]+)\}\}', text)) | set(re.findall(r'#i-([a-z0-9-]+)', text))
    for arg in re.findall(r"\b(?:ic|knopf)\(([^()]*)\)", text): namen |= {x for x in re.findall(r"'([a-z0-9-]+)'", arg) if da(x)}
    return '<svg id="symbole" width="0" height="0" style="position:absolute" aria-hidden="true">' + ''.join(symbol(n) for n in sorted(namen)) + '</svg>'

ic_html = lambda t: re.sub(r'\{\{([a-z0-9-]+)\}\}', r'<svg class="ic" aria-hidden="true"><use href="#i-\1"/></svg>', t)

def seite(slug, titel, beschreibung, css, body, js, tour, extra_head='', extra_skripte='', kategorie='schule', kurzcheck=False):
    if kurzcheck: js += '\n</script>\n<script id="kurzcheck">\n' + lies(HIER + '/kurzcheck.js')
    vorbild = lies(ROOT + '/flaechenwerkstatt.html')
    lk = vorbild[vorbild.index('/* Schalter hell/dunkel */'):]; lk = lk[:lk.index('</style>')]
    i = vorbild.index('<script>(function(){"use strict";\nif(/[?&]embed'); schalter = vorbild[i:vorbild.index('</script>', i) + 9]
    og = f'assets/og/{slug}.jpg'
    meta = ''
    if os.path.exists(f'{ROOT}/{og}'):
        meta = f'''<meta property="og:type" content="website">
<meta property="og:site_name" content="buildspace">
<meta property="og:title" content="{titel} – buildspace">
<meta property="og:description" content="{beschreibung}">
<meta property="og:url" content="https://buildspaceos.de/{slug}.html">
<meta property="og:image" content="https://buildspaceos.de/{og}">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta name="twitter:card" content="summary_large_image">
'''
    html = f'''<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover">
<title>{titel}</title>
<meta name="theme-color" content="#F3F6FB">
<meta name="description" content="{beschreibung}">
{meta}<link rel="icon" type="image/png" sizes="32x32" href="assets/app-icons/{slug}-32.png">
<link rel="icon" type="image/png" sizes="192x192" href="assets/app-icons/{slug}-192.png">
<link rel="apple-touch-icon" sizes="180x180" href="assets/app-icons/{slug}-180.png">
<link rel="manifest" href="{slug}.webmanifest">
<link rel="stylesheet" href="assets/fonts/inter.css"><link rel="stylesheet" href="assets/fonts/bricolage-grotesque.css">
<link rel="stylesheet" href="assets/fonts/fredoka.css"><link rel="stylesheet" href="assets/fonts/nunito.css">
<script>(function(){{var l="modern";try{{l=localStorage.getItem("buildspace:werkstatt-look")||l}}catch(e){{}}document.documentElement.setAttribute("data-look",l==="dunkel"?"dunkel":"modern")}})()</script>
<style id="werkstatt-stil">
{STIL()}</style>
<style>
{css.strip()}
{lk}</style>
{extra_head}<script src="knopf.js"></script>
</head>
<body>
@@SPRITE@@
{ic_html(body.strip())}
<script>
{js.strip()}
</script>
<script>document.addEventListener("DOMContentLoaded",function(){{document.documentElement.classList.toggle("bs",!!document.querySelector('script[src$="protect.js"]')&&!/[?&]embed=1/.test(location.search))}})</script>
{tour.strip()}
{schalter}
{extra_skripte}<script defer src="tour.js"></script>
<script defer data-category="{kategorie}" src="protect.js"></script>
</body>
</html>
'''
    html = html.replace('@@SPRITE@@', sprite(body + js))
    open(f'{ROOT}/{slug}.html', 'w', encoding='utf8').write(html)
    em = re.findall('[\U0001F000-\U0001FAFF\u2600-\u27BF\u2B00-\u2BFF\u23E9-\u23FA\u25A0-\u25CA\u27F3\u27F2\u21BB\u21BA\uFE0F]', html[html.index('<body>'):])
    print(slug, len(html) // 1024, 'KB, Emojis:', em)

if __name__ == '__main__':
    if sys.argv[1:2] == ['stil']:
        for p in sorted(glob.glob(ROOT + '/*.html')):
            t = lies(p); m = re.search(r'(<style id="werkstatt-stil">\n).*?(</style>)', t, re.S)
            if m: t = t[:m.end(1)] + STIL() + t[m.start(2):]; t = re.sub(r'(<script id="kurzcheck">\n).*?(\n</script>)', lambda k: k.group(1) + lies(HIER + '/kurzcheck.js').strip() + k.group(2), t, flags=re.S); open(p, 'w', encoding='utf8').write(t); print('Stil', os.path.basename(p))
    elif sys.argv[1:2] == ['symbole']:
        p = os.path.join(ROOT, sys.argv[2]); t = lies(p); o = re.sub(r'<svg id="symbole".*?</svg>', '', t, count=1, flags=re.S)
        open(p, 'w', encoding='utf8').write(re.sub(r'<svg id="symbole".*?</svg>', lambda _: sprite(o), t, count=1, flags=re.S))
    else: print(__doc__)
