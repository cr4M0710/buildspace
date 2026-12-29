/* koerper.js – gemeinsame 3D-Zeichnung geometrischer Körper für alle Mathe-Tools auf buildspace.
   Dritte Stil-Datei neben szene.js (Three.js) und stil.js (2D). Zeichnet Quader, Prismen, Pyramiden, Zylinder,
   Kegel, Kugeln, Halbkugeln und Würfelbauten als SVG: echtes Licht (oben links), Farbverläufe auf runden
   Mänteln, weicher Schatten am Boden, verdeckte Kanten gestrichelt, Maßlinien. Alles Vektor → scharf im Druck.
   Jede Zeichnung bringt ihre Verläufe selbst mit und läuft deshalb auch in Druckbögen und PDF-Exporten.

   Einbinden im <head>:   <script src="koerper.js"></script>
   Koordinaten: x nach rechts, y nach hinten, z nach oben.
     const K = BuildspaceKoerper;
     const teile = [K.quader(5,3,4)];                                   // auch zylinder, kegel, pyramide, prisma, kugel, halbkugel
     const cam = K.passe(teile, {x:40,y:30,w:320,h:280}, {yaw:.5, pitch:.45});  // oder {schraeg:true} = Schrägbild 45°, halbe Tiefe
     svg.innerHTML = K.zeichne(teile, cam, {farbe:'#4F86C6', grund:'#E8A33D', schatten:true, verdeckt:true})
                   + K.mass(cam, [0,0,0], [5,0,0], 'a = 5 cm', {mitte:[2.5,1.5,2]});
   Optionen zeichne: farbe (Mantel), grund (Grundfläche/Deckel), stil:'druck' (blass, kopierfähig, ohne Schatten),
     liegend:true am Prisma (Grundfläche vorn), deckkraft, schatten, verdeckt, kante (Linienfarbe), sw (Linienstärke). Ein Teil kann eigene farbe/grund haben.
   Für eigene Zeichnungen: K.kamera(o), K.eben(cam, punkte2d, normale, farbe) und K.rund(…) liefern [defs, fill].
*/
(function(){
  'use strict';
  if (window.BuildspaceKoerper) return;
  var PI = Math.PI, nr = 0, PRE = 'bk' + Math.random().toString(36).slice(2, 7) + '-';
  function id(){ return PRE + (++nr); }
  function n1(v){ return Math.round(v * 100) / 100; }
  function pt(p){ return n1(p[0]) + ',' + n1(p[1]); }
  function dot(a, b){ return a[0]*b[0] + a[1]*b[1] + a[2]*b[2]; }
  function sub(a, b){ return [a[0]-b[0], a[1]-b[1], a[2]-b[2]]; }
  function norm(a){ var l = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0]/l, a[1]/l, a[2]/l]; }
  function comb(a, x, b, y, c, z){ return [a[0]*x+b[0]*y+c[0]*z, a[1]*x+b[1]*y+c[1]*z, a[2]*x+b[2]*y+c[2]*z]; }

  /* ---------- Farbe ---------- */
  var FC = {};
  function rgb(c){
    if (FC[c]) return FC[c];
    var s = String(c).trim(), m;
    if (/^#[0-9a-f]{3}$/i.test(s)) s = '#' + s[1]+s[1]+s[2]+s[2]+s[3]+s[3];
    if (/^#[0-9a-f]{6}$/i.test(s)) m = [parseInt(s.slice(1,3),16), parseInt(s.slice(3,5),16), parseInt(s.slice(5,7),16)];
    else { m = s.match(/[\d.]+/g); m = m && m.length >= 3 ? m.slice(0,3).map(Number) : [79,134,198]; }
    return (FC[c] = m);
  }
  function hex(a){ return '#' + a.map(function(v){ v = Math.max(0, Math.min(255, Math.round(v))); return (v < 16 ? '0' : '') + v.toString(16); }).join(''); }
  function mische(a, b, k){ a = rgb(a); b = rgb(b); return hex([0,1,2].map(function(i){ return a[i]*(1-k) + b[i]*k; })); }
  /* i = Helligkeit 0…1; 0.62 = Grundfarbe */
  function ton(farbe, i, druck){
    if (druck){ farbe = mische(farbe, '#ffffff', 0.7); i = 0.62 + (i - 0.62) * 0.55; }
    i = Math.max(0, Math.min(1.25, i));
    return i < 0.62 ? mische(farbe, mische(farbe, '#0B1B33', 0.78), (0.62 - i) * 1.35) : mische(farbe, '#ffffff', Math.min(0.94, (i - 0.62) * 1.25));
  }

  /* ---------- Kamera ---------- */
  function kamera(o){
    o = o || {};
    var c = { U: o.U || 1, x: o.x || 0, y: o.y || 0, schraeg: !!o.schraeg }, R, H, d;
    if (o.schraeg){
      var kc = o.kc != null ? o.kc : 0.5*Math.SQRT1_2, ks = o.ks != null ? o.ks : 0.5*Math.SQRT1_2;
      R = [1, kc, 0]; H = [0, ks, 1]; d = [-kc, 1, -ks];
      c.licht = norm([-0.42, -0.62, 0.72]);
    } else {
      var a = o.yaw || 0, b = o.pitch != null ? o.pitch : 0.45, ca = Math.cos(a), sa = Math.sin(a), cb = Math.cos(b), sb = Math.sin(b);
      R = [ca, sa, 0]; H = [-sa*sb, ca*sb, cb]; d = [-sa*cb, ca*cb, -sb];
      c.licht = norm(comb(R, -0.46, H, 0.6, d, -0.66));
    }
    c.d = d; c.auge = norm([-d[0], -d[1], -d[2]]); c.R = R; c.H = H;
    c.p = function(P){ return [c.x + dot(P, R) * c.U, c.y - dot(P, H) * c.U]; };
    return c;
  }
  function hell(cam, n, glanz){
    var l = Math.max(0, dot(n, cam.licht)), i = 0.27 + 0.68 * l;
    if (glanz){ var h = norm(comb(cam.licht, 1, cam.auge, 1, n, 0)); i += glanz * Math.pow(Math.max(0, dot(n, h)), 26); }
    return i;
  }

  /* ---------- Füllungen: liefern [defs, fill] – fill mit Ersatzfarbe, falls der Verlauf nicht erreichbar ist (z. B. Kopie eines ausgeblendeten Bildes) ---------- */
  function lin(x1, y1, x2, y2, stops){
    var k = id();
    return ['<linearGradient id="' + k + '" gradientUnits="userSpaceOnUse" x1="' + n1(x1) + '" y1="' + n1(y1) + '" x2="' + n1(x2) + '" y2="' + n1(y2) + '">' +
      stops.map(function(s){ return '<stop offset="' + Math.round(s[0]*1000)/1000 + '" stop-color="' + s[1] + '"/>'; }).join('') + '</linearGradient>', 'url(#' + k + ') ' + stops[stops.length >> 1][1]];
  }
  function eben(cam, Q, n, farbe, o){
    o = o || {}; n = norm(n);
    var i = hell(cam, n), x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9;
    Q.forEach(function(q){ x0 = Math.min(x0, q[0]); x1 = Math.max(x1, q[0]); y0 = Math.min(y0, q[1]); y1 = Math.max(y1, q[1]); });
    var oben = Math.abs(n[2]) > 0.9;
    return lin(oben ? x0 : (x0*0.65 + x1*0.35), y0, oben ? x1 : (x0*0.35 + x1*0.65), y1,
      [[0, ton(farbe, i + 0.09, o.druck)], [0.55, ton(farbe, i, o.druck)], [1, ton(farbe, i - (oben ? 0.06 : 0.12), o.druck)]]);
  }
  /* Mantel: P(t) = Bildpunkt am Grundkreis, N(t) = Normale, sichtbar von t0-al bis t0+al, achse = Bildrichtung der Körperachse */
  function rund(P, N, t0, al, achse, cam, farbe, o){
    o = o || {}; var g = Math.min(al, PI/2 - 0.001), A = P(t0 - g), B = P(t0 + g), dx = B[0]-A[0], dy = B[1]-A[1], L = Math.hypot(achse[0], achse[1]);
    if (L > 1e-3){ var ax = -achse[1]/L, ay = achse[0]/L, k = dx*ax + dy*ay; if (Math.abs(k) > 1e-3){ dx = ax*k; dy = ay*k; } }
    var LL = dx*dx + dy*dy || 1, st = [], m = 14, last = -1;
    for (var j = 0; j <= m; j++){
      var t = t0 - g + 2*g*j/m, q = P(t), off = ((q[0]-A[0])*dx + (q[1]-A[1])*dy)/LL;
      off = Math.max(last, Math.min(1, Math.max(0, off))); last = off;
      var rand = Math.pow(Math.abs(j/m*2 - 1), 6) * 0.06;                       // zarter Lichtsaum am Rand (Licht vom Tisch)
      st.push([off, ton(farbe, hell(cam, norm(N(t)), o.druck ? 0.05 : 0.2) + rand, o.druck)]);
    }
    return lin(A[0], A[1], A[0]+dx, A[1]+dy, st);
  }
  function kugelFuell(c, r, farbe, o){
    o = o || {}; var k = id(), T = [[0,1.2],[0.12,1.02],[0.4,0.8],[0.68,0.6],[0.9,0.36],[1,0.44]];
    return ['<radialGradient id="' + k + '" gradientUnits="userSpaceOnUse" cx="' + n1(c[0]) + '" cy="' + n1(c[1]) + '" r="' + n1(r) + '" fx="' + n1(c[0]-r*0.38) + '" fy="' + n1(c[1]-r*0.44) + '">' +
      T.map(function(s){ return '<stop offset="' + s[0] + '" stop-color="' + ton(farbe, s[1], o.druck) + '"/>'; }).join('') + '</radialGradient>', 'url(#' + k + ') ' + ton(farbe, 0.8, o.druck)];
  }

  /* ---------- Körper ---------- */
  function ecken(a, b, x, y){ x = x || 0; y = y || 0; return [[x,y],[x+a,y],[x+a,y+b],[x,y+b]]; }
  function mit(o, e){ if (e) for (var k in e) o[k] = e[k]; return o; }
  function quader(a, b, h, e){ e = e || {}; return prisma(ecken(a, b, e.x, e.y), h, e); }
  function prisma(basis, h, e){ var z = (e && e.z) || 0; return mit({ t: 'eck', unten: ccw(basis), oben: null, z0: z, z1: z + h }, e); }
  function pyramide(basis, h, e){ var z = (e && e.z) || 0; basis = ccw(typeof basis === 'number' ? ecken(basis, basis, e && e.x, e && e.y) : basis); var m = schwer(basis); return mit({ t: 'eck', unten: basis, spitze: [m[0], m[1], z + h], z0: z, z1: z + h }, e); }
  function zylinder(r, h, e){ var z = (e && e.z) || 0; return mit({ t: 'zyl', r: r, m: [r, r], z0: z, z1: z + h }, e); }
  function kegel(r, h, e){ var z = (e && e.z) || 0; return mit({ t: 'keg', r: r, m: [r, r], z0: z, z1: z + h }, e); }
  function kugel(r, e){ return mit({ t: 'kug', r: r, m: [r, r], z0: (e && e.z) || 0 }, e); }
  function halbkugel(r, e){ return mit({ t: 'hk', r: r, m: [r, r], z0: (e && e.z) || 0 }, e); }
  function ccw(b){ var s = 0; b.forEach(function(p, i){ var q = b[(i+1)%b.length]; s += p[0]*q[1] - q[0]*p[1]; }); return s >= 0 ? b : b.slice().reverse(); }
  function schwer(b){ var x = 0, y = 0; b.forEach(function(p){ x += p[0]; y += p[1]; }); return [x/b.length, y/b.length]; }
  function kreis(T, z, n){ var a = []; n = n || 48; for (var i = 0; i < n; i++) a.push([T.m[0] + T.r*Math.cos(2*PI*i/n), T.m[1] + T.r*Math.sin(2*PI*i/n), z]); return a; }
  function punkte(T, cam){
    if (T.t === 'eck' && T.liegend) return T.unten.map(function(p){ return [p[0],T.z0,p[1]]; }).concat(T.unten.map(function(p){ return [p[0],T.z1,p[1]]; }));
    if (T.t === 'eck') return T.unten.map(function(p){ return [p[0],p[1],T.z0]; }).concat(T.spitze ? [T.spitze] : T.unten.map(function(p){ return [p[0],p[1],T.z1]; }));
    if (T.t === 'zyl') return kreis(T, T.z0).concat(kreis(T, T.z1));
    if (T.t === 'keg') return kreis(T, T.z0).concat([[T.m[0], T.m[1], T.z1]]);
    return kreis(T, T.z0);
  }
  /* sucht Maßstab und Lage, damit alle Teile in den Kasten passen */
  function passe(teile, box, camO, maxU){
    var c = kamera(mit(mit({}, camO), { U: 1, x: 0, y: 0 })), x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9;
    function nimm(x, y){ x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
    teile.forEach(function(T){
      if (T.t === 'kug'){ var q = c.p([T.m[0], T.m[1], T.z0 + T.r]); nimm(q[0]-T.r, q[1]-T.r); nimm(q[0]+T.r, q[1]+T.r); return; }
      if (T.t === 'hk'){ var s = c.p([T.m[0], T.m[1], T.z0]); nimm(s[0]-T.r, s[1]-T.r); nimm(s[0]+T.r, s[1]); }
      punkte(T).forEach(function(P){ var q = c.p(P); nimm(q[0], q[1]); });
    });
    var bw = x1-x0 || 1, bh = y1-y0 || 1, U = Math.min(box.w/bw, box.h/bh, maxU || 1e9);
    return kamera(mit(mit({}, camO), { U: U, x: box.x + (box.w - bw*U)/2 - x0*U, y: box.y + (box.h - bh*U)/2 - y0*U }));
  }

  /* ---------- Kreisbogen → affin abgebildete Bézierkurven (exakt rund, kein Vieleck) ---------- */
  function bogen(cam, T, z, a, b, start){
    var n = Math.max(1, Math.ceil(Math.abs(b-a)/(PI/3))), h = (b-a)/n, k = 4/3*Math.tan(h/4), s = '';
    function P(t, e){ return cam.p([T.m[0] + T.r*(Math.cos(t) - e*Math.sin(t)), T.m[1] + T.r*(Math.sin(t) + e*Math.cos(t)), z]); }
    s += (start || 'M') + pt(P(a, 0));
    for (var i = 0; i < n; i++){ var t = a + i*h; s += ' C' + pt(P(t, k)) + ' ' + pt(P(t+h, -k)) + ' ' + pt(P(t+h, 0)); }
    return s;
  }
  function linie(d, st){ return '<path d="' + d + '" ' + st + '/>'; }

  /* ---------- Schatten auf dem Tisch ---------- */
  function schatten(teile, cam){
    if (cam.d[2] > -0.03) return '';
    teile = teile.map(function(T){                                              // liegendes Prisma: Standfläche = Breite × Tiefe
      if (!T.liegend) return T;
      var x = T.unten.map(function(p){ return p[0]; }), y = T.unten.map(function(p){ return p[1]; }), a = Math.min.apply(0, x);
      return { unten: ecken(Math.max.apply(0, x) - a, T.z1 - T.z0, a, T.z0), z0: Math.min.apply(0, y), z1: Math.max.apply(0, y) * 0.6 };
    });
    var z = 1e9, P = []; teile.forEach(function(T){ z = Math.min(z, T.z0); });
    var hoch = 0;
    teile.forEach(function(T){
      hoch = Math.max(hoch, (T.z1 != null ? T.z1 : T.z0 + 2*T.r) - z);
      if (T.z0 > z + 1e-6) return;
      var k = T.t === 'kug' ? 0.5 : 1, m = T.unten ? schwer(T.unten) : T.m;
      (T.unten || kreis(T, 0, 24)).forEach(function(p){ P.push([m[0]+(p[0]-m[0])*k, m[1]+(p[1]-m[1])*k]); });
    });
    if (!P.length) return '';
    var w = [0.34*cam.R[0] + 0.2*cam.d[0], 0.34*cam.R[1] + 0.2*cam.d[1]], f = Math.min(hoch, 1.1*spann(P));
    var Q = P.concat(P.map(function(p){ return [p[0]+w[0]*f, p[1]+w[1]*f]; })).map(function(p){ return cam.p([p[0], p[1], z]); });
    var E = P.map(function(p){ return cam.p([p[0], p[1], z]); }), k1 = id(), gr = Math.max(2, spann(Q) * 0.035);
    var x = Q.map(function(q){ return q[0]; }), y = Q.map(function(q){ return q[1]; }), m = gr*4,
      X = Math.min.apply(0, x)-m, Y = Math.min.apply(0, y)-m, W = Math.max.apply(0, x)+m-X, H = Math.max.apply(0, y)+m-Y;
    function pl(a){ return huelle(a).map(pt).join(' '); }
    return '<defs><filter id="' + k1 + '" filterUnits="userSpaceOnUse" x="' + n1(X) + '" y="' + n1(Y) + '" width="' + n1(W) + '" height="' + n1(H) + '"><feGaussianBlur stdDeviation="' + n1(gr) + '"/></filter></defs>' +
      '<g class="bk-schatten" filter="url(#' + k1 + ')"><polygon points="' + pl(Q) + '" fill="#0B1B33" fill-opacity=".26"/><polygon points="' + pl(E) + '" fill="#0B1B33" fill-opacity=".3" stroke="#0B1B33" stroke-opacity=".3" stroke-width="' + n1(gr) + '"/></g>';
  }
  function spann(P){ var x = P.map(function(p){ return p[0]; }), y = P.map(function(p){ return p[1]; }); return Math.max(Math.max.apply(0,x)-Math.min.apply(0,x), Math.max.apply(0,y)-Math.min.apply(0,y)); }
  function huelle(P){
    P = P.slice().sort(function(a, b){ return a[0]-b[0] || a[1]-b[1]; });
    function halb(L){ var s = []; L.forEach(function(p){ while (s.length > 1 && (s[s.length-1][0]-s[s.length-2][0])*(p[1]-s[s.length-2][1]) - (s[s.length-1][1]-s[s.length-2][1])*(p[0]-s[s.length-2][0]) <= 0) s.pop(); s.push(p); }); s.pop(); return s; }
    return halb(P).concat(halb(P.slice().reverse()));
  }

  /* ---------- Zeichnen ---------- */
  function einTeil(T, cam, o){
    var defs = '', fl = '', zu = '', auf = '', druck = o.stil === 'druck', fo = { druck: druck };
    var fm = T.farbe || o.farbe || '#4F86C6', fg = T.grund || o.grund || fm, op = T.deckkraft || o.deckkraft || 1;
    var kf = o.kante || (druck ? '#1F2937' : mische(fm, '#0B1B33', 0.72)), sw = o.sw || 2;
    var SO = 'fill="none" stroke="' + kf + '" stroke-width="' + sw + '" stroke-linecap="round" stroke-linejoin="round"';
    var DA = 'fill="none" stroke="' + kf + '" stroke-width="' + n1(sw*0.7) + '" stroke-dasharray="' + n1(sw*2.4) + ' ' + n1(sw*2.1) + '" stroke-opacity="' + (druck ? .8 : .55) + '"';
    function fuelle(d, g){ defs += g[0]; fl += '<path d="' + d + '" fill="' + g[1] + '" fill-opacity="' + op + '"/>'; }
    function vieleck(Q){ return 'M' + Q.map(pt).join(' L') + ' Z'; }

    if (T.t === 'eck'){
      var n = T.unten.length, V = T.unten.map(function(p){ return [p[0],p[1],T.z0]; }), F = [], i, j;
      if (T.spitze) V.push(T.spitze); else T.unten.forEach(function(p){ V.push([p[0],p[1],T.z1]); });
      if (T.liegend) V = V.map(function(p){ return [p[0], p[2], p[1]]; });       // Grundfläche vorn, Körper reicht nach hinten
      var bo = [], de = []; for (i = 0; i < n; i++){ bo.unshift(i); de.push(n+i); }
      F.push({ i: bo, g: 1 }); if (!T.spitze) F.push({ i: de, g: 1 });
      for (i = 0; i < n; i++){ j = (i+1)%n; F.push({ i: T.spitze ? [i, j, n] : [i, j, n+j, n+i] }); }
      var K = {};
      F.forEach(function(f, fi){
        var a = V[f.i[0]], u = sub(V[f.i[1]], a), v = sub(V[f.i[2]], a);
        f.n = norm([u[1]*v[2]-u[2]*v[1], u[2]*v[0]-u[0]*v[2], u[0]*v[1]-u[1]*v[0]]);
        if (T.liegend) f.n = [-f.n[0], -f.n[1], -f.n[2]];
        f.s = dot(f.n, cam.d) < -1e-6;
        f.i.forEach(function(p, q){ var r = f.i[(q+1)%f.i.length], k = Math.min(p,r) + '_' + Math.max(p,r); (K[k] = K[k] || []).push(f); });
        if (f.s && !(f.g && fi === 1 && T.ohneDeckel)){ var Q = f.i.map(function(p){ return cam.p(V[p]); }); fuelle(vieleck(Q), eben(cam, Q, f.n, f.g ? fg : fm, fo)); }
      });
      Object.keys(K).forEach(function(k){
        var e = k.split('_').map(Number), s = K[k].some(function(f){ return f.s; }), d = 'M' + pt(cam.p(V[e[0]])) + ' L' + pt(cam.p(V[e[1]]));
        if (s) auf += d; else zu += d;
      });
    } else if (T.t === 'zyl' || T.t === 'keg'){
      var dh = Math.hypot(cam.d[0], cam.d[1]), tv = Math.atan2(-cam.d[1], -cam.d[0]), h = T.z1 - T.z0, al = PI/2, unten = cam.d[2] > 1e-6;
      if (T.t === 'keg'){ var q = dh < 1e-6 ? (cam.d[2] < 0 ? -2 : 2) : T.r*cam.d[2]/(h*dh); al = q <= -1 ? PI : q >= 1 ? 0 : Math.acos(q); }
      var a0 = tv-al, a1 = tv+al, zB = T.z0, S = [T.m[0], T.m[1], T.z1];
      var P = function(t){ return cam.p([T.m[0]+T.r*Math.cos(t), T.m[1]+T.r*Math.sin(t), zB]); };
      var N = T.t === 'zyl' ? function(t){ return [Math.cos(t), Math.sin(t), 0]; } : function(t){ return [h*Math.cos(t), h*Math.sin(t), T.r]; };
      var A = cam.p([T.m[0],T.m[1],T.z0]), B = cam.p(S), ach = [B[0]-A[0], B[1]-A[1]], voll = function(z){ return bogen(cam, T, z, 0, 2*PI) + ' Z'; };
      var kr = function(z){ return kreis(T, z, 24).map(cam.p); };
      if (T.t === 'zyl'){
        if (dh > 1e-6) fuelle(bogen(cam, T, T.z0, a0, a1) + bogen(cam, T, T.z1, a1, a0, ' L') + ' Z', rund(P, N, tv, al, ach, cam, fm, fo));
        var zs = unten ? T.z0 : T.z1, zv = unten ? T.z1 : T.z0;
        if (Math.abs(cam.d[2]) > 1e-6 && !(T.ohneDeckel && !unten)) fuelle(voll(zs), eben(cam, kr(zs), [0,0,unten ? -1 : 1], fg, fo));
        if (!(T.ohneDeckel && !unten)) auf += voll(zs); else auf += bogen(cam, T, zs, a0, a1);
        auf += bogen(cam, T, zv, a0, a1); if (!T.ohneBoden) zu += bogen(cam, T, zv, a1, a0 + 2*PI);
        [a0, a1].forEach(function(t){ var c = Math.cos(t)*T.r + T.m[0], s = Math.sin(t)*T.r + T.m[1]; auf += 'M' + pt(cam.p([c,s,T.z0])) + ' L' + pt(cam.p([c,s,T.z1])); });
      } else {
        if (al > 0) fuelle(al >= PI ? voll(T.z0) : bogen(cam, T, T.z0, a0, a1) + ' L' + pt(B) + ' Z', rund(P, N, tv, al, ach, cam, fm, fo));
        if (unten){ fuelle(voll(T.z0), eben(cam, kr(T.z0), [0,0,-1], fg, fo)); auf += voll(T.z0); }
        else { auf += al >= PI ? voll(T.z0) : bogen(cam, T, T.z0, a0, a1); if (al < PI) zu += bogen(cam, T, T.z0, a1, a0 + 2*PI); }
        if (al > 0 && al < PI) auf += 'M' + pt(P(a0)) + ' L' + pt(B) + ' L' + pt(P(a1));
      }
    } else {
      var voll2 = T.t === 'kug', c = cam.p([T.m[0], T.m[1], T.z0 + (voll2 ? T.r : 0)]), R = T.r*cam.U, tv2 = Math.atan2(-cam.d[1], -cam.d[0]), ob = cam.d[2] <= 0;
      if (voll2){
        fuelle('M' + n1(c[0]-R) + ',' + n1(c[1]) + ' a' + n1(R) + ',' + n1(R) + ' 0 1 1 ' + n1(2*R) + ',0 a' + n1(R) + ',' + n1(R) + ' 0 1 1 ' + n1(-2*R) + ',0 Z', kugelFuell(c, R, fm, fo));
        auf += 'M' + n1(c[0]-R) + ',' + n1(c[1]) + ' a' + n1(R) + ',' + n1(R) + ' 0 1 1 ' + n1(2*R) + ',0 a' + n1(R) + ',' + n1(R) + ' 0 1 1 ' + n1(-2*R) + ',0';
        if (T.aequator !== false && Math.hypot(cam.d[0], cam.d[1]) > 1e-6){
          var v = bogen(cam, T, T.z0+T.r, tv2-PI/2, tv2+PI/2), w = bogen(cam, T, T.z0+T.r, tv2+PI/2, tv2+3*PI/2);
          fl += linie(v, 'fill="none" stroke="' + kf + '" stroke-opacity=".6" stroke-width="' + n1(sw*.7) + '"'); zu += w;
        }
      } else {
        var d2 = bogen(cam, T, T.z0, tv2-PI/2, tv2+PI/2), li = cam.p([T.m[0]+T.r*Math.cos(tv2-PI/2), T.m[1]+T.r*Math.sin(tv2-PI/2), T.z0]);
        fuelle(d2 + ' A' + n1(R) + ',' + n1(R) + ' 0 0 0 ' + pt(li) + ' Z', kugelFuell(c, R, fm, fo));
        auf += d2 + ' A' + n1(R) + ',' + n1(R) + ' 0 0 0 ' + pt(li);
        zu += bogen(cam, T, T.z0, tv2+PI/2, tv2+3*PI/2);
      }
    }
    return { defs: defs, fl: fl, zu: zu ? linie(zu, DA) : '', auf: linie(auf, SO) };
  }
  function zeichne(teile, cam, o){
    o = o || {}; if (!Array.isArray(teile)) teile = [teile];
    var s = o.schatten && o.stil !== 'druck' ? schatten(teile, cam) : '', t = teile.map(function(T){ return einTeil(T, cam, o); });
    s += '<defs>' + t.map(function(x){ return x.defs; }).join('') + '</defs>';
    t.forEach(function(x){ s += x.fl + (o.verdeckt === false ? '' : x.zu) + x.auf; });
    return s;
  }

  /* ---------- Würfelbauten: liste = [[x,y,z],…] von hinten nach vorn, farbe(x,y,z,i) → Farbe ---------- */
  function wuerfelbau(liste, cam, farbe, o){
    o = o || {}; var defs = '', c = {}, s = '', druck = o.stil === 'druck';
    var FL = [ [[0,-1,0],[[0,0,0],[1,0,0],[1,0,1],[0,0,1]]], [[1,0,0],[[1,0,0],[1,1,0],[1,1,1],[1,0,1]]], [[-1,0,0],[[0,1,0],[0,0,0],[0,0,1],[0,1,1]]], [[0,1,0],[[1,1,0],[0,1,0],[0,1,1],[1,1,1]]], [[0,0,1],[[0,0,1],[1,0,1],[1,1,1],[0,1,1]]] ]
      .filter(function(f){ return dot(f[0], cam.d) < -1e-6; });
    liste.forEach(function(w, i){
      var f = typeof farbe === 'function' ? farbe(w[0], w[1], w[2], i) : farbe, kf = o.kante || (druck ? '#1F2937' : mische(f, '#0B1B33', 0.62));
      FL.forEach(function(x, fi){
        var k = f + fi, h = hell(cam, x[0]);
        if (!c[k]){ c[k] = id(); defs += '<linearGradient id="' + c[k] + '" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="' + ton(f, h+0.09, druck) + '"/><stop offset="1" stop-color="' + ton(f, h-0.07, druck) + '"/></linearGradient>'; }
        s += '<polygon points="' + x[1].map(function(q){ return pt(cam.p([w[0]+q[0], w[1]+q[1], w[2]+q[2]])); }).join(' ') + '" fill="url(#' + c[k] + ') ' + ton(f, h, druck) + '" stroke="' + kf + '" stroke-width="' + (o.sw || 1) + '" stroke-linejoin="round"/>';
      });
    });
    return '<defs>' + defs + '</defs>' + s;
  }

  /* ---------- Beschriftung ---------- */
  function text(x, y, t, o){
    o = o || {};
    return '<text x="' + n1(x) + '" y="' + n1(y) + '" text-anchor="' + (o.anker || 'middle') + '" dominant-baseline="central" style="font-size:' + (o.fs || 15) + 'px;font-weight:' + (o.fett || 700) + ';fill:' + (o.farbe || 'var(--ink,#1B2F4A)') +
      ';user-select:none;-webkit-user-select:none;stroke:' + (o.hof || 'var(--card,#fff)') + ';stroke-width:' + n1((o.fs || 15)*.28) + 'px;paint-order:stroke;stroke-linejoin:round"' + (o.klasse ? ' class="' + o.klasse + '"' : '') + '>' + t + '</text>';
  }
  /* rechter Winkel im Raum: Viertelkreis mit Punkt, perspektivisch richtig in der Ebene S–A–B */
  function rechterWinkel(cam, S, A, B, o){
    o = o || {}; var u = sub(A, S), v = sub(B, S), lu = Math.hypot(u[0],u[1],u[2]), lv = Math.hypot(v[0],v[1],v[2]), r = Math.min((o.r || 20)/cam.U, lu*0.4, lv*0.4), k = 0.5523;
    u = norm(u); v = norm(v);
    function P(a, b){ return pt(cam.p([S[0]+(u[0]*a+v[0]*b)*r, S[1]+(u[1]*a+v[1]*b)*r, S[2]+(u[2]*a+v[2]*b)*r])); }
    var m = P(0.42, 0.42).split(','), f = o.farbe || '#0F2340';
    return '<path d="M' + P(1,0) + ' C' + P(1,k) + ' ' + P(k,1) + ' ' + P(0,1) + '" fill="none" stroke="' + f + '" stroke-width="1.8"/><circle cx="' + m[0] + '" cy="' + m[1] + '" r="2.1" fill="' + f + '"/>';
  }
  /* Maßlinie neben einer Kante A–B, vom Punkt „mitte“ weggerückt */
  function mass(cam, A, B, t, o){
    o = o || {}; var a = cam.p(A), b = cam.p(B), m = o.mitte ? cam.p(o.mitte) : [cam.x, cam.y], dx = b[0]-a[0], dy = b[1]-a[1], L = Math.hypot(dx, dy);
    if (L < 6) return '';
    var nx = -dy/L, ny = dx/L; if (((a[0]+b[0])/2-m[0])*nx + ((a[1]+b[1])/2-m[1])*ny < 0){ nx = -nx; ny = -ny; }
    var w = o.abstand != null ? o.abstand : 13, f = o.farbe || 'var(--muted,#5B677A)', z = 4;
    var p = [a[0]+nx*w, a[1]+ny*w], q = [b[0]+nx*w, b[1]+ny*w];
    var s = '<path d="M' + pt(p) + ' L' + pt(q) + ' M' + pt([p[0]-nx*z, p[1]-ny*z]) + ' L' + pt([p[0]+nx*z, p[1]+ny*z]) + ' M' + pt([q[0]-nx*z, q[1]-ny*z]) + ' L' + pt([q[0]+nx*z, q[1]+ny*z]) + '" fill="none" stroke="' + f + '" stroke-width="1.6" stroke-linecap="round"/>';
    var fs = o.fs || 15, ax = Math.abs(nx) > 0.45 ? (nx > 0 ? 'start' : 'end') : 'middle', r = w + (ax === 'middle' ? fs*0.95 : 8);
    return s + text((a[0]+b[0])/2 + nx*r, (a[1]+b[1])/2 + ny*r, t, { fs: fs, anker: ax, farbe: o.textfarbe, hof: o.hof });
  }

  window.BuildspaceKoerper = { kamera: kamera, passe: passe, zeichne: zeichne, schatten: schatten, eben: eben, rund: rund, kugelFuell: kugelFuell, bogen: bogen, mass: mass, text: text, wuerfelbau: wuerfelbau, huelle: huelle, rechterWinkel: rechterWinkel,
    quader: quader, prisma: prisma, pyramide: pyramide, zylinder: zylinder, kegel: kegel, kugel: kugel, halbkugel: halbkugel, ecken: ecken, mische: mische, ton: ton, version: 1 };
})();
