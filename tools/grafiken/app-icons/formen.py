"""Zeichenbausteine für die App-Symbole (1024 x 1024, Licht von oben). Alles wird zu reinem SVG ohne Schriftdateien."""
import math, os, glob
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
W = '#ffffff'; INK = '#17233b'; GOLD = ('#ffe08a', '#f2a51f'); CREAM = ('#fffdf6', '#efe2c6'); STEEL = ('#f4f7fb', '#a9b6c8')
RED = ('#ff7a66', '#d92b2b'); BLUE = ('#63b3ff', '#1f5fd6'); GREEN = ('#6fdc8f', '#1f9a55'); ORANGE = ('#ffb45a', '#ee6c1a'); PURPLE = ('#b79bff', '#6a3fd1')
PINK = ('#ff9ac6', '#e0408c'); TEAL = ('#6fe3d6', '#128f8c'); WOOD = ('#e0a86a', '#a8662f'); DARK = ('#3c4c6c', '#17233b'); PAPER = ('#ffffff', '#e6edf7')
_d = []; _n = [0]
def reset(): _d.clear(); _n[0] = 0
def _id(): _n[0] += 1; return 'g%d' % _n[0]
def defs(): return ''.join(_d)
def lg(c, x1=0, y1=0, x2=0, y2=1):
    """Verlauf; einzelne Farbe bleibt Farbe"""
    if isinstance(c, str): return c
    i = _id(); n = len(c) - 1
    _d.append('<linearGradient id="%s" x1="%s" y1="%s" x2="%s" y2="%s">%s</linearGradient>' % (i, x1, y1, x2, y2, ''.join('<stop offset="%.3g" stop-color="%s"/>' % (k / n, q) for k, q in enumerate(c)))); return 'url(#%s)' % i
def rg(c, cx=.38, cy=.3, r=.8):
    if isinstance(c, str): return c
    i = _id(); n = len(c) - 1
    _d.append('<radialGradient id="%s" cx="%s" cy="%s" r="%s">%s</radialGradient>' % (i, cx, cy, r, ''.join('<stop offset="%.3g" stop-color="%s"/>' % (k / n, q) for k, q in enumerate(c)))); return 'url(#%s)' % i
def clip(shape): i = _id(); _d.append('<clipPath id="%s">%s</clipPath>' % (i, shape)); return 'clip-path="url(#%s)"' % i
def sh(s, dy=18, b=18, o=.38, c='#06122b'):
    i = _id(); _d.append('<filter id="%s" x="-40%%" y="-40%%" width="180%%" height="190%%"><feDropShadow dx="0" dy="%s" stdDeviation="%s" flood-color="%s" flood-opacity="%s"/></filter>' % (i, dy, b, c, o)); return '<g filter="url(#%s)">%s</g>' % (i, s)
def blur(s, b=22): i = _id(); _d.append('<filter id="%s" x="-60%%" y="-90%%" width="220%%" height="280%%"><feGaussianBlur stdDeviation="%s"/></filter>' % (i, b)); return '<g filter="url(#%s)">%s</g>' % (i, s)
def rot(s, a, x=512, y=512): return '<g transform="rotate(%s %s %s)">%s</g>' % (a, x, y, s)
def mv(s, x=0, y=0, k=1): return '<g transform="translate(%s %s) scale(%s)">%s</g>' % (x, y, k, s)
def zoom(s, k, x=512, y=512): return '<g transform="translate(%s %s) scale(%s) translate(%s %s)">%s</g>' % (x, y, k, -x, -y, s)
def op(s, o): return '<g opacity="%s">%s</g>' % (o, s)
def R(x, y, w, h, r=0, f=W, **k): return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s"%s/>' % (x, y, w, h, r, lg(f), _a(k))
def O(x, y, r, f=W, **k): return '<circle cx="%s" cy="%s" r="%s" fill="%s"%s/>' % (x, y, r, rg(f), _a(k))
def E(x, y, a, b, f=W, **k): return '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s"%s/>' % (x, y, a, b, lg(f), _a(k))
def P(d, f='none', **k): return '<path d="%s" fill="%s"%s/>' % (d, lg(f), _a(k))
def L(d, c=W, w=20, **k):
    if not isinstance(c, str): i = _id(); _d.append('<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="0" y1="120" x2="0" y2="900"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % (i, c[0], c[-1])); c = 'url(#%s)' % i   # fester Verlauf, sonst verschwinden gerade Linien
    return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"%s/>' % (d, lg(c), w, _a(k))
def poly(p, f=W, rund=0, **k): return P('M' + 'L'.join('%.1f %.1f' % tuple(q) for q in p) + 'Z', f, **(dict(stroke=f if isinstance(f, str) else f[-1], stroke_width=rund, stroke_linejoin='round', **k) if rund and isinstance(f, str) else k))
def _a(k): return ''.join(' %s="%s"' % (a.replace('_', '-'), b) for a, b in k.items())
def pol(x, y, r, a): a = math.radians(a); return x + r * math.cos(a), y + r * math.sin(a)
def arc(x, y, r, a, b):
    p, q = pol(x, y, r, a), pol(x, y, r, b); return 'M%.1f %.1fA%s %s 0 %d %d %.1f %.1f' % (p[0], p[1], r, r, abs(b - a) > 180, b > a, q[0], q[1])
def pie(x, y, r, a, b, f): p = pol(x, y, r, a); return P('M%s %sL%.1f %.1f%sZ' % (x, y, p[0], p[1], arc(x, y, r, a, b)[arc(x, y, r, a, b).index('A'):]), f)
# ---------- Schrift als Pfad (Fredoka) ----------
_f = {}
def _font(w):
    if w not in _f:
        from fontTools.ttLib import TTFont
        c = sorted(glob.glob(ROOT + '/assets/fonts/%s-latin-%s-normal.woff2' % w)); f = TTFont(c[0]); _f[w] = (f, f.getGlyphSet(), f.getBestCmap())
    return _f[w]
def T(t, x, y, s, f=INK, w=('fredoka', 700), anchor='m', **k):
    """Text, mittig um x, y = Mitte der Großbuchstaben, s = Versalhöhe in px"""
    from fontTools.pens.svgPathPen import SVGPathPen
    from fontTools.pens.transformPen import TransformPen
    from fontTools.pens.boundsPen import BoundsPen
    fo, gs, cm = _font(w); b = BoundsPen(gs); gs[cm[ord('H')]].draw(b); q = s / (b.bounds[3] - b.bounds[1]); hoch = {'²': ('2', .6, .62), '³': ('3', .6, .62), '⁵': ('5', .6, .62)}; seq = []; adv = 0
    for c in t:
        z = hoch.get(c); g = cm.get(ord(z[0] if z else c)); m, u = (z[1], z[2] * (b.bounds[3] - b.bounds[1])) if z else (1, 0)
        if g is None: raise ValueError('Zeichen fehlt: ' + c)
        seq.append((g, adv, m, u)); adv += gs[g].width * m
    x0 = x - adv * q / 2 if anchor == 'm' else x; d = ''
    for g, a, m, u in seq: p = SVGPathPen(gs, lambda v: '%.1f' % v); gs[g].draw(TransformPen(p, (q * m, 0, 0, -q * m, x0 + a * q, y + s / 2 - u * q))); d += p.getCommands()
    return P(d, f, **k)
# ---------- Hintergründe ----------
def bg(c, art='', o=.1):
    s = '<rect width="1024" height="1024" fill="%s"/>' % rg(c, .5, .28, .95)
    if art == 'strahlen': s += op(''.join(poly([(512, 500), pol(512, 500, 900, a), pol(512, 500, 900, a + 12)]) for a in range(0, 360, 24)), o)
    if art == 'karo': s += op(''.join(L('M%d 0V1024M0 %dH1024' % (i, i), W, 4) for i in range(64, 1024, 128)), o)
    if art == 'punkte': s += op(''.join(O(x + (40 if (y // 96) % 2 else 0), y, 9) for y in range(48, 1024, 96) for x in range(40, 1060, 96)), o)
    if art == 'kreis': s += op(O(512, 512, 410) + O(512, 512, 300), o)
    if art == 'boden': s += P('M0 760Q512 690 1024 760V1024H0Z', '#000000', opacity=o)
    return s
def boden(x=512, y=850, a=300, b=46, o=.35): return blur(E(x, y, a, b, '#041024'), 20).replace('<g ', '<g opacity="%s" ' % o, 1)
# ---------- Gegenstände ----------
def karte(x, y, w, h, r=56, f=PAPER, lip=18, rand='#b9c6da'): return R(x, y + lip, w, h, r, rand) + R(x, y, w, h, r, f) + L('M%s %sH%s' % (x + r, y + 5, x + w - r), W, 6, opacity=.7)
def blatt(x, y, w, h, e=110, zeilen=0, f=PAPER, c='#b8c7de'):
    s = P('M%s %sq0 -40 40 -40H%sL%s %sV%sq0 40 -40 40H%sq-40 0 -40 -40Z' % (x, y + 40, x + w - e, x + w, y + e, y + h - 40, x + 40), f) + P('M%s %sV%sq0 24 24 24H%sZ' % (x + w - e, y, y + e - 24, x + w), '#c3d0e4')
    for i in range(zeilen): s += L('M%s %sH%s' % (x + 70, y + e + 80 + i * 84, x + w - (70 if i % 3 != 2 else 190)), c, 26)
    return s
def wuerfel(x, y, a, c, fl=None):
    """Würfel von schräg oben, Mitte vorne oben (x, y), c = (oben, links, rechts), fl = Inhalt je Fläche im Einheitsquadrat"""
    u, v = a * .866, a * .5; rn = a * .1
    s = '<g stroke-width="%.1f" stroke-linejoin="round">' % rn + ''.join(P(d, q, stroke=q) for d, q in (('M%.1f %.1fL%.1f %.1fV%.1fL%.1f %.1fZ' % (x - u, y - v, x, y, y + a, x - u, y + a - v), c[1]), ('M%.1f %.1fL%.1f %.1fV%.1fL%.1f %.1fZ' % (x, y, x + u, y - v, y + a - v, x, y + a), c[2]), ('M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ' % (x, y, x + u, y - v, x, y - 2 * v, x - u, y - v), c[0]))) + '</g>'
    s += L('M%.1f %.1fL%.1f %.1fL%.1f %.1f' % (x - u, y - v, x, y, x + u, y - v), W, a * .035, opacity=.45)
    M = [(u, -v, u, v, x - u, y - v), (u, v, 0, a, x - u, y - v), (u, -v, 0, a, x, y)]
    for i, q in enumerate(fl or []):
        if q: s += '<g transform="matrix(%.1f %.1f %.1f %.1f %.1f %.1f)">%s</g>' % (M[i] + (q,))
    return s
def augen(l, f=W): return ''.join('<circle cx="%s" cy="%s" r=".1" fill="%s"/>' % (a, b, f) for a, b in {1: [(.5, .5)], 2: [(.27, .73), (.73, .27)], 3: [(.25, .25), (.5, .5), (.75, .75)], 4: [(.27, .27), (.73, .27), (.27, .73), (.73, .73)], 5: [(.25, .25), (.75, .25), (.5, .5), (.25, .75), (.75, .75)]}[l])
def auf(t, f=W, s=.5): return '<g transform="scale(.001)">%s</g>' % T(t, 500, 500, s * 1000, f)
def lupe(x, y, r, inhalt='', rand=GOLD, glas='#eaf6ff', griff=('#4a5b7d', '#1d2943')):
    a = pol(x, y, r + 30, 45); b = pol(x, y, r + 30 + r * 1.05, 45)
    return L('M%.1f %.1fL%.1f %.1f' % (a + b), griff[1], r * .36) + L('M%.1f %.1fL%.1f %.1f' % (a[0] + 24, a[1] + 14, b[0] - 4, b[1] - 14), griff[0], r * .1, opacity=.7) + O(x, y, r + 34, (rand[0], rand[1])) + O(x, y, r, (W, glas), ) + inhalt + L(arc(x, y, r * .8, 195, 255), W, r * .09, opacity=.95)
def muenze(x, y, r, t='', f=GOLD): return O(x, y + r * .1, r, '#b46f0c') + O(x, y, r, f) + '<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#c77f12" stroke-width="%.1f" opacity=".7"/>' % (x, y, r * .78, r * .07) + (T(t, x, y, r * .85, '#9a5a08') if t else '') + L(arc(x, y, r * .88, 200, 260), W, r * .07, opacity=.8)
def stift(x, y, l, a=45, c=('#ffd35c', '#f0a01c')):
    w = l * .2; s = R(-w / 2, -l / 2, w, l * .74, 8, c[1]) + R(-w / 2, -l / 2, w * .36, l * .74, 8, c[0]) + R(-w / 2, -l / 2 - w * .5, w, w * .62, w * .2, '#ff8b94') + R(-w / 2, -l / 2 + w * .08, w, w * .34, 0, '#cdd6e4') + poly([(-w / 2, l * .24), (w / 2, l * .24), (0, l * .5)], '#f6d9ae') + poly([(-w * .17, l * .414), (w * .17, l * .414), (0, l * .5)], INK)
    return '<g transform="translate(%s %s) rotate(%s)">%s</g>' % (x, y, a, s)
def stern(x, y, r, f=GOLD, n=5, i=.46, rund=24, d=-90): return P('M' + 'L'.join('%.1f %.1f' % pol(x, y, r * (1 if k % 2 == 0 else i), d + k * 180 / n) for k in range(2 * n)) + 'Z', f, stroke=f if isinstance(f, str) else f[-1], stroke_width=rund, stroke_linejoin='round') + ('' if isinstance(f, str) else P('M' + 'L'.join('%.1f %.1f' % pol(x, y, r * (1 if k % 2 == 0 else i), d + k * 180 / n) for k in range(2 * n)) + 'Z', f))
def haken(x, y, s, c=W, w=None): return L('M%s %sl%s %sl%s %s' % (x - s * .5, y + s * .02, s * .34, s * .36, s * .66, -s * .74), c, w or s * .24)
def kreuz(x, y, s, c=W, w=None): return L('M%s %sl%s %sm0 %sl%s %s' % (x - s / 2, y - s / 2, s, s, -s, -s, s), c, w or s * .26)
def blase(x, y, w, h, f, links=True, r=80):
    t = x + w * (.24 if links else .76); d = -1 if links else 1
    return P('M%s %sl%s 120l%s -30Z' % (t, y + h - 60, d * 60, -d * 150), f if isinstance(f, str) else f[-1]) + R(x, y, w, h, r, f) + L('M%s %sH%s' % (x + r, y + 24, x + w - r), W, 10, opacity=.35)
def buch(x, y, w, h, c, schrift=''): return R(x, y + 26, w, h, 46, c[2]) + R(x + 24, y + h - 62, w - 40, 62, 20, '#f6f1e4') + L('M%s %sH%sM%s %sH%s' % (x + 50, y + h - 38, x + w - 30, x + 50, y + h - 18, x + w - 30), '#cfc6b0', 6) + R(x, y, w, h - 46, 46, (c[0], c[1])) + R(x + 34, y, 30, h - 46, 0, c[2], opacity=.45) + schrift
def funkel(x, y, r, f=W): return P('M%s %sQ%s %s %s %sQ%s %s %s %sQ%s %s %s %sQ%s %s %s %sZ' % (x, y - r, x + r * .14, y - r * .14, x + r, y, x + r * .14, y + r * .14, x, y + r, x - r * .14, y + r * .14, x - r, y, x - r * .14, y - r * .14, x, y - r), f)
def zahnrad(x, y, r, f, n=10): return ''.join(rot(R(x - r * .17, y - r * 1.2, r * .34, r * .5, r * .08, f[1]), k * 360 / n, x, y) for k in range(n)) + O(x, y, r, f)
def rw(x, y, r, a, c=W, w=14): m = pol(x, y, r * .56, a + 45); return L(arc(x, y, r, a, a + 90), c, w) + '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (m[0], m[1], w * .95, c)
def person(x, y, k, c, haut=('#ffdcb8', '#eeb27f')): return P('M%s %sq0 %s %s %sq%s 0 %s %sZ' % (x - 130 * k, y + 250 * k, -170 * k, 130 * k, -170 * k, 130 * k, 130 * k, 170 * k), c) + O(x, y, 88 * k, haut)
def ball(x, y, r):
    s = O(x, y, r, (W, '#f3f6fa', '#b9c4d4')); cl = clip('<circle cx="%s" cy="%s" r="%s"/>' % (x, y, r)); q = poly([pol(x, y, r * .36, -90 + i * 72) for i in range(5)], INK, 10)
    for i in range(5): a = -90 + i * 72; q += L('M%.1f %.1fL%.1f %.1f' % (pol(x, y, r * .36, a) + pol(x, y, r * .72, a)), INK, r * .05) + poly([pol(x, y, r * .72, a), pol(x, y, r * .86, a + 20), pol(x, y, r * 1.1, a + 15), pol(x, y, r * 1.1, a - 15), pol(x, y, r * .86, a - 20)], INK, 8) + L('M%.1f %.1fL%.1f %.1f' % (pol(x, y, r * .86, a + 20) + pol(x, y, r * .86, a + 52)), INK, r * .05)
    return s + '<g %s>%s</g>' % (cl, q)
def chip(x, y, s, c=PURPLE, inhalt=''): return ''.join(L('M%s %sV%sM%s %sH%s' % (x + d, y - s * .68, y + s * .68, x - s * .68, y + d, x + s * .68), GOLD[1], s * .085) for d in (-s * .28, 0, s * .28)) + R(x - s / 2, y - s / 2, s, s, s * .16, c) + R(x - s * .33, y - s * .33, s * .66, s * .66, s * .1, '#ffffff', opacity=.16) + inhalt
