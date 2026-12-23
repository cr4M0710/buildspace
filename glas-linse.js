/* ---------------------------------------------------------
   glas-linse.js – Liquid-Glass-Linse für die Leiste (wie die Tableiste in iOS)

   In Ruhe liegt eine getönte Kapsel auf dem aktiven Eintrag. Beim Berühren
   hebt sie sich als klare Glaslinse ab: größer als die Leiste, vergrößert die
   Symbole und bricht sie am Rand mit Farbsäumen. Sie folgt dem Finger, zieht
   sich bei Tempo in die Länge und rastet beim Loslassen ein.

   Zwei Bewegungen, wie bei WhatsApp:
   - Tippen: Die Kapsel gleitet sofort los, bleibt dabei dunkel und in der
     Leiste (rund 0,3 s, nach der Uhr gerechnet, daher ohne Nachlaufen).
   - Halten oder Ziehen: Sie hebt sich als klare Linse ab und folgt dem Finger.
   Geöffnet wird der Eintrag erst, wenn die Kapsel angekommen ist: Der
   Seitenwechsel rechnet kurz und würde die Bewegung sonst mittendrin anhalten.

   Technik: Safari kann den Seitenhintergrund nicht per SVG-Filter brechen.
   Darum werden die Symbole der Leiste in eine Textur gezeichnet und während
   der Bewegung von einem kleinen WebGL-Shader dargestellt (überall in der
   Leiste; innerhalb der Linse gebrochen). Danach übernimmt wieder das HTML.
   Ohne WebGL oder bei „Bewegung reduzieren“ springt nur die Kapsel.

   GlasLinse.anbringen(leiste, { item: ".rail-btn", aktiv: ".is-active" })
   Weitere Optionen: name (Beschriftung), marke (Zähler am Symbol),
   sofort (Knöpfe ohne eigenen Ort wie Menü und Suche: gleich auslösen). Die
   Handball-Apps rufen das über handball-look.js auf.
--------------------------------------------------------- */
(function () {
  "use strict";
  if (window.GlasLinse) return;
  var RAND = 22;                                   // Platz um die Leiste, in den die Linse hineinragt
  var doc = document.documentElement;
  /* Startseite: data-theme light/dark · Handball-Apps: hell/dunkel oder ohne Angabe wie das Gerät */
  function istHell() {
    var t = doc.getAttribute("data-theme");
    if (t === "light" || t === "hell") return true;
    if (t === "dark" || t === "dunkel") return false;
    return !(window.matchMedia && matchMedia("(prefers-color-scheme: dark)").matches);
  }
  function ruhig() { return doc.classList.contains("calm") || (window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches); }

  var VERT = "attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}";
  var FRAG = [
    "precision highp float;",
    "uniform vec2 uRes,uBar,uC,uH;uniform float uD,uL,uK,uHell,uRad;uniform sampler2D uA,uB;",
    "float kapsel(vec2 p,vec2 h,float r){r=min(r,min(h.x,h.y));vec2 q=abs(p)-h+r;return length(max(q,0.))+min(max(q.x,q.y),0.)-r;}",
    "vec4 tex(sampler2D t,vec2 p){vec2 u=p/uRes;if(u.x<0.||u.y<0.||u.x>1.||u.y>1.)return vec4(0.);return texture2D(t,u);}",
    /* Was unter der Linse liegt: Symbole, Leistenkante und die Seite außerhalb der Leiste */
    "vec4 szene(vec2 p){float s=kapsel(p-uRes*.5,uBar*.5,uRad);",
    "  float aus=smoothstep(-.6,.8,s);vec4 o=mix(vec4(0.,0.,0.,.46),vec4(.93,.93,.95,.55),uHell)*aus;",
    "  float k=exp(-s*s*.55);o+=mix(vec4(.62),vec4(.30,.30,.36,.42),uHell)*k*(1.-o.a*.4);",
    "  vec4 i=tex(uB,p);return i+o*(1.-i.a);}",
    "void main(){",
    "  vec2 p=vec2(gl_FragCoord.x,uRes.y*uD-gl_FragCoord.y)/uD;",
    "  vec2 q=p-uC;float r=min(uH.x,uH.y);float d=kapsel(q,uH,r);",
    "  vec4 o;float l=clamp(uL,0.,1.25);",
    "  if(d>1.){o=tex(uA,p);",
    "    float sch=exp(-max(d,0.)*.16)*.20*l*uK*mix(1.,.55,uHell);o=o+vec4(0.,0.,0.,sch)*(1.-o.a);}",
    "  else{",
    "    vec2 e=vec2(.75,0.);vec2 n=normalize(vec2(kapsel(q+e.xy,uH,r)-kapsel(q-e.xy,uH,r),kapsel(q+e.yx,uH,r)-kapsel(q-e.yx,uH,r))+1e-5);",
    "    float t=clamp(1.+d/(r*.62),0.,1.);",             /* 0 innen, 1 am Rand */
    "    float bieg=pow(t,4.6);",
    "    vec2 basis=uC+q/(1.+.17*l*(1.-t*t));",
    "    vec3 C=vec3(0.),A=vec3(0.),W=vec3(0.);",
    /* Lichtspektrum in neun Schritten: jede Farbe bricht etwas anders */
    "    for(int i=0;i<9;i++){float f=float(i)/8.;",
    "      vec3 w=clamp(vec3(1.-abs(f-.12)*2.9,1.-abs(f-.5)*2.9,1.-abs(f-.88)*2.9),0.,1.);",
    "      vec4 s=szene(basis-n*bieg*l*(r*.72)*(1.+(f-.5)*.46));",
    "      C+=w*s.rgb;A+=w*s.a;W+=w;}",
    "    C/=W;A/=W;float a=max(A.r,max(A.g,A.b));vec3 grund=mix(vec3(.11),vec3(.97),uHell);",
    "    vec4 g=vec4(C+(a-A)*grund,a);",
    "    g.rgb+=abs(A-dot(A,vec3(.3333)))*bieg*l*mix(.55,.0,uHell);",
    /* Kapsel in Ruhe: getönt; als Linse: klar */
    "    float tu=1.-uK;vec4 ton=mix(vec4(0.,0.,0.,.42),vec4(.0,.0,.03,.10),uHell)*tu+mix(vec4(.035),vec4(.16),uHell)*(1.-tu);",
    "    o=g+ton*(1.-g.a);",
    /* Lichtkanten: oben links und unten rechts hell, dazu ein feiner dunkler Saum */
    "    float li=pow(abs(dot(n,normalize(vec2(-.55,-.84)))),2.2);",
    "    float ka=exp(-pow(d+1.1,2.)*1.1);float in2=exp(-pow(d+3.4,2.)*.16);",
    "    vec4 hl=vec4(1.)*(ka*(.20+.62*li)+in2*.13*li)*l;hl*=mix(1.,1.15,uHell);o=hl+o*(1.-hl.a);",
    "    float sa=exp(-pow(d-.1,2.)*2.2)*.34*l;o=vec4(0.,0.,0.,sa)*mix(1.,.5,uHell)+o*(1.-sa*mix(1.,.5,uHell));",
    "    float m=1.-smoothstep(-.5,.5,d);vec4 u=tex(uA,p);o=mix(u,o,m);}",
    "  gl_FragColor=o;}"
  ].join("\n");

  /* Symbole als Bild; einmal geladen, sofort wieder verfügbar */
  var bilder = {};
  function svgBild(svg, farbe, voll, w, h, fertig) {
    var k = svg.cloneNode(true);
    k.setAttribute("xmlns", "http://www.w3.org/2000/svg"); k.setAttribute("width", w * 4); k.setAttribute("height", h * 4);
    k.setAttribute("style", "color:" + farbe + (voll ? ";fill:" + farbe + ";fill-opacity:.38" : ""));
    if (voll && k.getAttribute("fill") === "none") k.removeAttribute("fill");
    var src = "data:image/svg+xml;charset=utf-8," + encodeURIComponent(new XMLSerializer().serializeToString(k));
    var b = bilder[src];
    if (!b) { b = bilder[src] = new Image(); b.onload = function () { b.da = true; fertig(); }; b.src = src; }
    return b.da ? b : null;
  }

  function anbringen(leiste, opt) {
    if (!leiste || leiste._linse) return;
    opt = Object.assign({ item: "a,button", aktiv: ".is-active", name: ".rail-name", marke: "", sofort: "[data-rail]" }, opt || {});
    leiste._linse = true;
    leiste.classList.add("hat-linse");

    var pille = document.createElement("span"); pille.className = "linse-pille"; pille.setAttribute("aria-hidden", "true");
    var cv = document.createElement("canvas"); cv.className = "linse-glas"; cv.setAttribute("aria-hidden", "true");
    cv.style.cssText = "position:absolute;left:-" + (RAND + 1) + "px;top:-" + (RAND + 1) + "px;pointer-events:none;visibility:hidden;z-index:3;max-width:none";
    var gl = null, U = {}, texA, texB, tot = false;
    function bauen() {
      function sh(t, s) { var x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); return x; }
      var pr = gl.createProgram(), f = sh(gl.FRAGMENT_SHADER, FRAG);
      gl.attachShader(pr, sh(gl.VERTEX_SHADER, VERT)); gl.attachShader(pr, f); gl.linkProgram(pr);
      if (!gl.getProgramParameter(pr, gl.LINK_STATUS)) { if (window.console) console.warn("Glas-Linse:", gl.getShaderInfoLog(f)); return false; }
      gl.useProgram(pr);
      gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
      gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
      var a = gl.getAttribLocation(pr, "a"); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
      ["uRes", "uBar", "uC", "uH", "uD", "uL", "uK", "uHell", "uRad", "uA", "uB"].forEach(function (n) { U[n] = gl.getUniformLocation(pr, n); });
      function tx(i) { var t = gl.createTexture(); gl.activeTexture(gl.TEXTURE0 + i); gl.bindTexture(gl.TEXTURE_2D, t);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR); return t; }
      texA = tx(0); texB = tx(1);
      gl.uniform1i(U.uA, 0); gl.uniform1i(U.uB, 1);
      return true;
    }
    try { gl = cv.getContext("webgl", { alpha: true, premultipliedAlpha: true, antialias: false, depth: false }); } catch (e) {}
    if (gl && !bauen()) gl = null;
    cv.addEventListener("webglcontextlost", function (e) { e.preventDefault(); tot = true; offen = null; ende(); });
    cv.addEventListener("webglcontextrestored", function () { tot = !bauen(); alt = ""; });

    /* ---------- Maße (unskaliert, relativ zur Leiste) ---------- */
    var W = 0, H = 0, quer = true, punkte = [];
    function messen() {
      W = leiste.offsetWidth; H = leiste.offsetHeight; quer = W > H; punkte = [];
      leiste.querySelectorAll(opt.item).forEach(function (el) {
        if (!el.offsetWidth) return;
        punkte.push({ el: el, x: el.offsetLeft + el.offsetWidth / 2 + leiste.clientLeft, y: el.offsetTop + el.offsetHeight / 2 + leiste.clientTop, w: el.offsetWidth, h: el.offsetHeight });
      });
    }
    function aktiver() { var a = punkte.filter(function (p) { return p.el.matches(opt.aktiv); }); return a[a.length - 1] || null; }
    function naechster(v) { var b = null; punkte.forEach(function (p) { var d = Math.abs((quer ? p.x : p.y) - v); if (!b || d < b.d) b = { p: p, d: d }; }); return b && b.p; }

    /* ---------- Textur: alle Symbole und Namen der Leiste ---------- */
    var alt = "", flA = document.createElement("canvas"), flB = document.createElement("canvas"), D = 2;
    function zeichneTextur(ziel, voll) {
      var w = W + RAND * 2, h = H + RAND * 2;
      ziel.width = Math.round(w * D); ziel.height = Math.round(h * D);
      var c = ziel.getContext("2d"); c.scale(ziel.width / w, ziel.height / h);
      var r0 = leiste.getBoundingClientRect(), f = r0.width / W || 1;
      function ort(el) { var r = el.getBoundingClientRect(); return { x: (r.left - r0.left) / f + RAND, y: (r.top - r0.top) / f + RAND, w: r.width / f, h: r.height / f }; }
      /* Außerhalb der Linse sehen alle Symbole normal aus, darin wie der aktive Eintrag. */
      var akt = aktiver(), sonst = punkte.filter(function (p) { return p !== akt && !p.el.matches(opt.aktiv); })[0];
      var fAktiv = akt && getComputedStyle(akt.el).color, fNormal = sonst && getComputedStyle(sonst.el).color;
      punkte.forEach(function (p) {
        var cs = getComputedStyle(p.el), farbe = voll ? fAktiv || cs.color : (p === akt && fNormal) || cs.color;
        c.globalAlpha = parseFloat(cs.opacity) || 1;
        p.el.querySelectorAll("img").forEach(function (im) {
          var o = ort(im); if (!im.complete || !im.naturalWidth || !o.w) return;
          c.save(); c.beginPath(); var rr = Math.min(o.w / 2, parseFloat(getComputedStyle(im).borderTopLeftRadius) || 0);
          c.moveTo(o.x + rr, o.y); c.arcTo(o.x + o.w, o.y, o.x + o.w, o.y + o.h, rr); c.arcTo(o.x + o.w, o.y + o.h, o.x, o.y + o.h, rr); c.arcTo(o.x, o.y + o.h, o.x, o.y, rr); c.arcTo(o.x, o.y, o.x + o.w, o.y, rr); c.clip();
          c.drawImage(im, o.x, o.y, o.w, o.h); c.restore();
        });
        p.el.querySelectorAll("svg").forEach(function (sv) {
          var o = ort(sv); if (!o.w) return;
          var marke = sv.closest(".rail-more"), fv = marke ? getComputedStyle(marke).color : farbe;
          if (marke) { var m = ort(marke); c.fillStyle = getComputedStyle(marke).backgroundColor; c.beginPath(); c.arc(m.x + m.w / 2, m.y + m.h / 2, m.w / 2, 0, 7); c.fill(); }
          var b = svgBild(sv, fv, voll && !marke, o.w, o.h, function () { alt = ""; textur(); });
          if (b) c.drawImage(b, o.x, o.y, o.w, o.h);
        });
        var na = p.el.querySelector(opt.name);
        if (na && na.offsetWidth) {
          var o = ort(na), ns = getComputedStyle(na);
          c.font = (voll ? 700 : ns.fontWeight) + " " + ns.fontSize + " " + ns.fontFamily; c.fillStyle = farbe; c.textAlign = "center"; c.textBaseline = "middle";
          c.fillText(na.textContent, o.x + o.w / 2, o.y + o.h / 2 + 0.5);
        }
        var ma = opt.marke && p.el.querySelector(opt.marke);
        if (ma && ma.offsetWidth) {
          var z = ort(ma), ms = getComputedStyle(ma), ra = z.h / 2;
          c.fillStyle = ms.backgroundColor; c.beginPath(); c.moveTo(z.x + ra, z.y);
          c.arcTo(z.x + z.w, z.y, z.x + z.w, z.y + z.h, ra); c.arcTo(z.x + z.w, z.y + z.h, z.x, z.y + z.h, ra); c.arcTo(z.x, z.y + z.h, z.x, z.y, ra); c.arcTo(z.x, z.y, z.x + z.w, z.y, ra); c.fill();
          c.font = ms.fontWeight + " " + ms.fontSize + " " + ms.fontFamily; c.fillStyle = ms.color; c.textAlign = "center"; c.textBaseline = "middle";
          c.fillText(ma.textContent, z.x + z.w / 2, z.y + z.h / 2 + 0.5);
        }
      });
    }
    function textur() {
      if (!gl || tot || !W) return;
      D = Math.max(2, Math.min(3, window.devicePixelRatio || 1));
      var sig = W + "x" + H + "x" + D + istHell() + (doc.getAttribute("data-theme") || "") + punkte.map(function (p) { var m = opt.marke && p.el.querySelector(opt.marke); return p.x + "," + p.y + p.el.className + p.el.textContent + (m ? m.offsetWidth : ""); }).join("|");
      if (sig === alt) return;
      alt = sig;
      cv.style.width = W + RAND * 2 + "px"; cv.style.height = H + RAND * 2 + "px";
      cv.width = Math.round((W + RAND * 2) * D); cv.height = Math.round((H + RAND * 2) * D);
      zeichneTextur(flA, false); zeichneTextur(flB, true);
      if (alt !== sig) return;
      gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, texA); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, flA);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, texB); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, flB);
    }

    /* ---------- Bewegung ---------- */
    var pos = null, v = 0, ziel = 0, L = 0, vL = 0, K = 0, breite = 44, dehnung = 0;
    var druck = false, zieht = false, raf = 0, last = 0;
    var tipp = null;        // laufendes Gleiten { von, nach, wVon, wNach, t0, dauer }
    var offen = null;       // Eintrag, der nach dem Ankommen geöffnet wird
    var warten = 0;         // Kapsel ist da, die Seite hat den Eintrag aber noch nicht als aktiv markiert
    function achse(p) { return quer ? p.x : p.y; }
    function weite(p) { return quer ? p.w : p.h; }
    function ruhelage(p) {
      if (!p) { pille.style.opacity = "0"; return; }
      pille.style.opacity = "1"; pille.style.width = p.w + "px"; pille.style.height = p.h + "px";
      pille.style.transform = "translate(" + (p.x - p.w / 2 - leiste.clientLeft) + "px," + (p.y - p.h / 2 - leiste.clientTop) + "px)";
    }
    function ende() {
      cancelAnimationFrame(raf); raf = 0; clearTimeout(warten); warten = 0; tipp = null; L = vL = v = K = dehnung = 0;
      leiste.classList.remove("linse-an"); doc.classList.remove("linse-aktiv"); cv.style.visibility = "hidden"; leiste.style.scale = "";
      messen(); var a = aktiver(); pos = a ? achse(a) : null; ruhelage(a);
    }
    function los() {
      if (!gl || tot) return;
      clearTimeout(warten); warten = 0;
      if (raf) return;
      textur(); leiste.classList.add("linse-an"); doc.classList.add("linse-aktiv"); cv.style.visibility = "visible"; last = performance.now(); raf = requestAnimationFrame(schritt);
    }
    function weich(x) { x = Math.max(0, Math.min(1, x)); return 1 - Math.pow(1 - Math.pow(x, 1.2), 3); }
    function tippen(p) {
      var n = naechster(pos), weg = Math.abs(achse(p) - pos);
      tipp = { von: pos, nach: achse(p), wVon: raf ? breite : weite(n || p), wNach: weite(p), t0: performance.now(), dauer: 235 + Math.min(70, weg * 0.22), L0: L, K0: K };
      ziel = tipp.nach; los();
    }
    /* Angekommen: Eintrag öffnen. Das Glasbild bleibt stehen, bis die Seite ihn als aktiv markiert hat. */
    function angekommen() {
      cancelAnimationFrame(raf); raf = 0; tipp = null; L = vL = v = K = dehnung = 0; pos = ziel; malen();
      var p = offen; offen = null;
      if (!p) { ende(); return; }
      warten = setTimeout(function () { warten = 0; messen(); var a = aktiver(); if (!druck && a && Math.abs(achse(a) - pos) > 1) tippen(a); else if (!druck) ende(); }, 600);
      p.el.click();
      if (!warten) return;
      messen(); var a = aktiver(); if (a && Math.abs(achse(a) - pos) < 1) { textur(); ende(); }
    }
    function schritt(now) {
      raf = requestAnimationFrame(schritt);
      var dt = Math.max(0.001, Math.min(0.032, (now - last) / 1000)); last = now;
      if (tipp) {
        /* Vordere Kante eilt voraus, hintere zieht nach: So streckt sich die Kapsel. */
        var u = Math.max(0, (performance.now() - tipp.t0) / tipp.dauer), weg = tipp.nach - tipp.von;
        var vorn = weich(u * 1.22), hinten = weich((u - 0.16) / 0.84), alt0 = pos;
        pos = tipp.von + weg * (vorn + hinten) / 2; v = (pos - alt0) / dt;
        dehnung = Math.min(34, Math.abs(weg) * (vorn - hinten) / 2);
        breite = tipp.wVon + (tipp.wNach - tipp.wVon) * vorn;
        L = u >= 1 ? 0 : tipp.L0 * (1 - u) + 0.8 * Math.sin(Math.PI * Math.min(1, u)) * Math.min(1, Math.abs(weg) / 30); K = tipp.K0 * Math.max(0, 1 - u * 1.6);
        if (u >= 1) {
          if (druck) { tipp = null; v = 0; pos = ziel; L = dehnung = 0; }   // Finger liegt noch auf
          else { angekommen(); return; }
        }
        malen(); return;
      }
      var hoch = druck ? 1 : 0, n = 4, h = dt / n, k = zieht ? 1500 : 520, c = zieht ? 74 : 42;
      for (var i = 0; i < n; i++) {
        v += ((ziel - pos) * k - v * c) * h; pos += v * h;
        vL += ((hoch - L) * (hoch ? 420 : 620) - vL * (hoch ? 27 : 46)) * h; L += vL * h;
      }
      K += (hoch - K) * Math.min(1, dt * 14); dehnung = 0;
      var na = naechster(pos); if (na) breite += (weite(na) - breite) * Math.min(1, dt * 16);
      if (!hoch && Math.abs(ziel - pos) < 0.8 && L < 0.05) { angekommen(); return; }
      malen();
    }
    function malen() {
      var na = naechster(pos); if (!na || !gl || tot) return;
      var l = Math.max(0, L), tempo = tipp ? 0 : Math.min(1, Math.abs(v) / 1500);
      var laengs = breite / 2 + (quer ? 14 : 9) * l * K + 13 * tempo * l + dehnung;
      var querh = (quer ? na.h : na.w) / 2, zielq = (quer ? H : W) / 2 - 1 + 7 * K;
      querh = querh + (zielq - querh) * Math.min(1.1, l) - 4 * tempo * l;
      var m = quer ? H / 2 : W / 2;
      leiste.style.scale = String(1 + (0.01 + 0.018 * K) * l);
      gl.viewport(0, 0, cv.width, cv.height);
      gl.uniform2f(U.uRes, W + RAND * 2, H + RAND * 2); gl.uniform2f(U.uBar, W, H);
      gl.uniform2f(U.uC, (quer ? pos : m) + RAND, (quer ? m : pos) + RAND);
      gl.uniform2f(U.uH, quer ? laengs : querh, quer ? querh : laengs);
      gl.uniform1f(U.uD, cv.height / (H + RAND * 2)); gl.uniform1f(U.uL, l); gl.uniform1f(U.uK, K); gl.uniform1f(U.uRad, Math.min(W, H) / 2);
      gl.uniform1f(U.uHell, istHell() ? 1 : 0);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    }
    function gleiten(p) {
      if (!p) { ende(); return; }
      if (!gl || tot || ruhig() || pos === null) { ende(); return; }
      if (Math.abs(achse(p) - pos) > 1) { offen = null; tippen(p); } else ende();
    }

    /* ---------- Finger und Maus ---------- */
    var start = null, unterdruecken = 0, halten = 0;
    function laengs(e) { var r = leiste.getBoundingClientRect(), f = r.width / W || 1; return quer ? (e.clientX - r.left) / f : (e.clientY - r.top) / f; }
    function abstand(e) { var r = leiste.getBoundingClientRect(); return quer ? Math.max(r.top - e.clientY, e.clientY - r.bottom) : Math.max(r.left - e.clientX, e.clientX - r.right); }
    function grenzen(x) { var a = punkte[0], b = punkte[punkte.length - 1]; return Math.max(achse(a), Math.min(achse(b), x)); }
    function abheben() {
      clearTimeout(halten);
      if (!start || start.frei) return;
      start.frei = true; druck = true; tipp = null;
      if (pos === null) pos = achse(start.p);
      if (!raf) { var n = naechster(pos); if (n) breite = weite(n); }
      los();
    }
    leiste.addEventListener("pointerdown", function (e) {
      if (e.button || e.ctrlKey || e.metaKey || e.shiftKey || !gl || tot || ruhig()) return;
      if (!e.target.closest(opt.item)) return;
      if (offen) { var o = offen; offen = null; o.el.click(); }      // schneller Doppelwechsel: nichts verschlucken
      if (!raf || !punkte.length) messen();
      if (!punkte.length) return;
      try { leiste.setPointerCapture(e.pointerId); } catch (x) {}
      var p = naechster(laengs(e));
      start = { id: e.pointerId, x: e.clientX, y: e.clientY, p: p, frei: false, ort: !p.el.matches(opt.sofort) }; zieht = false;
      if (pos === null) { pos = achse(p); breite = weite(p); }
      ziel = achse(p);
      if (start.ort && Math.abs(ziel - pos) > 1) { druck = true; tippen(p); }
      halten = setTimeout(abheben, 240);
    });
    leiste.addEventListener("pointermove", function (e) {
      if (!start || e.pointerId !== start.id) return;
      if (!zieht && Math.hypot(e.clientX - start.x, e.clientY - start.y) > 7) { zieht = true; abheben(); }
      if (zieht) ziel = grenzen(laengs(e));
    });
    function loslassen(e, abbruch) {
      if (!start || e.pointerId !== start.id) return;
      clearTimeout(halten);
      var st = start, p = st.frei ? naechster(laengs(e)) : st.p; start = null; druck = false; zieht = false;
      unterdruecken = Date.now() + 350;
      if (abbruch || !p || abstand(e) > 70) { gleiten(aktiver()); return; }
      /* Menü, Suche und Co. sind keine Orte: gleich auslösen, die Kapsel bleibt beim aktiven Eintrag. */
      if (p.el.matches(opt.sofort)) { p.el.click(); if (raf) { messen(); gleiten(aktiver()); } return; }
      if (!raf) { if (Math.abs(achse(p) - pos) < 1 && !cvAn()) p.el.click(); else { offen = p; ziel = achse(p); angekommen(); } return; }
      offen = p; ziel = achse(p);
    }
    function cvAn() { return cv.style.visibility === "visible"; }
    leiste.addEventListener("pointerup", function (e) { loslassen(e, false); });
    leiste.addEventListener("pointercancel", function (e) { loslassen(e, true); });
    leiste.addEventListener("click", function (e) { if (e.isTrusted && Date.now() < unterdruecken) { e.preventDefault(); e.stopImmediatePropagation(); } }, true);
    leiste.addEventListener("dragstart", function (e) { e.preventDefault(); });
    leiste.addEventListener("contextmenu", function (e) { if (start) e.preventDefault(); });

    /* ---------- Leiste neu gezeichnet, Größe oder Thema geändert ---------- */
    function einhaengen() {
      if (pille.parentNode !== leiste) leiste.insertBefore(pille, leiste.firstChild);
      if (cv.parentNode !== leiste) leiste.appendChild(cv);
    }
    var plan = 0;
    function abgleich() { cancelAnimationFrame(plan); plan = requestAnimationFrame(function () { 
      if (!leiste.offsetWidth || start || offen) return;             // während einer Berührung nicht dazwischenfunken
      messen(); var a = aktiver();
      if (warten && !(a && Math.abs(achse(a) - pos) < 1)) return;    // Seite wechselt noch
      textur(); vorwaermen(); if (tipp && a && Math.abs(achse(a) - tipp.nach) < 1) return;
      gleiten(a);
    }); }
    /* Einmal unsichtbar zeichnen, damit die Grafikkarte beim ersten Tippen nicht erst rechnen muss. */
    var warm = false;
    function vorwaermen() { if (warm || !gl || tot || raf || !W) return; warm = true; var p0 = pos; pos = p0 === null ? W / 2 : p0; L = 0.5; malen(); pos = p0; L = 0; leiste.style.scale = ""; }

    new MutationObserver(function (rs) {
      einhaengen();
      if (rs.some(function (r) { return r.type === "childList" || (r.target !== leiste && r.target.matches && r.target.matches(opt.item + (opt.marke ? "," + opt.marke : ""))); })) abgleich();
    }).observe(leiste, { childList: true, subtree: true, attributes: true, attributeFilter: opt.marke ? ["class", "style"] : ["class"] });
    new MutationObserver(abgleich).observe(doc, { attributes: true, attributeFilter: ["data-theme"] });
    if (window.matchMedia) { var mq = matchMedia("(prefers-color-scheme: dark)"); if (mq.addEventListener) mq.addEventListener("change", abgleich); }
    if (window.ResizeObserver) {
      var ro = new ResizeObserver(function () { if (!raf && !start && !warten) { pos = null; abgleich(); } });
      ro.observe(leiste);
      if (opt.marke) leiste.querySelectorAll(opt.item).forEach(function (el) { ro.observe(el); });   // einzelne Einträge können ausgeblendet werden
    }
    einhaengen(); abgleich();
    window.addEventListener("load", function () { alt = ""; abgleich(); });
  }

  window.GlasLinse = { anbringen: anbringen };
})();
