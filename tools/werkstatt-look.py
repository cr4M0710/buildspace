#!/usr/bin/env python3
"""Fügt jeder Werkstatt ein umschaltbares, helles „Modern“-Design hinzu (idempotent).
Aufruf: python3 tools/werkstatt-look.py [datei.html …]  – neue Werkstätten vorher in CFG eintragen
(Familie Bruch-Werkstatt: Eintrag (A, A_EXTRA)). Wahl gilt für alle Werkstätten (localStorage buildspace:werkstatt-look)."""
import re, sys, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INTER = '"Inter",system-ui,-apple-system,"Segoe UI",Roboto,sans-serif'
N = dict(bg='#F5F7FB', surface='#FFFFFF', surface2='#EEF2F7', ink='#0F172A', muted='#5B677A', line='#E3E8EF',
         shadow='0 1px 2px rgba(15,23,42,.05),0 12px 32px -14px rgba(15,23,42,.18)')
A = dict(bg='--bg', surface='--card', surface2='--card2', ink='--ink', muted='--soft', line='--line', shadow='--shadow', font=['--font'])
H = 'html[data-look="modern"]'
A_EXTRA = f'''
{H} .btn:not(.ghost){{box-shadow:0 1px 2px rgba(15,23,42,.08),0 8px 18px -10px rgba(15,23,42,.55)!important}}
{H} .btn.ghost{{background:#fff;box-shadow:0 1px 2px rgba(15,23,42,.05)!important;border-width:1px}}
{H} .btn:active{{transform:translateY(1px)}}
{H} .card,{H} .panel{{border:1px solid #E3E8EF;box-shadow:var(--shadow)}}
{H} header.top h1{{letter-spacing:-.03em;font-weight:800}}
{H} .tabs{{background:#E8EDF4}}
{H} .topic,{H} .exchip,{H} .lvl,{H} .abchip{{border-width:1px;box-shadow:0 1px 2px rgba(15,23,42,.05)}}
{H} .topic[aria-pressed=true]{{box-shadow:0 8px 18px -10px rgba(46,96,153,.8)}}
{H} .merke{{background:linear-gradient(135deg,#EAF2FC,#F7FAFE);border-color:#D6E3F4}}
{H} .say{{background:#F1F5FA}}
'''
FONT_ALL = lambda excl: f'''
{H} body :is(h1,h2,h3,h4,h5,p,span,div,li,a,label,td,th,b,strong,small,em,button,input,select,textarea,summary,legend){excl}{{font-family:{INTER}!important}}
'''
CFG = {
 'bruch-werkstatt.html': (A, A_EXTRA),
 'dezimal-werkstatt.html': (A, A_EXTRA),
 'dreieck-werkstatt.html': (A, A_EXTRA),
 'geometrie-werkstatt.html': (A, A_EXTRA),
 'potenz-werkstatt.html': (A, A_EXTRA),
 'prozent-werkstatt.html': (A, A_EXTRA),
 'stellenwert-werkstatt.html': (A, A_EXTRA),
 'fake-news-werkstatt.html': (dict(bg='--bg', surface='--card', ink='--ink', muted='--muted', line='--line', font=['--head','--body']), ''),
 'html-werkstatt.html': (dict(bg='--bg', surface='--surface', surface2='--sunk', ink='--ink', muted='--muted', line='--line', font=['--f-body','--f-display']), ''),
 'koerper-werkstatt.html': (dict(bg='--bg', surface='--card', ink='--ink', muted='--muted', line='--line', font=['--head','--body'], extra={'--grid':'transparent'}), ''),
 'pythagoras-werkstatt.html': (dict(bg='--paper', surface='--card', ink='--ink', muted='--muted', line='--line', font=['--head','--body'], extra={'--grid':'transparent'}), ''),
 'mindmap-werkstatt.html': (dict(bg='--bg', surface='--panel', surface2='--panel-2', ink='--fg', muted='--muted', line='--line', shadow='--shadow', font=['--ui-font'], extra={'--canvas':'#FBFCFE','--grid':'#D9E0EA'}), ''),
 'parabel-werkstatt.html': (dict(bg='--bg', ink='--ink', muted='--muted', line='--line', surface2='--soft-2', font=['--sans']), ''),
 'zahlen-werkstatt.html': (dict(bg='--bg', surface='--paper', ink='--ink', muted='--ink-soft', line='--line', font=['--font-head','--font-body']), ''),
 'zahlenstrahl-werkstatt.html': (dict(bg='--bg', surface2='--soft', ink='--ink', muted='--muted', line='--rule', font=['--f-body','--f-display']), ''),
 'flaechenwerkstatt.html': (dict(ink='--ink', line='--line', extra={'--head':'#0F172A'}), f'''
{H} body{{background:#F5F7FB!important}}
{H} header.top{{background:#fff;color:#0F172A;border-bottom:1px solid #E3E8EF}}
{H} header.top h1{{color:#0F172A;letter-spacing:-.03em;font-weight:700}}
{H} header.top p{{color:#5B677A;opacity:1}}
{H} nav.tabs{{background:rgba(255,255,255,.88);-webkit-backdrop-filter:blur(12px);backdrop-filter:blur(12px);box-shadow:0 1px 0 #E3E8EF}}
{H} nav.tabs button{{background:transparent;color:#475569}}
{H} nav.tabs button.on{{background:#2E6099;color:#fff;box-shadow:0 8px 18px -10px rgba(46,96,153,.8)}}
{H} .card{{border:1px solid #E3E8EF;box-shadow:{N['shadow']}}}
{H} .chip{{border-width:1px;border-color:#E3E8EF}}
''' + FONT_ALL(':not(.page,.page *)')),
 'winkelwerkstatt.html': (dict(ink='--ink', line='--ln', extra={'--hd':'#0F172A','--ar':'#EEF3FA'}), f'''
{H},{H} body{{background:#F5F7FB!important}}
{H} .top{{background:rgba(255,255,255,.9);-webkit-backdrop-filter:blur(12px);backdrop-filter:blur(12px);color:#0F172A;border-bottom:1px solid #E3E8EF}}
{H} .top .brand{{color:#0F172A}}
{H} .top nav a{{color:#475569}}
{H} .top nav a.on{{background:#2E6099;color:#fff;box-shadow:0 8px 18px -10px rgba(46,96,153,.8)}}
''' + FONT_ALL(':not(#printArea *)')),
}
SW_CSS = '''
.lk-sw{position:fixed;z-index:9991;top:max(14px,env(safe-area-inset-top));right:calc(max(14px,env(safe-area-inset-right)) + 50px);height:42px;display:inline-flex;align-items:center;gap:8px;margin:0;padding:0 12px 0 10px;border-radius:999px;border:1px solid rgba(255,255,255,.3);background:linear-gradient(160deg,rgba(44,46,58,.86),rgba(14,15,20,.82));color:#F4F6FB;font:700 14px/1 "Inter",system-ui,-apple-system,sans-serif;letter-spacing:0;box-shadow:inset 0 1.5px 0 rgba(255,255,255,.28),0 8px 22px rgba(0,0,0,.4);-webkit-backdrop-filter:blur(12px);backdrop-filter:blur(12px);cursor:pointer;touch-action:manipulation;-webkit-tap-highlight-color:transparent}
.lk-sw.lk-solo{right:max(14px,env(safe-area-inset-right))}
.lk-sw:focus-visible{outline:3px solid #8fb2da;outline-offset:2px}
.lk-tr{flex:none;width:34px;height:20px;border-radius:999px;background:rgba(255,255,255,.28);position:relative;transition:background .2s}
.lk-tr::after{content:"";position:absolute;top:2px;left:2px;width:16px;height:16px;border-radius:50%;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,.3);transition:transform .2s}
.lk-sw[aria-checked=true] .lk-tr::after{transform:translateX(14px)}
html[data-look="modern"] .lk-sw{background:rgba(255,255,255,.92);color:#0F172A;border:1px solid #E3E8EF;box-shadow:0 1px 2px rgba(15,23,42,.06),0 10px 24px -10px rgba(15,23,42,.3)}
html[data-look="modern"] .lk-tr{background:#2E6099}
@media (max-width:600px){.lk-sw{padding:0 10px}.lk-sw .lk-lb{display:none}}
@media print{.lk-sw{display:none!important}}
@media (prefers-reduced-motion:reduce){.lk-tr,.lk-tr::after{transition:none}}
'''
HEAD_JS = '<script>try{if(localStorage.getItem("buildspace:werkstatt-look")==="modern")document.documentElement.setAttribute("data-look","modern")}catch(e){}</script>'
BODY_JS = '''<script>(function(){"use strict";
if(/[?&]embed=1/.test(location.search))return;
function init(){
var K="buildspace:werkstatt-look",d=document.documentElement,b=document.createElement("button");
b.type="button";b.className="lk-sw"+(window.TOUR?"":" lk-solo");b.setAttribute("role","switch");b.title="Helles, modernes Design ein- oder ausschalten";
b.innerHTML='<span class="lk-tr" aria-hidden="true"></span><span class="lk-lb">Modern</span>';b.setAttribute("aria-label","Modernes Design");
function set(m){if(m)d.setAttribute("data-look","modern");else d.removeAttribute("data-look");b.setAttribute("aria-checked",String(m));
var t=document.querySelector('meta[name="theme-color"]');if(t){if(!t.dataset.orig)t.dataset.orig=t.content;t.content=m?"#F5F7FB":t.dataset.orig}}
b.addEventListener("click",function(){var m=d.getAttribute("data-look")!=="modern";set(m);try{localStorage.setItem(K,m?"modern":"klassisch")}catch(e){}});
set(d.getAttribute("data-look")==="modern");document.body.appendChild(b);}
if(document.body)init();else document.addEventListener("DOMContentLoaded",init);
})();</script>
'''

def block_after(s, i):
    """Index der schließenden Klammer zum { an Position i."""
    depth = 0
    for j in range(i, len(s)):
        if s[j] == '{': depth += 1
        elif s[j] == '}':
            depth -= 1
            if depth == 0: return j
    return -1

def first_style(s):
    a = s.find('<style'); b = s.find('</style>', a); return s[a:b]

def light_vars(css):
    m = re.search(r':root\s*\{', css)
    j = block_after(css, m.end()-1)
    return dict(re.findall(r'(--[\w-]+)\s*:\s*([^;]+?)\s*(?:;|$)', css[m.end():j], re.M))

def dark_names(css):
    names = set()
    for m in re.finditer(r'@media\s*\(\s*prefers-color-scheme\s*:\s*dark\s*\)\s*\{', css):
        j = block_after(css, m.end()-1); names |= set(re.findall(r'(--[\w-]+)\s*:', css[m.end():j]))
    for m in re.finditer(r'\[data-theme="?dark"?\][^{]*\{', css):
        j = block_after(css, m.end()-1); names |= set(re.findall(r'(--[\w-]+)\s*:', css[m.end():j]))
    return names

PH = lambda css: '@media screen and (max-width:600px){' + css + '}'
POS = {
 'mindmap-werkstatt.html': '.lk-sw{top:calc(max(14px,env(safe-area-inset-top)) + 60px);right:auto;left:max(14px,env(safe-area-inset-left))}',
 'zahlenstrahl-werkstatt.html': '@media screen{body{padding-top:50px}}',
 'fake-news-werkstatt.html': PH('header.top{padding-top:46px}'),
 'html-werkstatt.html': PH('header.top{padding-top:62px}'),
 'parabel-werkstatt.html': PH('header.top{padding-top:54px}'),
 'winkelwerkstatt.html': PH('.top{padding-top:62px}'),
 'flaechenwerkstatt.html': PH('header.top{padding-top:62px}'),
}
def build_css(s, cfg, fn=''):
    vmap, extra = cfg
    css = first_style(s)
    light = light_vars(css); dark = dark_names(css)
    decl = {n: light[n] for n in sorted(dark) if n in light}
    for role, var in vmap.items():
        if role in ('font', 'extra'): continue
        decl[var] = N[role]
    for v in vmap.get('font', []): decl[v] = INTER
    decl.update(vmap.get('extra', {}))
    body = ';'.join(f'{k}:{v}' for k, v in decl.items())
    out = '<style id="look-modern">\n/* Umschaltbares helles „Modern“-Design (Schalter oben rechts) */\n'
    out += SW_CSS + POS.get(fn, '') + '\n@media screen{\n'
    out += f'html[data-look="modern"]:not(#_m){{{body};color-scheme:light}}\n'
    out += f'{H} body{{-webkit-font-smoothing:antialiased;-moz-osx-font-smoothing:grayscale}}\n'
    out += extra.strip() + '\n}\n</style>'
    return out

def process(fn):
    p = os.path.join(ROOT, fn); s = open(p, encoding='utf8').read()
    s = re.sub(r'\n?<link rel="stylesheet" href="assets/fonts/inter.css" data-look>', '', s)
    s = re.sub(r'\n?<style id="look-modern">.*?</style>', '', s, flags=re.S)
    s = s.replace('\n' + HEAD_JS, '').replace(HEAD_JS, '')
    s = re.sub(r'<script>\(function\(\)\{"use strict";\nif\(/\[\?&\]embed=1/.*?\n\}\)\(\);</script>\n', '', s, flags=re.S)
    add = '\n<link rel="stylesheet" href="assets/fonts/inter.css" data-look>\n' + build_css(s, CFG[fn], fn) + '\n' + HEAD_JS + '\n'
    i = s.find('</head>'); s = s[:i].rstrip('\n') + add + s[i:]
    # Schalter-Skript vor TOUR / tour.js / protect.js / </body>
    for mk in ['<script defer src="tour.js"', '<script defer data-category', '</body>']:
        k = s.rfind(mk)
        if k >= 0: break
    s = s[:k] + BODY_JS + s[k:]
    open(p, 'w', encoding='utf8').write(s)
    return fn

if __name__ == '__main__':
    for fn in (sys.argv[1:] or CFG): print('ok', process(fn))
