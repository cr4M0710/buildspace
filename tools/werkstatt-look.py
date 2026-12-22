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
 'holzkunde-werkstatt.html': (A, A_EXTRA),
 'potenz-werkstatt.html': (A, A_EXTRA),
 'prozent-werkstatt.html': (A, A_EXTRA),
 'stellenwert-werkstatt.html': (A, A_EXTRA),
 'sol-zusammenleben-schule.html': (A, A_EXTRA),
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
.lk-sw{position:fixed;z-index:9991;top:max(14px,env(safe-area-inset-top));right:calc(max(14px,env(safe-area-inset-right)) + 50px);width:76px;height:42px;display:block;margin:0;padding:0;border-radius:999px;border:1px solid rgba(255,255,255,.3);background:linear-gradient(160deg,rgba(44,46,58,.86),rgba(14,15,20,.82));color:#F4F6FB;box-shadow:inset 0 1.5px 0 rgba(255,255,255,.28),0 8px 22px rgba(0,0,0,.4);-webkit-backdrop-filter:blur(12px);backdrop-filter:blur(12px);cursor:pointer;touch-action:manipulation;-webkit-tap-highlight-color:transparent}
.lk-sw.lk-solo{right:max(14px,env(safe-area-inset-right))}
.lk-sw:focus-visible{outline:3px solid #8fb2da;outline-offset:2px}
.lk-k{position:absolute;top:4px;left:4px;width:32px;height:32px;border-radius:50%;background:#fff;box-shadow:0 1px 4px rgba(0,0,0,.35);transition:transform .25s cubic-bezier(.3,.7,.3,1)}
.lk-sw[aria-checked=true] .lk-k{transform:translateX(34px);background:#2B3547}
.lk-sw svg{position:absolute;top:11px;width:18px;height:18px;transition:color .25s,opacity .25s}
.lk-sun{left:11px;color:#E8A317}
.lk-moon{right:11px;color:rgba(244,246,251,.55)}
.lk-sw[aria-checked=true] .lk-sun{color:rgba(244,246,251,.55)}
.lk-sw[aria-checked=true] .lk-moon{color:#F4F6FB}
html[data-look="modern"] .lk-sw{background:#fff;border:1px solid #E3E8EF;box-shadow:0 1px 2px rgba(15,23,42,.06),0 10px 24px -10px rgba(15,23,42,.3)}
html[data-look="modern"] .lk-k{background:#FDF3DC;box-shadow:0 1px 3px rgba(15,23,42,.2)}
html[data-look="modern"] .lk-moon{color:#94A3B8}
@media print{.lk-sw{display:none!important}}
@media (prefers-reduced-motion:reduce){.lk-k,.lk-sw svg{transition:none}}
'''
HEAD_JS = '<script>try{var lk=localStorage.getItem("buildspace:werkstatt-look");if(lk==="modern"||lk==="dunkel")document.documentElement.setAttribute("data-look",lk)}catch(e){}</script>'
BODY_JS = '''<script>(function(){"use strict";
if(/[?&]embed=1/.test(location.search))return;
function init(){
var K="buildspace:werkstatt-look",d=document.documentElement,b=document.createElement("button"),mq=window.matchMedia?matchMedia("(prefers-color-scheme: dark)"):null;
b.type="button";b.className="lk-sw"+(window.TOUR?"":" lk-solo");b.setAttribute("role","switch");b.setAttribute("aria-label","Dunkles Design");b.title="Hell oder dunkel";
b.innerHTML='<span class="lk-k" aria-hidden="true"></span><svg class="lk-sun" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="4.6" fill="currentColor"/><g stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M12 1.8v2.6M12 19.6v2.6M1.8 12h2.6M19.6 12h2.6M4.8 4.8l1.8 1.8M17.4 17.4l1.8 1.8M4.8 19.2l1.8-1.8M17.4 6.6l1.8-1.8"/></g></svg><svg class="lk-moon" viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="M20.5 14.6A8.6 8.6 0 0 1 9.4 3.5a.7.7 0 0 0-.9-.9A9.8 9.8 0 1 0 21.4 15.5a.7.7 0 0 0-.9-.9z"/></svg>';
function look(){return d.getAttribute("data-look")||""}
function dark(){var l=look();return l==="dunkel"||(l!=="modern"&&!!(mq&&mq.matches))}
function sync(){var k=dark();b.setAttribute("aria-checked",String(k));var t=document.querySelector('meta[name="theme-color"]');if(t){if(!t.dataset.orig)t.dataset.orig=t.content;var l=look();t.content=l==="modern"?"#F5F7FB":l==="dunkel"?"#141a24":t.dataset.orig}}
b.addEventListener("click",function(){var n=dark()?"modern":"dunkel";d.setAttribute("data-look",n);try{localStorage.setItem(K,n)}catch(e){}sync()});
if(mq){if(mq.addEventListener)mq.addEventListener("change",sync);else if(mq.addListener)mq.addListener(sync)}
sync();document.body.appendChild(b);}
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

import colorsys
D = 'html[data-look="dunkel"]'
def _rgb(c):
    c=c.strip().lower()
    if c=='white': return (1,1,1)
    if c=='black': return (0,0,0)
    m=re.fullmatch(r'#([0-9a-f]{3}|[0-9a-f]{6})',c)
    if not m: return None
    h=m.group(1)
    if len(h)==3: h=''.join(x*2 for x in h)
    return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def _hex(r,g,b): return '#%02x%02x%02x'%tuple(round(max(0,min(1,x))*255) for x in (r,g,b))
def _bg(c):
    rgb=_rgb(c)
    if not rgb: return None
    h,l,sa=colorsys.rgb_to_hls(*rgb)
    if l<=.72: return None
    return _hex(*colorsys.hls_to_rgb(h,.09+(l-.72)*.35,min(sa,.45)*.6))
def _fg(c):
    rgb=_rgb(c)
    if not rgb: return None
    h,l,sa=colorsys.hls_to_rgb and colorsys.rgb_to_hls(*rgb)
    if l>=.38: return None
    return _hex(*colorsys.hls_to_rgb(h,.9-l*.25,sa*.7))
def _bd(c):
    rgb=_rgb(c)
    if not rgb: return None
    h,l,sa=colorsys.rgb_to_hls(*rgb)
    if l<=.72: return None
    return _hex(*colorsys.hls_to_rgb(h,.27,min(sa,.25)))
COL=re.compile(r'#[0-9a-fA-F]{6}\b|#[0-9a-fA-F]{3}\b|\bwhite\b')
def _subst(val,fn):
    ch=[False]
    def r(m):
        n=fn(m.group(0))
        if n: ch[0]=True; return n
        return m.group(0)
    v=COL.sub(r,val); return v if ch[0] else None
SKIP=re.compile(r'print|\.page|ws-|sheet|a4|lk-')
def _pref(sel):
    out=[]
    for x in sel.split(','):
        x=x.strip()
        if not x or x.startswith(':root'): continue
        if x.startswith('html'): out.append(D+x[4:])
        else: out.append(D+' '+x)
    return ','.join(out)
def _rules(css):
    """liefert (media|None, selector, decls) ohne @media print"""
    i=0;res=[]
    while i<len(css):
        j=css.find('{',i)
        if j<0: break
        sel=css[i:j].strip(); k=block_after(css,j)
        if sel.startswith('@media'):
            if 'print' not in sel:
                for _,s2,d2 in _rules(css[j+1:k]): res.append((sel,s2,d2))
        elif not sel.startswith('@'):
            res.append((None,sel.split('}')[-1].strip(),css[j+1:k]))
        i=k+1
    return res
def gen_dark(s):
    css=''.join(m.group(1) for m in re.finditer(r'<style(?![^>]*look-modern)[^>]*>(.*?)</style>',s,re.S))
    css=re.sub(r'/\*.*?\*/','',css,flags=re.S)
    root={};darkv={};out=[]
    rules=_rules(css)
    for media,sel,dec in rules:
        if sel.startswith(':root') and not media:
            for n,v in re.findall(r'(--[\w-]+)\s*:\s*([^;]+)',dec):
                if _rgb(v.strip()):
                    if re.search(r'line|ln|rule|border',n) and _bd(v.strip()): root[n]=_bd(v.strip())
                    elif _bg(v.strip()): root[n]=_bg(v.strip())
                    elif _fg(v.strip()): darkv[n]=_fg(v.strip())
    for media,sel,dec in rules:
        if sel.startswith(':root') and not media:
            continue
        if False:
            for n,v in re.findall(r'(--[\w-]+)\s*:\s*([^;]+)',dec):
                if _rgb(v.strip()):
                    if _bg(v.strip()): root[n]=_bg(v.strip())
                    elif _fg(v.strip()): darkv[n]=_fg(v.strip())
            continue
        if SKIP.search(sel): continue
        ps=_pref(sel)
        if not ps: continue
        nd=[]
        for prop,val in re.findall(r'([\w-]+)\s*:\s*([^;]+)',dec):
            prop=prop.strip().lower()
            if prop in('background','background-color','background-image'): v=_subst(val,_bg)
            elif prop=='color':
                v=_subst(val,_fg)
                m=re.fullmatch(r'\s*var\((--[\w-]+)\)\s*(!important)?\s*',val)
                if not v and m and m.group(1) in darkv: v=darkv[m.group(1)]+(' !important' if m.group(2) else '')
            elif prop.startswith('border') or prop=='outline': v=_subst(val,_bd)
            else: v=None
            if v: nd.append(f'{prop}:{v.strip()}')
        if nd:
            r=f'{ps}{{{";".join(nd)}}}'
            out.append(f'{media}{{{r}}}' if media else r)
    vars_=';'.join(f'{k}:{v}' for k,v in root.items())
    return f'{D}:not(#_m){{{vars_};color-scheme:dark}}\n'+'\n'.join(out)
def dark_css(s, css):
    blocks=[]
    for m in re.finditer(r'@media\s*\(\s*prefers-color-scheme\s*:\s*dark\s*\)\s*\{',css):
        j=block_after(css,m.end()-1); blocks.append(css[m.end():j])
    vs={}
    for b in blocks:
        for m in re.finditer(r'([^{}]+)\{([^{}]*)\}',b):
            if m.group(1).strip().startswith(':root'):
                vs.update(dict((n,v.strip()) for n,v in re.findall(r'(--[\w-]+)\s*:\s*([^;]+)',m.group(2))))
    if not vs: return gen_dark(s)
    return f'{D}:not(#_m){{{";".join(f"{k}:{v}" for k,v in vs.items())};color-scheme:dark}}'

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

DARK_EXTRA = {
 'winkelwerkstatt.html': 'html[data-look="dunkel"] .top{background:#0E1522}',
}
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
    out = '<style id="look-modern">\n/* Hell (modernes Design) / Dunkel – Schalter oben rechts */\n'
    out += SW_CSS + POS.get(fn, '') + '\n@media screen{\n'
    out += f'html[data-look="modern"]:not(#_m){{{body};color-scheme:light}}\n'
    out += f'{H} body{{-webkit-font-smoothing:antialiased;-moz-osx-font-smoothing:grayscale}}\n'
    out += extra.strip() + '\n' + dark_css(s, css) + '\n' + DARK_EXTRA.get(fn, '') + '\n}\n</style>'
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
