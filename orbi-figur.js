/* ---------------------------------------------------------
   orbi-figur.js – die 3D-Figur „Orbi“ (ohne Bibliothek)
   Eine kleine Figur aus schimmerndem Glas mit dunklem Visier und
   einem Umlaufring. Sie wird live per WebGL gezeichnet (Abstands-
   funktionen im Fragment-Shader), hat einen durchsichtigen Hinter-
   grund und passt darum auf helle und dunkle Seiten.

   const o = OrbiFigur.erstellen(canvas)   // null, wenn WebGL fehlt
   o.blick(x, y)      -1 … 1, wohin Orbi schaut
   o.geste("winken" | "huepfen" | "nicken" | "suchen")
   o.froh(true)       lachende Augen
   o.modus({ hell: false, boden: true })
   o.start() / o.stop() / o.bild()        // bild() = ein Standbild
--------------------------------------------------------- */
(function () {
  "use strict";

  var VERT = "attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}";
  var FRAG = [
    "precision highp float;",
    "uniform vec2 uRes;uniform float uTime,uHell,uBoden,uBlink,uFroh,uHop,uSquash,uNeugier;",
    "uniform vec2 uAuge;uniform mat3 uKopf,uRing;uniform vec3 uHandL,uHandR;",
    "const float FLOOR=-.86;",

    "float ell(vec3 p,vec3 r){float k0=length(p/r),k1=length(p/(r*r));return k0*(k0-1.)/k1;}",
    "float smin(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}",
    "float arm(vec3 p,vec3 a,vec3 b){vec3 pa=p-a,ba=b-a;float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.);return length(pa-ba*h)-mix(.068,.108,h);}",
    "vec3 kopf(vec3 p){return uKopf*(p-vec3(0.,.42,0.));}",
    "vec3 ring(vec3 p){return uRing*(p-vec3(0.,-.2,0.));}",

    /* Gestalt: Kopf, Körper, Arme, Füße – x = Abstand, y = Material (1 Haut, 2 Ring, 3 Mond) */
    "vec2 map(vec3 p){",
    "  p.y-=uHop;p.y=(p.y-FLOOR)/uSquash+FLOOR;p.xz*=mix(1.,uSquash,.5);",
    "  vec3 k=kopf(p);",
    "  float d=ell(k-vec3(0.,.12,0.),vec3(.64,.55,.55));",
    "  float b=ell(p-vec3(0.,-.4,0.),vec3(.35,.4,.32));",
    "  vec3 f=vec3(abs(p.x)-.17,p.y+.775,p.z-.07);",
    "  b=smin(b,ell(f,vec3(.155,.085,.2)),.09);",
    "  d=smin(d,b,.05);",
    "  float ar=min(arm(p,vec3(-.35,-.24,.02),uHandL),arm(p,vec3(.35,-.24,.02),uHandR));",
    "  d=smin(d,ar,.03);",
    "  vec3 q=ring(p);",
    "  float r=length(vec2(length(q.xz)-.76,q.y*.62))-.017;",
    "  float a=uTime*.7;float m=length(q-vec3(cos(a),0.,sin(a))*.76)-.068;",
    "  vec2 o=vec2(d,1.);if(r<o.x)o=vec2(r,2.);if(m<o.x)o=vec2(m,3.);return o;}",

    "vec3 nrm(vec3 p){vec2 e=vec2(1.,-1.)*.0012;return normalize(e.xyy*map(p+e.xyy).x+e.yyx*map(p+e.yyx).x+e.yxy*map(p+e.yxy).x+e.xxx*map(p+e.xxx).x);}",

    /* Markenverlauf: Blau, Violett, Pink, Bernstein */
    "vec3 farbe(float t){t=clamp(t,0.,1.);",
    "  vec3 a=vec3(.20,.48,1.),b=vec3(.47,.27,.98),c=vec3(.96,.36,.76),d=vec3(1.,.66,.36);",
    "  return t<.4?mix(a,b,smoothstep(0.,.4,t)):t<.74?mix(b,c,smoothstep(.4,.74,t)):mix(c,d,smoothstep(.74,1.,t));}",
    "float verlauf(vec3 p){return .47+p.x*.52-p.y*.10;}",

    /* Studio-Licht als Spiegelung: große Softbox oben links, Streifen rechts, warmer Horizont */
    "vec3 studio(vec3 r){",
    "  float s1=smoothstep(.55,.0,length((r.xy-vec2(-.42,.72))*vec2(1.,1.5)))*step(0.,r.z+.35);",
    "  float s2=smoothstep(.10,.03,abs(r.x-.74))*smoothstep(-.35,.1,r.y)*smoothstep(.75,.4,r.y);",
    "  vec3 h=mix(vec3(.10,.07,.26),vec3(.42,.48,.95),smoothstep(-.3,1.,r.y));",
    "  h+=vec3(1.,.42,.42)*exp(-abs(r.y+.12)*7.)*.35;",
    "  return h+vec3(1.)*s1*1.25+vec3(1.,.9,.95)*s2*.8;}",

    "float bogen(vec2 p,float r,float w){p.y+=r*.55;float a=atan(p.x,p.y);float d=abs(length(p)-r);return max(d-w,(abs(a)-1.02)*r);}",

    "vec3 gesicht(vec3 k,vec3 n,vec3 rd,vec3 haut,out float vis){",
    "  vec2 u=k.xy-vec2(0.,.10);",
    "  vec2 q=abs(u/vec2(.475,.34));float f=pow(pow(q.x,2.7)+pow(q.y,2.7),1./2.7);",
    "  float px=2.6/uRes.y;",
    "  vis=(1.-smoothstep(1.-px*2.5,1.+px*2.5,f))*step(0.,k.z);",
    "  float kante=smoothstep(.06,0.,abs(f-1.03))*step(0.,k.z);",
    "  float fr=pow(1.-max(dot(n,-rd),0.),4.);",
    "  vec3 g=mix(vec3(.030,.022,.085),vec3(.075,.040,.16),smoothstep(-.3,.3,u.y));",
    "  g+=haut*smoothstep(.62,1.02,f)*.34;",
    "  g+=studio(reflect(rd,n))*(.05+fr*.5);",
    "  vec2 e=u-uAuge;float sx=sign(e.x);vec2 z=vec2(abs(e.x)-.19,e.y-.015);",
    "  float neu=1.+uNeugier*.16*sx;",
    "  vec2 zz=z/vec2(.074*neu,max(.122*uBlink*neu,.010));float offen=(length(zz)-1.)*min(.074,max(.122*uBlink,.010));",
    "  float lach=bogen(z-vec2(0.,.012),.078,.0165);",
    "  float d=mix(offen,lach,smoothstep(.35,.65,uFroh));",
    "  vec2 m=e-vec2(0.,-.135);m.y=-m.y;float mund=bogen(m,mix(.044,.066,uFroh),mix(.0085,.012,uFroh));",
    "  float dd=min(d,mund);",
    "  float an=1.-smoothstep(-px*.7,px*.7,dd);",
    "  vec3 licht=mix(vec3(.80,.90,1.),vec3(1.),smoothstep(-.1,.12,z.y));",
    "  g=mix(g,licht*1.06,an);g+=vec3(.42,.50,1.)*exp(-max(dd,0.)*26.)*.42*(1.-an);",
    "  g+=vec3(.55,.62,1.)*smoothstep(.55,.95,f)*smoothstep(1.,.86,f)*smoothstep(.02,.30,u.y)*smoothstep(.25,-.35,u.x)*.30;g+=haut*kante*.22;return g;}",

    "vec3 schatt(vec3 p,vec3 rd,float mat){",
    "  vec3 n=nrm(p);vec3 r=reflect(rd,n);float nv=max(dot(n,-rd),0.);float fr=pow(1.-nv,3.);",
    "  vec3 q=p;q.y-=uHop;vec3 haut=farbe(verlauf(q)+n.x*.10);",
    "  vec3 L=normalize(vec3(-.45,.8,.65));",
    "  if(mat>2.5){vec3 c=vec3(1.,.80,.56);return c*(.45+.65*max(dot(n,L),0.))+fr*vec3(1.,.7,.6)+pow(max(dot(r,L),0.),40.);}",
    "  if(mat>1.5){vec3 c=farbe(.5+p.x*.62);return mix(c,vec3(1.),.35)*(.75+.5*max(dot(n,L),0.))+fr*.3;}",
    "  float wrap=dot(n,L)*.5+.5;",
    "  float ao=clamp(map(p+n*.11).x/.11,0.,1.);",
    "  float dicke=pow(nv,1.5);",
    /* Glas: innen tief und satt, zum Rand hin hell durchleuchtet */
    "  vec3 tief=haut*haut*mix(.34,.62,uHell)+haut*mix(.05,.16,uHell);",
    "  vec3 c=mix(mix(haut,vec3(1.),.22),tief,dicke*mix(.80,.42,uHell));",
    "  c*=mix(.60,1.16,wrap*wrap)*mix(.55,1.,ao);",
    "  c+=haut*pow(max(dot(n,-L),0.),1.4)*.42;",
    "  c+=studio(r)*(.10+.62*fr);",
    "  c+=vec3(1.)*pow(max(dot(r,L),0.),70.)*.75;",
    "  vec3 kp=p;kp.y-=uHop;kp.y=(kp.y-FLOOR)/uSquash+FLOOR;",
    "  vec3 k=kopf(kp);",
    "  if(k.y>-.42&&length((k-vec3(0.,.12,0.))/vec3(.64,.55,.55))<1.06){float v;vec3 g=gesicht(k,n,rd,haut,v);c=mix(c,g,v);}",
    "  return c;}",

    "void main(){",
    "  float s=2.75/uRes.y;vec2 u=(gl_FragCoord.xy-.5*uRes)*s;",
    "  float spiegel=0.;",
    "  if(uBoden>.5&&u.y<FLOOR){spiegel=(FLOOR-u.y);u.y=2.*FLOOR-u.y;}",
    "  vec3 ro=vec3(0.,.12,6.2);vec3 rd=normalize(vec3(u.x,u.y-.12,-6.2));",
    "  float px=s*.75;float t=4.9,mn=1e3,tm=t;vec2 h=vec2(1.,0.);float treffer=0.;",
    "  if(abs(u.x)<1.10&&u.y>-1.15&&u.y<1.42){",
    "  for(int i=0;i<64;i++){h=map(ro+rd*t);if(h.x<mn){mn=h.x;tm=t;}if(h.x<.0009){treffer=1.;break;}t+=h.x*.88;if(t>7.6)break;}}",
    "  else mn=.6;",
    "  vec4 o=vec4(0.);",
    /* weiche Kante: knapp verfehlte Strahlen anteilig färben */
    "  float a=max(treffer,1.-smoothstep(0.,px*1.5,mn));",
    "  if(a>.002){vec3 p=ro+rd*(treffer>.5?t:tm);vec2 m=map(p);vec3 c=schatt(p,rd,m.y);c=c/(1.+max(max(c.r,max(c.g,c.b))-.92,0.)*.75);o=vec4(clamp(c,0.,1.)*a,a);}",
    "  vec3 g=farbe(.47+u.x*.52);float halo=exp(-mn*9.)*.34+exp(-mn*3.4)*.10;halo*=smoothstep(1.12,.72,abs(u.x))*smoothstep(1.37,1.0,abs(u.y));",
    "  halo*=mix(1.,.0,uHell);",
    "  o+=vec4(g*halo,halo*.45)*(1.-a);",
    /* Schatten auf heller Fläche */
    "  float bs=uHell*(1.-uBoden)*exp(-dot((u-vec2(0.,FLOOR-.03))*vec2(2.3,13.),(u-vec2(0.,FLOOR-.03))*vec2(2.3,13.)))*.30*(1.-clamp(uHop*2.,0.,.75));",
    "  o+=vec4(vec3(.10,.07,.26)*bs,bs)*(1.-o.a);",
    "  if(spiegel>0.)o*=.62*exp(-spiegel*4.6)*smoothstep(.5,.3,spiegel);",
    "  gl_FragColor=o;}"
  ].join("\n");

  function mat3(yaw, pitch, roll) {
    var cy = Math.cos(yaw), sy = Math.sin(yaw), cx = Math.cos(pitch), sx = Math.sin(pitch), cz = Math.cos(roll), sz = Math.sin(roll);
    /* R = Rz * Ry * Rx, gebraucht wird die Umkehrung (= transponiert), Spalten zuerst */
    var m = [cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx, sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx, -sy, cy * sx, cy * cx];
    return new Float32Array([m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8]]);
  }
  function weich(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }

  function erstellen(canvas) {
    var gl = null;
    var opt = { alpha: true, premultipliedAlpha: true, antialias: false, depth: false, stencil: false, powerPreference: "low-power" };
    try { gl = canvas.getContext("webgl", opt); } catch (e) {}
    if (!gl) return null;
    var fp = gl.getShaderPrecisionFormat(gl.FRAGMENT_SHADER, gl.HIGH_FLOAT);
    if (!fp || !fp.precision) return null;

    var U = {}, prog = null;
    function bauen() {
      function sh(typ, src) { var s = gl.createShader(typ); gl.shaderSource(s, src); gl.compileShader(s); return s; }
      prog = gl.createProgram();
      var v = sh(gl.VERTEX_SHADER, VERT), f = sh(gl.FRAGMENT_SHADER, FRAG);
      gl.attachShader(prog, v); gl.attachShader(prog, f); gl.linkProgram(prog);
      if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) { if (window.console) console.warn("Orbi:", gl.getShaderInfoLog(f)); return false; }
      gl.useProgram(prog);
      gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
      gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
      var a = gl.getAttribLocation(prog, "a");
      gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
      U = {};
      ["uRes", "uTime", "uHell", "uBoden", "uBlink", "uFroh", "uHop", "uSquash", "uNeugier", "uAuge", "uKopf", "uRing", "uHandL", "uHandR"].forEach(function (n) { U[n] = gl.getUniformLocation(prog, n); });
      return true;
    }
    if (!bauen()) return null;

    var ziel = { x: 0, y: 0 }, kopf = { x: 0, y: 0, vx: 0, vy: 0 };
    var hell = false, boden = false, frohSoll = 0, froh = 0, neugier = 0, blink = 1, blinkT = 2.2;
    var geste = null, gesteT = 0, zeit = 0, raf = 0, last = 0, guete = 1, langsam = 0, umschau = 4, tot = false;

    function groesse() {
      var r = canvas.getBoundingClientRect();
      var w = canvas.offsetWidth || r.width, h = canvas.offsetHeight || r.height;
      if (!w || !h) return false;
      var d = 2 * guete;
      var W = Math.round(w * d), H = Math.round(h * d);
      if (canvas.width !== W || canvas.height !== H) { canvas.width = W; canvas.height = H; }
      return true;
    }

    function rechnen(dt) {
      zeit += dt;
      /* Kopf folgt mit leichter Federung */
      kopf.vx += ((ziel.x - kopf.x) * 60 - kopf.vx * 12) * dt; kopf.vy += ((ziel.y - kopf.y) * 60 - kopf.vy * 12) * dt;
      kopf.x += kopf.vx * dt; kopf.y += kopf.vy * dt;
      froh += (frohSoll - froh) * Math.min(1, dt * 12);
      blinkT -= dt;
      if (blinkT < 0) blinkT = 2.4 + Math.random() * 3.4;
      blink = blinkT < 0.16 ? Math.abs(blinkT - 0.08) / 0.08 : 1;
      if (geste) { gesteT += dt; if (gesteT > geste.dauer) { geste = null; frohSoll = dauerFroh ? 1 : 0; } }
    }
    var dauerFroh = false;

    function zeichnen() {
      if (tot || !groesse()) return;
      var atem = Math.sin(zeit * 1.9), hop = 0, sq = 1 + atem * 0.010, nick = 0, roll = Math.sin(zeit * 0.8) * 0.025, n = 0;
      var hl = [-0.50, -0.50 + atem * 0.012, 0.07], hr = [0.50, -0.50 + atem * 0.012, 0.07];
      if (geste) {
        var p = gesteT / geste.dauer, ein = weich(p * 6) * weich((1 - p) * 6);
        if (geste.name === "winken") {
          var w = Math.sin(gesteT * 11) * 0.075;
          hr = [0.50 + (0.15 + w) * ein, -0.50 + 0.52 * ein, 0.07 + 0.20 * ein]; roll -= 0.09 * ein;
        } else if (geste.name === "huepfen") {
          var q = (p * 2) % 1, stark = p < 0.5 ? 1 : 0.6, luft = weich((q - 0.16) / 0.12) * weich((1 - q) / 0.10);
          hop = Math.max(0, Math.sin(Math.PI * Math.max(0, Math.min(1, (q - 0.18) / 0.72)))) * 0.18 * stark;
          sq += q < 0.18 ? -0.13 * Math.sin(Math.PI * q / 0.18) * stark : q > 0.90 ? -0.10 * Math.sin(Math.PI * (q - 0.90) / 0.10) * stark : 0.03 * luft;
          hl = [-0.50 - 0.09 * luft, -0.50 + 0.36 * luft, 0.10]; hr = [0.50 + 0.09 * luft, -0.50 + 0.36 * luft, 0.10];
        } else if (geste.name === "nicken") {
          nick = Math.sin(p * Math.PI * 4) * 0.14 * (1 - p);
        } else if (geste.name === "suchen") {
          n = ein; roll += 0.15 * ein; hr = [0.50 - 0.13 * ein, -0.50 + 0.28 * ein, 0.07 + 0.38 * ein];
        }
      }
      neugier = n;
      gl.viewport(0, 0, canvas.width, canvas.height);
      gl.uniform2f(U.uRes, canvas.width, canvas.height);
      gl.uniform1f(U.uTime, zeit); gl.uniform1f(U.uHell, hell ? 1 : 0); gl.uniform1f(U.uBoden, boden ? 1 : 0);
      gl.uniform1f(U.uBlink, Math.max(0.06, blink)); gl.uniform1f(U.uFroh, froh); gl.uniform1f(U.uHop, hop); gl.uniform1f(U.uSquash, sq); gl.uniform1f(U.uNeugier, neugier);
      gl.uniform2f(U.uAuge, kopf.x * 0.055, kopf.y * 0.045);
      gl.uniformMatrix3fv(U.uKopf, false, mat3(kopf.x * 0.42, -kopf.y * 0.26 + nick, roll));
      gl.uniformMatrix3fv(U.uRing, false, mat3(0, 0.24, -0.24 + Math.sin(zeit * 0.6) * 0.03));
      gl.uniform3fv(U.uHandL, hl); gl.uniform3fv(U.uHandR, hr);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    }

    function lauf(now) {
      raf = requestAnimationFrame(lauf);
      var dt = (now - last) / 1000;
      if (dt < 0.015) return;               /* höchstens 60 Bilder je Sekunde */
      last = now;
      /* Auf langsamen Geräten stufenweise gröber zeichnen statt zu ruckeln */
      if (dt < 0.25) { langsam = langsam * 0.94 + (dt > 0.034 ? 1 : 0) * 0.06; if (langsam > 0.7 && guete > 0.5) { guete *= 0.8; langsam = 0; } }
      rechnen(Math.min(dt, 0.05)); zeichnen();
    }

    canvas.addEventListener("webglcontextlost", function (e) { e.preventDefault(); tot = true; });
    canvas.addEventListener("webglcontextrestored", function () { tot = !bauen(); });

    var DAUER = { winken: 2.1, huepfen: 1.5, nicken: 0.9, suchen: 2.0 };
    return {
      blick: function (x, y) { ziel.x = Math.max(-1, Math.min(1, x)); ziel.y = Math.max(-1, Math.min(1, y)); },
      geste: function (name) { if (!DAUER[name]) return; geste = { name: name, dauer: DAUER[name] }; gesteT = 0; if (name === "winken" || name === "huepfen") frohSoll = 1; },
      froh: function (an) { dauerFroh = !!an; frohSoll = an ? 1 : 0; },
      modus: function (m) { if ("hell" in m) hell = !!m.hell; if ("boden" in m) boden = !!m.boden; if (!raf) zeichnen(); },
      start: function () { if (!raf) { last = performance.now(); raf = requestAnimationFrame(lauf); } },
      stop: function () { if (raf) { cancelAnimationFrame(raf); raf = 0; } },
      bild: function (o) { o = o || {}; if (o.zeit != null) zeit = o.zeit; if (o.geste) { geste = { name: o.geste, dauer: DAUER[o.geste] }; gesteT = o.bei || 0; } else if (o.geste === null) geste = null; if (o.froh != null) froh = o.froh; if (o.blick) { kopf.x = o.blick[0]; kopf.y = o.blick[1]; } blink = 1; zeichnen(); }
    };
  }

  window.OrbiFigur = { erstellen: erstellen };
})();
