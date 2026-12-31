// Lichtsprung – Bühne für alle Effekte. Läuft auf dem iPhone (Webseite) und auf dem Mac (durchsichtiges Fenster).
(function (g) {
'use strict';
const TAU = Math.PI * 2;
const klemm = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), mix = (a, b, t) => a + (b - a) * t;
const weich = t => { t = klemm(t); return t * t * (3 - 2 * t); }, raus = t => 1 - Math.pow(1 - klemm(t), 3), rein = t => Math.pow(klemm(t), 2);
const feder = t => t <= 0 ? 0 : 1 - Math.exp(-7 * t) * Math.cos(9 * t);
const zuf = (a, b) => a + Math.random() * (b - a);
const EFFEKTE = ['regenbogen', 'portal', 'vulkan', 'handball'];

const VS = 'attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}';
const FS = `precision highp float;
uniform vec2 o;uniform float u,p,h,b,t,ring;uniform vec3 f;
float z(vec2 q){return fract(sin(dot(q,vec2(12.9898,78.233)))*43758.5453);}
float n(vec2 q){vec2 i=floor(q),k=fract(q);k=k*k*(3.-2.*k);return mix(mix(z(i),z(i+vec2(1,0)),k.x),mix(z(i+vec2(0,1)),z(i+vec2(1,1)),k.x),k.y);}
void main(){
  vec2 d=(gl_FragCoord.xy-o)/u;
  float wo=(n(d*2.2+vec2(t*.35,-t*.22))-.5)*.10;
  float l=length(d*vec2(1.,.66))+wo;
  float aus=1.-smoothstep(.15,1.,b);
  float R=mix(.06,.34,p)+b*.5;
  float kern=(1.-smoothstep(R*.35,R*1.25,l))*p*aus;
  vec3 c=f*kern; float a=kern;
  if(ring>.5){
    float A=mix(1.25,.40,h)*mix(.8,1.,p)+b*1.9, B=mix(.70,.34,h)+b*.35;
    float x=(l-A)/B+.5;
    float w=smoothstep(0.,.35,x)*(1.-smoothstep(.6,1.,x));
    vec3 s=.5+.5*cos(6.2832*((1.-x)*.86+vec3(.06,.70,.38)-.10));
    s.g*=.90; s=mix(s,vec3(1.),.34);
    float ra=w*p*mix(.40,.56,h)*(1.-smoothstep(.2,1.,b));
    float ne=(1.-smoothstep(R,A,l))*p*.34*aus;
    ra=max(ra,0.); vec3 rc=s*ra+vec3(.96,.97,1.)*ne*(1.-ra); float raA=ra+ne*(1.-ra);
    c=c+rc*(1.-a); a=a+raA*(1.-a);
  }
  float k=(z(gl_FragCoord.xy+t)-.5)/160.;
  gl_FragColor=vec4(max(c+k*a,0.),a);
}`;

class Licht {
  constructor(c) {
    this.c = c; const gl = this.gl = c.getContext('webgl', { alpha: true, premultipliedAlpha: true, antialias: false });
    if (!gl) return;
    const s = (t, q) => { const x = gl.createShader(t); gl.shaderSource(x, q); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(x)); return x; };
    const P = gl.createProgram(); gl.attachShader(P, s(gl.VERTEX_SHADER, VS)); gl.attachShader(P, s(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(P); gl.useProgram(P);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0); gl.bindAttribLocation(P, 0, 'a'); gl.vertexAttribPointer(gl.getAttribLocation(P, 'a'), 2, gl.FLOAT, false, 0, 0);
    this.L = {}; for (const k of ['o', 'u', 'p', 'h', 'b', 't', 'ring', 'f']) this.L[k] = gl.getUniformLocation(P, k);
  }
  groesse(w, h) { this.k = Math.min(1, 900 / Math.max(w, h)); this.c.width = Math.round(w * this.k); this.c.height = Math.round(h * this.k); this.h = h; if (this.gl) this.gl.viewport(0, 0, this.c.width, this.c.height); }
  mal(q) {
    const gl = this.gl, L = this.L; if (!gl) return;
    gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT); if (!q || q.p < .003) return;
    gl.uniform2f(L.o, q.x * this.k, (this.h - q.y) * this.k); gl.uniform1f(L.u, q.u * this.k);
    gl.uniform1f(L.p, q.p); gl.uniform1f(L.h, q.h); gl.uniform1f(L.b, q.b); gl.uniform1f(L.t, q.t % 500); gl.uniform1f(L.ring, q.ring ? 1 : 0); gl.uniform3fv(L.f, q.f);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }
}

const FARBE = { regenbogen: [1, 1, 1], portal: [.40, .16, .80], vulkan: [1, .42, .10], handball: [1, .86, .55] };

class Buehne {
  /** o: { licht: Canvas, bild: Canvas, telefon: Boolean, ruhe: Funktion } */
  constructor(o) {
    this.o = o; this.tel = !!o.telefon; this.c = o.bild.getContext('2d'); this.licht = new Licht(o.licht);
    this.zug = null; this.fluege = []; this.teile = []; this.tore = 0; this.t = 0; this.laeuft = false; this.zeit = null;
    this.still = g.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches;
    this.masse(); g.addEventListener('resize', () => this.masse());
  }
  masse() {
    const d = Math.min(g.devicePixelRatio || 1, 2), w = this.w = innerWidth, h = this.h = innerHeight;
    this.o.bild.width = w * d; this.o.bild.height = h * d; this.d = d; this.licht.groesse(w, h);
    this.u = this.tel ? Math.min(w * 1.05, h * .8) : Math.min(h, w * .7);
  }
  an() { if (!this.laeuft) { this.laeuft = true; this.vor = null; requestAnimationFrame(t => this.takt(t)); } }
  // seite: 'l' | 'r' = Kante, an der dieses Gerät das andere berührt
  start(q) {
    this.zug = { id: q.id, bild: q.bild, n: q.n || 1, seite: q.seite, effekt: this.still ? 'regenbogen' : q.effekt, p: 0, zp: 0, y: q.y, zy: q.y, halt: 0, x: q.x, zx: q.x, gr: q.gr, heim: q.heim, kipp: 0, t0: this.t, ab: 0 };
    this.an();
  }
  zieh(q) { const z = this.zug; if (!z || z.ab) return; if (q.seite && q.seite !== z.seite) { z.seite = q.seite; z.halt = 0; } z.zp = q.p; z.zy = q.y; if (q.x != null) z.zx = q.x; this.an(); }
  zurueck() { const z = this.zug; if (z && !z.ab) { z.ab = this.t || .001; z.zp = 0; z.x0 = z.x; z.y0 = z.y; } }
  los(q) {
    const z = this.zug; if (!z) return; this.zug = null;
    const f = { id: z.id, bild: z.bild, n: z.n, seite: z.seite, effekt: z.effekt, y: z.y, x: z.x, p: z.p, halt: z.halt, gr: z.gr, kipp: z.kipp, t0: this.t, ziel: q && q.ziel, f: 0, fertig: false, tor: Math.random() < .5 ? -1 : 1 };
    this.fluege.push(f); this.an();
  }
  finde(id) { return this.fluege.find(f => f.id === id); }
  fortschritt(id, w) { const f = this.finde(id); if (f) f.f = w; }
  fertig(id) { const f = this.finde(id); if (f) { f.f = 1; f.fertig = true; } }
  fehler(id) { const f = this.finde(id); if (f && !f.kaputt) f.kaputt = this.t; if (this.zug && this.zug.id === id) this.zurueck(); }

  takt(ms) {
    if (this.zeit != null) ms = this.zeit * 1000;                       // feste Zeit für Prüfbilder
    const dt = this.vor == null ? 1 / 60 : klemm((ms - this.vor) / 1000, 0, .05); this.vor = ms; this.schritt(dt);
    if (this.zug || this.fluege.length || this.teile.length) requestAnimationFrame(t => this.takt(t));
    else { this.laeuft = false; this.licht.mal(null); this.c.setTransform(1, 0, 0, 1, 0, 0); this.c.clearRect(0, 0, this.o.bild.width, this.o.bild.height); this.o.ruhe && this.o.ruhe(); }
  }
  kante(s) { return { ox: s === 'r' ? this.w : 0, r: s === 'r' ? -1 : 1 }; }
  schritt(dt) {
    this.t += dt; const c = this.c, t = this.t, zieh = 1 - Math.exp(-dt * 16);
    c.setTransform(this.d, 0, 0, this.d, 0, 0); c.clearRect(0, 0, this.w, this.h);
    let L = null; const z = this.zug;
    if (z) {
      z.p += (z.zp - z.p) * zieh; z.y += (z.zy - z.y) * (1 - Math.exp(-dt * 24)); z.halt = klemm(z.halt + (z.p > .35 ? dt / 1.1 : -dt / .6));
      if (z.x != null) { const v = z.zx - z.x; z.x += v * (1 - Math.exp(-dt * 30)); z.kipp += (klemm(v * .012, -.2, .2) - z.kipp) * zieh; }
      const S = this.lage(z, z.p, z.halt, 0); L = this.quelle(z, z.p, weich(z.halt), 0);
      this.kulisse(z.effekt, S, z.p, dt, null); this.zugBild(z, S);
      if (z.ab && t - z.ab > .42) this.zug = null;
    }
    for (const f of this.fluege) {
      const a = t - f.t0, S = this.lage(f, f.p, 1, a), b = klemm(a / (this.tel ? .55 : .95));
      if (!z && a < 1) L = this.quelle(f, mix(f.p, 1, raus(a * 5)), weich(f.halt), b);
      if (this.tel) this.telFlug(f, S, a, dt); else this.macFlug(f, S, a, dt);
    }
    this.fluege = this.fluege.filter(f => !f.weg);
    this.teilchen(dt); this.licht.mal(L);
  }
  quelle(z, p, h, b) { const k = this.kante(z.seite); let x = k.ox, y = z.y; if (z.effekt === 'vulkan' && !this.tel) { const v = this.vulkanOrt(k); x = v.x; y = v.y; p *= .5; } else if (z.effekt === 'handball') p *= .55; else if (z.effekt === 'vulkan') p *= .4; else if (z.effekt === 'portal') p *= .5; return { x, y, u: this.u, p, h, b: this.still ? b * .3 : b, t: this.t, ring: z.effekt === 'regenbogen', f: FARBE[z.effekt] }; }
  lage(z, p, halt, a) { const k = this.kante(z.seite), r = k.r; return { ox: k.ox, r, y: z.y, p, halt, a, X: d => k.ox + r * d, w: this.w, h: this.h, u: this.u }; }

  // ---------- Foto ----------
  mass(z, kante) { const b = z.bild, bw = b ? b.width || b.naturalWidth || 1 : 1, bh = b ? b.height || b.naturalHeight || 1 : 1, k = kante / Math.max(bw, bh); return [bw * k, bh * k]; }
  foto(z, x, y, kante, dreh = 0, al = 1, sx = 1) {
    if (al <= 0 || kante <= 1) return; const c = this.c, [w, h] = this.mass(z, kante), r = Math.min(14, kante * .09);
    c.save(); c.globalAlpha = al; c.translate(x, y); c.rotate(dreh); c.scale(sx, 1);
    const karte = (dx, dr, farbe) => { c.save(); c.rotate(dr); c.translate(dx, 0); c.shadowColor = 'rgba(10,16,40,.38)'; c.shadowBlur = 26 * this.d; c.shadowOffsetY = 9 * this.d; c.fillStyle = farbe; c.beginPath(); c.roundRect(-w / 2, -h / 2, w, h, r); c.fill(); c.restore(); };
    if (z.n > 2) karte(-7, -.09, '#dfe5ef'); if (z.n > 1) karte(6, .06, '#eef2f8'); karte(0, 0, '#fff');
    c.beginPath(); c.roundRect(-w / 2, -h / 2, w, h, r); c.save(); c.clip(); if (z.bild) c.drawImage(z.bild, -w / 2, -h / 2, w, h); c.restore();
    c.strokeStyle = 'rgba(255,255,255,.7)'; c.lineWidth = 1.5; c.stroke();
    if (z.n > 1 && kante > 60) { c.fillStyle = '#ff4d5e'; c.beginPath(); c.arc(w / 2 - 4, -h / 2 + 4, 14, 0, TAU); c.fill(); c.fillStyle = '#fff'; c.font = '700 15px -apple-system,Inter,sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(z.n, w / 2 - 4, -h / 2 + 5); }
    c.restore();
  }
  kreis(f, x, y) {                                                       // Fortschritt, solange die Datei noch unterwegs ist
    const c = this.c; c.save(); c.lineCap = 'round'; c.fillStyle = 'rgba(14,20,40,.72)'; c.beginPath(); c.arc(x, y, 25, 0, TAU); c.fill();
    c.lineWidth = 4; c.strokeStyle = 'rgba(255,255,255,.25)'; c.beginPath(); c.arc(x, y, 17, 0, TAU); c.stroke();
    c.strokeStyle = '#fff'; c.beginPath(); c.arc(x, y, 17, -TAU / 4, -TAU / 4 + TAU * Math.max(.03, f.f)); c.stroke(); c.restore();
  }
  zugBild(z, S) {
    if (this.tel) {
      const auf = raus((this.t - z.t0) * 6), g0 = z.gr, g1 = Math.max(g0 * 1.12, 120);
      if (z.ab) { const k = raus((this.t - z.ab) / .4), H = z.heim; return this.foto(z, mix(z.x0, H.x, k), mix(z.y0, H.y, k), mix(g1, g0, k), 0, k > .9 ? (1 - k) * 10 : 1); }
      const [w] = this.mass(z, g1); this.foto(z, z.x - S.r * w * .55 * weich(z.p), z.y, mix(g0, g1, auf), z.kipp);
    } else {
      const gr = this.u * .21, [w] = this.mass(z, gr), k = weich(z.p); if (k < .01) return;
      this.foto(z, S.X(-w * .56 + w * .92 * k), z.y + Math.sin(this.t * 2.2) * 3, gr * mix(.8, 1, k), S.r * .05 * Math.sin(this.t * 1.7));
    }
  }
  telFlug(f, S, a, dt) {
    const k = rein(a / .24), g1 = Math.max(f.gr * 1.12, 120);
    this.kulisse(f.effekt, S, f.p * (1 - weich((a - .15) / .45)), dt, a);
    if (a < .3) this.foto(f, mix(f.x - S.r * g1 * .5 * f.p, S.X(-g1), k), f.y, g1, f.kipp * (1 - k));
    if (a > .8) f.weg = true;
  }
  /** Bahn des Fotos bis zum Schwebepunkt: liefert x, y, Größe, Drehung, Deckkraft und ob der Auftritt vorbei ist. */
  bahn(f, S, a) {
    const gr = this.u * .21, [w] = this.mass(f, gr), { h } = S, W = S.w, start = S.X(w * .36), y0 = f.y;
    if (f.effekt === 'portal') {
      const hx = S.X(W * .40), hy = h * .44, R = this.rakete(f, S, a - .24), k = weich((a - .95) / .55);
      return { x: mix(a < .24 ? mix(start, S.X(0), a / .24) : R.x, hx, k), y: mix(R.y, hy, k), g: gr * mix(.62, 1.05, k), d: mix(R.d * .35, 0, k), al: 1, da: a > 1.55 };
    }
    if (f.effekt === 'vulkan') {
      const v = this.vulkanOrt(S), hx = S.X(W * .40), hy = h * .34;
      if (a < .62) { const k = a / .62; return { x: mix(start, v.x, k), y: mix(y0, v.y, k * k) - Math.sin(k * Math.PI) * h * .2, g: gr * mix(1, .34, rein(k)), d: S.r * k * 2.2, al: 1 - rein((k - .85) / .15), da: false }; }
      if (a < 1.02) return { x: v.x, y: v.y, g: 1, d: 0, al: 0 };
      const k = raus((a - 1.02) / .75); return { x: mix(v.x, hx, k), y: mix(v.y, hy, k) - Math.sin(k * Math.PI) * h * .16, g: gr * mix(.3, 1.05, k), d: (1 - k) * 5 * S.r, al: 1, da: a > 1.9 };
    }
    if (f.effekt === 'handball') {
      const T = this.tor(S), tx = T.x + f.tor * T.b * .3, ty = T.y - T.ho * .68;
      if (a < .58) { const k = a / .58, e = mix(k, raus(k), .4); return { x: mix(start, tx, e), y: mix(y0, ty, e) - Math.sin(e * Math.PI) * h * .10, g: gr * mix(1, .46, e), d: S.r * k * TAU, al: 1 }; }
      const k = weich((a - 1.35) / .5), fall = Math.min(1, (a - .58) / .7); return { x: mix(tx, T.x, k), y: mix(ty + rein(fall) * T.ho * .18, T.y - T.ho * .5, k), g: gr * mix(.46, 1, k), d: 0, al: 1, da: a > 1.95 };
    }
    const k = feder(a * 1.15), hx = S.X(W * .27); return { x: mix(start, hx, k), y: mix(y0, mix(y0, h * .45, .35), raus(a * 1.6)), g: gr * mix(1, 1.12, raus(a * 3)), d: -S.r * .10 * Math.sin(a * 6) * Math.exp(-a * 3), al: 1, da: a > .72 };
  }
  macFlug(f, S, a, dt) {
    this.kulisse(f.effekt, S, Math.max(f.p, .9), dt, a, f);
    const B = this.bahn(f, S, a);
    if (f.kaputt) { const k = (this.t - f.kaputt) / .8; if (k > 1) { f.zu = true; } else this.foto(f, B.x + Math.sin(k * 40) * 14 * (1 - k), B.y + rein(k) * 160, B.g || 80, k * .3, 1 - rein(k)); }
    else if (B.da && f.fertig && !f.land) f.land = this.t;
    if (f.land && !f.zu) {
      const k = klemm((this.t - f.land) / .55), e = weich(k), Z = f.ziel || { x: S.w - 70, y: 90 };
      this.foto(f, mix(B.x, Z.x, e), mix(B.y, Z.y, e) - Math.sin(e * Math.PI) * 40, mix(B.g, 62, e), 0, 1 - weich((k - .82) / .18)); if (k >= 1) f.zu = true;
    } else if (!f.kaputt && !f.zu) {
      const sch = B.da ? Math.sin(this.t * 2.4) * 4 : 0; this.foto(f, B.x, B.y + sch, B.g, B.d, B.al);
      if (B.da && a > 2.1 && !f.fertig) this.kreis(f, B.x, B.y + sch);
    }
    const dauer = { regenbogen: 1, portal: 2.6, vulkan: 2.7, handball: 2.7 }[f.effekt]; if (f.zu && a > dauer) f.weg = true;
  }

  // ---------- Kulissen ----------
  kulisse(e, S, k, dt, a, f) { k = weich(k); if (e === 'portal') this.portal(S, k, dt, a, f); else if (e === 'vulkan') this.tel ? this.glut(S, k, dt) : this.vulkan(S, k, dt, a, f); else if (e === 'handball') this.tel ? this.tempo(S, k) : this.handball(S, k, dt, a, f); }

  rakete(f, S, a) { a = Math.max(0, a); const q = s => ({ x: S.X(-30 + S.w * (.30 * s + .22 * s * s)), y: f.y - Math.sin(s * 1.75) * S.h * .17 + s * s * S.h * .02 }), A = q(a), B = q(a + .03); return { x: A.x, y: A.y, d: Math.atan2(B.y - A.y, (B.x - A.x) * S.r) }; }
  portal(S, k, dt, a, f) {
    const c = this.c, t = this.t, zu = a == null ? 0 : weich((a - (this.tel ? .2 : .75)) / .45), auf = k * (1 - zu); 
    if (!this.tel) { const G = c.createLinearGradient(S.ox, 0, S.X(S.w), 0); G.addColorStop(0, `rgba(58,18,150,${.55 * auf})`); G.addColorStop(.6, `rgba(40,20,130,${.26 * auf})`); G.addColorStop(1, 'rgba(40,20,130,0)'); c.fillStyle = G; c.fillRect(0, 0, S.w, S.h); }
    const R = S.u * (this.tel ? .42 : .40) * auf * (1 + (a != null ? Math.sin(klemm(a / .5) * Math.PI) * .16 : 0)), x = S.ox, y = S.y;
    const oval = (r, w = 0) => { c.beginPath(); for (let i = 0; i <= 72; i++) { const v = i / 72 * TAU, q = r * (1 + w * Math.sin(v * 3 + t * 1.6 + r * .02)); c.lineTo(x + Math.cos(v) * q * .78, y + Math.sin(v) * q); } c.closePath(); };
    if (R > 4) {
      const F = ['#2c1385', '#5a1bb8', '#9b27cf', '#dd2f93', '#ff5a4f', '#ff9238', '#ffd05a', '#fff3cf'];
      c.save(); c.shadowColor = '#8a3cff'; c.shadowBlur = 60 * this.d * auf; oval(R, .012); c.fillStyle = F[0]; c.fill(); c.restore();
      F.forEach((q, i) => { oval(R * (1 - i * .078), .012); c.fillStyle = q; c.fill(); });
      const ri = R * .40; oval(ri, .012); c.save(); c.clip(); const G = c.createRadialGradient(x, y, 0, x, y, ri); G.addColorStop(0, '#26176e'); G.addColorStop(1, '#090523'); c.fillStyle = G; c.fillRect(x - ri, y - ri, 2 * ri, 2 * ri);
      c.lineCap = 'round'; for (let i = 0; i < 26; i++) { const w = i * 2.399, q = ((i * .137 + t * .55) % 1), r1 = ri * q, r2 = ri * Math.min(1, q + .10 * q + .02); c.strokeStyle = `rgba(${i % 3 ? '200,190,255' : '255,205,140'},${q})`; c.lineWidth = 1 + q * 1.6; c.beginPath(); c.moveTo(x + Math.cos(w) * r1 * .78, y + Math.sin(w) * r1); c.lineTo(x + Math.cos(w) * r2 * .78, y + Math.sin(w) * r2); c.stroke(); } c.restore();
      c.lineWidth = Math.max(1.4, R * .007); for (const [q, w, v, al] of [[.86, 3, .5, .5], [.63, -2.2, 1.3, .7], [1.16, .8, .9, .55]]) { oval(R * q); c.setLineDash([R * .16 * v, R * .22]); c.lineDashOffset = t * 60 * w; c.strokeStyle = `rgba(255,235,255,${al * auf})`; c.stroke(); } c.setLineDash([]);
    }
    if (a != null && a > .1 && a < 1.1 && !this.tel) { const q = raus((a - .1) / 1); c.lineWidth = 3 * (1 - q) + .5; for (const [m, col] of [[1, '255,205,110'], [.86, '190,110,255']]) { c.strokeStyle = `rgba(${col},${1 - q})`; oval(S.u * (.4 + 1.1 * q) * m); c.stroke(); } }
    const m = this.tel ? .5 : 1; 
    if (auf > .02) {                                                       // Planeten und Funkelsterne
      const px = S.X(S.u * (.62 + .03 * Math.sin(t * .8)) * (this.tel ? .85 : 1)), py = y + S.u * .10 + Math.sin(t * 1.1) * 9, pr = 24 * m * auf;
      c.save(); c.globalAlpha = auf; c.translate(px, py); c.rotate(-.35);
      const ring = (von, bis) => { c.strokeStyle = '#ffd05a'; c.lineWidth = 5 * m; c.beginPath(); c.ellipse(0, 0, pr * 1.75, pr * .5, 0, von, bis); c.stroke(); };
      ring(Math.PI, TAU); const G = c.createLinearGradient(-pr, -pr, pr, pr); G.addColorStop(0, '#ff9b6b'); G.addColorStop(1, '#d42c7e'); c.fillStyle = G; c.beginPath(); c.arc(0, 0, pr, 0, TAU); c.fill(); c.save(); c.clip(); c.fillStyle = 'rgba(255,220,150,.45)'; c.fillRect(-pr, -pr * .45, 2 * pr, pr * .25); c.fillRect(-pr, pr * .2, 2 * pr, pr * .18); c.restore(); ring(0, Math.PI); c.restore();
      const w = t * .9, mx = px + Math.cos(w) * 62 * m, my = py - 34 * m + Math.sin(w) * 22 * m; c.globalAlpha = auf; c.fillStyle = '#8fd8ff'; c.beginPath(); c.arc(mx, my, 9 * m, 0, TAU); c.fill(); c.fillStyle = '#4f9be8'; c.beginPath(); c.arc(mx + 2 * m, my + 2 * m, 5 * m, 0, TAU); c.fill(); c.globalAlpha = 1;
      for (let i = 0; i < (this.tel ? 9 : 22); i++) { const sx = S.X(S.u * (.42 + ((i * .618) % 1) * .85)), sy = S.h * (.08 + ((i * .377) % 1) * .84), q = (.5 + .5 * Math.sin(t * 3 + i * 1.9)) * auf, r = (3 + (i % 4) * 2) * q * (this.tel ? .7 : 1); c.fillStyle = `rgba(255,255,255,${.9 * q})`; c.beginPath(); for (let j = 0; j < 8; j++) { const e = j % 2 ? r * .28 : r; c.lineTo(sx + Math.cos(j * TAU / 8) * e, sy + Math.sin(j * TAU / 8) * e); } c.fill(); }
    }
    if (f && !this.tel && a < 2.6) {
      const K = this.rakete(f, S, a), gross = S.u / 900; if (a > .05 && a - (f.rauch || 0) > .022) { f.rauch = a; this.teile.push({ art: 'rauch', x: K.x - S.r * 46 * gross, y: K.y + zuf(-4, 4), vx: S.r * zuf(-30, 0), vy: zuf(-8, 8), r: zuf(9, 17) * gross, l: 0, d: zuf(.9, 1.5) }); }
      this.zeichneRakete(K, S.r, gross * 1.15);
    }
  }
  zeichneRakete(K, r, g) {
    const c = this.c, fl = 1 + .3 * Math.sin(this.t * 50); c.save(); c.translate(K.x, K.y); c.scale(r * g, g); c.rotate(K.d);
    c.fillStyle = '#ffb02e'; c.beginPath(); c.moveTo(-34, -10); c.quadraticCurveTo(-60 * fl, 0, -34, 10); c.fill(); c.fillStyle = '#fff2b0'; c.beginPath(); c.moveTo(-34, -5); c.quadraticCurveTo(-46 * fl, 0, -34, 5); c.fill();
    c.fillStyle = '#ff6a2b'; for (const s of [-1, 1]) { c.beginPath(); c.moveTo(-14, s * 12); c.lineTo(-40, s * 27); c.lineTo(-34, s * 9); c.fill(); }
    const G = c.createLinearGradient(0, -16, 0, 16); G.addColorStop(0, '#fff'); G.addColorStop(1, '#cfd3ee'); c.fillStyle = G; c.beginPath(); c.moveTo(-35, -13); c.quadraticCurveTo(12, -22, 42, 0); c.quadraticCurveTo(12, 22, -35, 13); c.closePath(); c.fill(); c.save(); c.clip(); c.fillStyle = '#e52a78'; c.fillRect(18, -20, 30, 40); c.fillRect(-31, -20, 5, 40); c.restore();
    c.fillStyle = '#2b2a72'; c.beginPath(); c.arc(4, 0, 8.5, 0, TAU); c.fill(); c.fillStyle = '#7fd3ff'; c.beginPath(); c.arc(4, 0, 6, 0, TAU); c.fill(); c.fillStyle = 'rgba(255,255,255,.8)'; c.beginPath(); c.arc(2, -2.4, 1.8, 0, TAU); c.fill(); c.restore();
  }

  vulkanOrt(S) { return { x: S.ox + S.r * this.w * .30, y: this.h * .645 }; }
  vulkan(S, k, dt, a, f) {
    const c = this.c, t = this.t, weg = a == null ? 0 : weich((a - 2) / .6), q = k * (1 - weg), v = this.vulkanOrt(S), H = S.h - v.y, b = a != null && a > .6 && a < 1.7 ? Math.sin(t * 70) * 3 * (1 - Math.abs(a - 1.05) / .65) : 0;
    if (q < .01) return; const y = S.h - H * q, u = H * 1.25;
    const G0 = c.createLinearGradient(0, S.h, 0, S.h * .3); G0.addColorStop(0, `rgba(150,20,10,${.55 * q})`); G0.addColorStop(1, 'rgba(120,10,20,0)'); c.fillStyle = G0; c.fillRect(0, 0, S.w, S.h);
    c.save(); c.translate(v.x + b, y);
    const P = (pts, col) => { c.fillStyle = col; c.beginPath(); pts.forEach(p => c.lineTo(p[0] * u, p[1] * H)); c.closePath(); c.fill(); };
    P([[-.17, 0], [-.30, .28], [-.36, .5], [-.62, .82], [-.92, 1.02], [.96, 1.02], [.66, .8], [.42, .55], [.30, .25], [.17, 0]], '#4a1226');
    P([[-.17, 0], [-.30, .28], [-.36, .5], [-.62, .82], [-.92, 1.02], [-.30, 1.02], [-.16, .6], [-.10, .3], [-.06, 0]], '#7d1c2c');
    P([[-.17, 0], [-.30, .28], [-.36, .5], [-.30, .56], [-.20, .3], [-.12, 0]], '#a8293a');
    P([[.17, 0], [.30, .25], [.42, .55], [.66, .8], [.96, 1.02], [.52, 1.02], [.34, .7], [.2, .35]], '#330b1f');
    P([[-.62, .82], [-.5, .74], [-.36, 1.02], [-.92, 1.02]], '#8f2131');
    c.save(); c.shadowColor = '#ff7a1a'; c.shadowBlur = 24 * this.d; c.lineCap = 'round'; c.lineJoin = 'round';
    for (const [pts, br] of [[[[-.05, .02], [-.10, .22], [-.04, .4], [-.14, .66], [-.10, 1.05]], .060], [[[.08, .02], [.14, .2], [.10, .42], [.24, .62], [.30, 1.05]], .046], [[[-.13, .02], [-.22, .3], [-.27, .5]], .028]]) for (const [col, m, da] of [['#ff4a14', 1, 0], ['#ffb02e', .52, 0], ['#fff1a8', .2, 1]]) { c.strokeStyle = col; c.lineWidth = br * u * m; c.setLineDash(da ? [u * .06, u * .09] : []); c.lineDashOffset = -t * u * .13; c.beginPath(); pts.forEach((p, i) => { const x = p[0] * u, yy = p[1] * H; if (!i) c.moveTo(x, yy); else { const o = pts[i - 1]; c.quadraticCurveTo(o[0] * u + (i % 2 ? -.02 : .03) * u, (o[1] + p[1]) / 2 * H, x, yy); } }); c.stroke(); }
    c.setLineDash([]); const G = c.createRadialGradient(0, 0, 0, 0, 0, .17 * u); G.addColorStop(0, '#fffbd0'); G.addColorStop(.5, '#ffb02e'); G.addColorStop(1, '#ff4a14'); c.fillStyle = G; c.beginPath(); c.ellipse(0, 0, .17 * u, .036 * u, 0, 0, TAU); c.fill(); c.restore(); c.restore();
    if (Math.random() < dt * 34 * q) this.funke(v.x + zuf(-.1, .1) * u, y, zuf(-50, 50), zuf(-260, -120), zuf(2, 5));
    if (f && a > 1.0 && !f.bumm) { f.bumm = true; for (let i = 0; i < 130; i++) this.funke(v.x + zuf(-.1, .1) * u, y, zuf(-430, 430), zuf(-1150, -260) * S.h / 950, zuf(3, 13)); for (let i = 0; i < 16; i++) this.teile.push({ art: 'rauch', dunkel: 1, x: v.x + zuf(-.1, .1) * u, y, vx: zuf(-90, 90), vy: zuf(-260, -90), r: zuf(18, 44), l: 0, d: zuf(1, 1.7) }); }
  }
  funke(x, y, vx, vy, r) { this.teile.push({ art: 'funke', x, y, vx, vy, r, l: 0, d: zuf(.7, 1.6) }); }
  glut(S, k, dt) { const c = this.c, G = c.createLinearGradient(0, S.h, 0, S.h * .45); G.addColorStop(0, `rgba(255,90,20,${.5 * k})`); G.addColorStop(1, 'rgba(255,60,20,0)'); c.fillStyle = G; c.fillRect(0, 0, S.w, S.h); if (Math.random() < dt * 40 * k) this.funke(zuf(0, S.w), S.h + 8, zuf(-20, 20) - S.r * 60, zuf(-420, -180), zuf(1.5, 4)); }

  tor(S) { const b = Math.min(this.w * .34, this.h * .52); return { x: S.X(this.w * .60), y: this.h * .80, b, ho: b * .667 }; }
  handball(S, k, dt, a, f) {
    const weg = a == null ? 0 : weich((a - 2.1) / .5), q = k * (1 - weg); if (q < .01) return; const c = this.c, t = this.t, T = this.tor(S), { b, ho } = T, x = T.x, y = T.y + (1 - q) * 60, s = b / 100;
    c.save(); c.globalAlpha = q;
    const G = c.createLinearGradient(0, y - ho * .5, 0, S.h); G.addColorStop(0, 'rgba(20,70,150,0)'); G.addColorStop(.4, 'rgba(20,80,165,.72)'); G.addColorStop(1, 'rgba(12,50,120,.92)'); c.fillStyle = G; c.fillRect(0, 0, S.w, S.h);
    c.save(); c.beginPath(); c.rect(0, y, S.w, S.h - y); c.clip(); c.fillStyle = '#f0a640'; c.beginPath(); c.ellipse(x, y, b * 1.25, b * .36, 0, 0, TAU); c.fill(); c.strokeStyle = '#fff'; c.lineWidth = 1.6 * s; c.stroke(); c.setLineDash([5 * s, 4 * s]); c.beginPath(); c.ellipse(x, y, b * 1.85, b * .56, 0, 0, TAU); c.stroke(); c.setLineDash([]); c.restore();
    c.fillStyle = '#fff'; c.fillRect(0, y - .6 * s, S.w, 1.4 * s);
    const treff = f && a > .55 ? Math.exp(-(a - .55) * 3.2) * Math.cos((a - .55) * 13) : 0, hx = f ? f.tor * b * .3 : 0, hy = -ho * .68;
    const N = (px, py) => { const dx = px - hx, dy = py - hy, e = Math.exp(-(dx * dx + dy * dy) / (b * b * .035)) * treff; return [x + px + dx * e * .9, y + py + dy * e * .9 + e * 5 * s]; };
    c.fillStyle = 'rgba(10,30,70,.30)'; c.fillRect(x - b / 2, y - ho, b, ho); c.strokeStyle = 'rgba(255,255,255,.75)'; c.lineWidth = .45 * s; c.beginPath();
    for (let i = 0; i <= 20; i++) for (let j = 0; j <= 20; j++) { const p = N(-b / 2 + b * i / 20, -ho * j / 20); j ? c.lineTo(...p) : c.moveTo(...p); }
    for (let j = 0; j <= 14; j++) for (let i = 0; i <= 20; i++) { const p = N(-b / 2 + b * i / 20, -ho * j / 14); i ? c.lineTo(...p) : c.moveTo(...p); } c.stroke();
    const po = 3.2 * s, streif = (x0, y0, w, h, n, hoch) => { for (let i = 0; i < n; i++) { c.fillStyle = i % 2 ? '#fff' : '#e0202f'; hoch ? c.fillRect(x0, y0 + h * i / n, w, h / n + .5) : c.fillRect(x0 + w * i / n, y0, w / n + .5, h); } };
    streif(x - b / 2 - po, y - ho, po, ho, 10, 1); streif(x + b / 2, y - ho, po, ho, 10, 1); streif(x - b / 2 - po, y - ho - po, b + 2 * po, po, 15, 0);
    const fl = f ? weich((a - .22) / .35) : 0, zurueck = f ? weich((a - 1.2) / .5) : 0, dive = fl * (1 - zurueck), kx = x + Math.sin(t * 2.4) * b * .13 * (1 - fl) - (f ? f.tor : 0) * dive * b * .15; this.torwart(kx, y, s * .68, dive * -(f ? f.tor : 1), t);
    c.restore();
    if (f && a > .56 && !f.bumm) { f.bumm = true; this.tore++; const F = ['#e0202f', '#ffd23e', '#2f7df0', '#ffffff', '#28b463']; for (let i = 0; i < 110; i++) this.teile.push({ art: 'konfetti', x: x + zuf(-.6, .6) * b, y: y - ho - 10, vx: zuf(-260, 260), vy: zuf(-520, -80), r: zuf(4, 9), f: F[i % 5], w: zuf(0, 6), l: 0, d: zuf(1.3, 2.2) }); }
    if (f && a > .6 && a < 2.3) { const e = feder((a - .6) * 1.5), al = 1 - weich((a - 1.9) / .35); c.save(); c.globalAlpha = al; c.translate(x, y - ho - 24 * s); c.rotate(-.05 * S.r); c.scale(e, e); c.font = `900 ${27 * s}px "Arial Black","Helvetica Neue",Inter,sans-serif`; c.textAlign = 'center'; c.textBaseline = 'middle'; c.lineJoin = 'round'; c.lineWidth = 6 * s; c.strokeStyle = '#0f2f6e'; c.strokeText('TOR!', 0, 0); c.fillStyle = '#ffd23e'; c.fillText('TOR!', 0, 0); c.restore(); }
    if (q > .3) { const r = 15 * s; c.save(); c.globalAlpha = q; c.translate(x, y + b * .20); c.fillStyle = '#0c1a3d'; c.beginPath(); c.roundRect(-3.2 * r, -r * .72, 6.4 * r, 1.44 * r, r * .35); c.fill(); c.textBaseline = 'middle'; c.textAlign = 'center'; c.font = `700 ${r * .56}px -apple-system,Inter,sans-serif`; c.fillStyle = '#b9c8ec'; c.fillText('iPhone', -2.1 * r, 1); c.fillText('Mac', 2.2 * r, 1); c.fillStyle = '#ffd23e'; c.font = `800 ${r * .86}px -apple-system,Inter,sans-serif`; c.fillText(this.tore + ' : 0', .1 * r, 1); c.restore(); }
  }
  torwart(x, y, s, d, t) {                                              // d: -1..1 Hechtsprung, sonst Hampelmann
    const c = this.c, hu = Math.abs(Math.sin(t * 5)), A = Math.abs(d), haut = '#f0b48a', trikot = '#22b07d', hose = '#12305f'; c.save(); c.translate(x, y - (hu * 3 * (1 - A) + A * 22) * s); c.rotate(d * .95); c.scale(s, s); c.lineCap = 'round'; c.lineJoin = 'round';
    const li = (col, w, ...p) => { c.strokeStyle = col; c.lineWidth = w; c.beginPath(); p.forEach(q => c.lineTo(q[0], q[1])); c.stroke(); };
    const sp = 6 + hu * 8 * (1 - A) + A * 9, ar = mix(20 + hu * 26, 44, A); for (const e of [-1, 1]) { li(hose, 11, [e * 4, -36], [e * sp * .8, -19]); li(haut, 7, [e * sp * .8, -19], [e * sp, -4]); li('#fff', 6, [e * sp, -2], [e * (sp + 5), -1.5]); li(trikot, 9, [e * 9, -62], [e * 19, -58 - ar * .35]); li(haut, 6.5, [e * 19, -58 - ar * .35], [e * mix(26, 14, A), -58 - ar]); c.fillStyle = haut; c.beginPath(); c.arc(e * mix(26, 14, A), -61 - ar, 5, 0, TAU); c.fill(); }
    c.fillStyle = trikot; c.beginPath(); c.roundRect(-12, -68, 24, 35, 7); c.fill(); c.fillStyle = '#fff'; c.font = '800 14px Inter,sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText('1', 0, -50); c.fillStyle = haut; c.beginPath(); c.arc(0, -79, 9.5, 0, TAU); c.fill(); c.fillStyle = '#5a3419'; c.beginPath(); c.arc(0, -81, 9.8, Math.PI, TAU); c.quadraticCurveTo(5, -85, -9.8, -81); c.fill(); c.fillStyle = '#26180f'; for (const e of [-1, 1]) { c.beginPath(); c.arc(e * 3.4, -78, 1.3, 0, TAU); c.fill(); } c.restore();
  }
  tempo(S, k) { const c = this.c; c.lineCap = 'round'; for (let i = 0; i < 12; i++) { const y = S.y + (i - 5.5) * 17, q = (this.t * 1.8 + i * .37) % 1, a = Math.sin(q * Math.PI) * k * .8; c.strokeStyle = `rgba(255,150,40,${a})`; c.lineWidth = 3; c.beginPath(); c.moveTo(S.X(S.w * .8 * (1 - q)), y); c.lineTo(S.X(S.w * .8 * (1 - q) + 46), y); c.stroke(); } }

  teilchen(dt) {
    const c = this.c; for (const p of this.teile) {
      p.l += dt; const q = p.l / p.d; if (q >= 1) continue; p.x += p.vx * dt; p.y += p.vy * dt;
      if (p.art === 'rauch') { p.vx *= 1 - dt; p.vy *= 1 - dt; c.fillStyle = p.dunkel ? `rgba(70,40,56,${.55 * (1 - q)})` : `rgba(196,158,255,${.85 * (1 - q)})`; c.beginPath(); c.arc(p.x, p.y, p.r * (.6 + q * .9), 0, TAU); c.fill(); }
      else if (p.art === 'funke') { p.vy += 720 * dt; const r = p.r * (1 - q * .7); c.fillStyle = `rgba(255,${Math.round(mix(214, 60, q))},${Math.round(mix(110, 20, q))},${1 - q * q})`; c.beginPath(); c.arc(p.x, p.y, r, 0, TAU); c.fill(); c.fillStyle = `rgba(255,110,20,${.22 * (1 - q)})`; c.beginPath(); c.arc(p.x, p.y, r * 2.4, 0, TAU); c.fill(); }
      else { p.vy += 620 * dt; p.vx *= 1 - dt * 1.4; p.w += dt * 9; c.save(); c.globalAlpha = 1 - rein(q); c.translate(p.x, p.y); c.rotate(p.w); c.scale(1, Math.cos(p.w * 1.3)); c.fillStyle = p.f; c.fillRect(-p.r / 2, -p.r * .8, p.r, p.r * 1.6); c.restore(); }
    } this.teile = this.teile.filter(p => p.l < p.d && p.y < this.h + 80);
  }
}
g.Lichtsprung = { Buehne, EFFEKTE, klemm, weich };
})(window);
