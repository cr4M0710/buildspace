/* szene.js – gemeinsamer 3D-Look für alle Three.js-Spiele und -Tools auf buildspace.
   Macht aus Szenen, die aus einzelnen Körpern zusammengesetzt sind, ein stimmiges Bild:
   Umgebungslicht (Reflexionen), Filmlook-Farben (ACES), weiche Schatten, die der Figur folgen,
   matte PBR-Materialien, Himmelsverlauf passend zum Nebel, Bodenverdunkelung an Kanten und
   eine leichte Vignette. Läuft mit Three.js ab r128 (cdnjs), ohne weitere Bibliotheken.

   Einbinden (nach three.min.js):   <script src="szene.js"></script>
   Nach dem Aufbau der Welt:
     const look = BuildspaceSzene.aufwerten(renderer, scene, {
       sonne: sunLight,            // vorhandenes DirectionalLight (sonst wird eins angelegt)
       himmel: [0x7fb8ec, 0xcfeaff], // oben, Horizont (Horizont = Nebelfarbe)
       boden: meshes,              // optional: statische Meshes, die unten an Kanten dunkler werden
       canvas: renderer.domElement // optional: Vignette darüberlegen
     });
   Pro Bild vor renderer.render():   look.update(fokusPosition)   // Schatten folgen der Figur
   Formen mit runden Kanten:  BuildspaceSzene.rundbox(w,h,d,r)  ·  BuildspaceSzene.kapsel(r,h)
   Qualität: wird bei ruckelnder Darstellung automatisch reduziert (erst Schattenauflösung, dann Schatten aus).
*/
(function(){
  'use strict';
  if (!window.THREE){ console.warn('szene.js: THREE fehlt – zuerst three.min.js laden.'); return; }
  var T = window.THREE;
  var neu = !('sRGBEncoding' in T) || ('ColorManagement' in T);       // r152+: Farbräume laufen automatisch
  var REDUZIERT = window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches;

  function lin(c){ return neu ? c : c.convertSRGBToLinear(); }
  function texSRGB(t){ if (!t) return; if ('colorSpace' in t) t.colorSpace = 'srgb'; else t.encoding = T.sRGBEncoding; t.needsUpdate = true; }
  function farbe(hex){ return new T.Color(hex); }

  /* ---------- Himmel: Verlauf als Hintergrund + Umgebung für Reflexionen ---------- */
  function himmelTextur(oben, horizont){
    var cv = document.createElement('canvas'); cv.width = 4; cv.height = 256;
    var g = cv.getContext('2d'), gr = g.createLinearGradient(0, 0, 0, 256);
    gr.addColorStop(0, '#' + farbe(oben).getHexString());
    gr.addColorStop(0.62, '#' + farbe(horizont).getHexString());
    gr.addColorStop(1, '#' + farbe(horizont).getHexString());
    g.fillStyle = gr; g.fillRect(0, 0, 4, 256);
    var t = new T.CanvasTexture(cv); texSRGB(t); return t;
  }
  function umgebung(renderer, oben, horizont, grund){
    // kleine Ersatz-Szene: Himmelskuppel mit Verlauf, warme Sonnenscheibe, zwei weiche Lichtflächen
    var s = new T.Scene(), geo = new T.SphereGeometry(10, 32, 16), pos = geo.attributes.position, col = [];
    var cO = lin(farbe(oben)), cH = lin(farbe(horizont)), cG = lin(farbe(grund)), c = new T.Color();
    for (var i = 0; i < pos.count; i++){
      var y = pos.getY(i) / 10;
      if (y >= 0) c.copy(cH).lerp(cO, Math.pow(y, 0.6)); else c.copy(cH).lerp(cG, Math.min(1, -y * 3));
      col.push(c.r, c.g, c.b);
    }
    geo.setAttribute('color', new T.Float32BufferAttribute(col, 3));
    s.add(new T.Mesh(geo, new T.MeshBasicMaterial({ vertexColors: true, side: T.BackSide })));
    function flaeche(w, h, x, y, z, k, warm){
      var m = new T.Mesh(new T.PlaneGeometry(w, h), new T.MeshBasicMaterial({ color: lin(farbe(warm || 0xffffff)).multiplyScalar(k), side: T.DoubleSide }));
      m.position.set(x, y, z); m.lookAt(0, 0, 0); s.add(m);
    }
    flaeche(2.2, 2.2, -4, 7.5, 3, 9, 0xfff0d6);   // Sonne
    flaeche(7, 3, 6, 4, -5, 1.6);                  // Himmelslicht
    flaeche(6, 2.5, -6, 2.5, -6, 1.1);
    var pm = new T.PMREMGenerator(renderer), rt = pm.fromScene(s, 0.035);
    pm.dispose(); geo.dispose();
    return rt.texture;
  }

  /* ---------- Materialien: Lambert/Phong → matte PBR-Materialien ---------- */
  var erledigt = new WeakSet(), ersatz = new Map();
  function standard(m, o){
    if (ersatz.has(m.uuid)) return ersatz.get(m.uuid);
    var n = new T.MeshStandardMaterial({
      color: lin(m.color.clone()), map: m.map || null, transparent: m.transparent, opacity: m.opacity,
      side: m.side, vertexColors: m.vertexColors, flatShading: !!m.flatShading,
      roughness: o.rauheit, metalness: 0, envMapIntensity: o.glanz
    });
    if (m.emissive) n.emissive = lin(m.emissive.clone());
    if (m.emissiveIntensity != null) n.emissiveIntensity = m.emissiveIntensity;
    if (n.map) texSRGB(n.map);
    n.name = m.name; ersatz.set(m.uuid, n); erledigt.add(n);
    return n;
  }
  function material(m, o){
    if (!m || erledigt.has(m)) return m;
    if (m.isMeshLambertMaterial || m.isMeshPhongMaterial) return standard(m, o);
    if (m.isMeshStandardMaterial){ if (m.envMapIntensity === 1) m.envMapIntensity = o.glanz; if (!neu){ m.color && lin(m.color); m.emissive && lin(m.emissive); } if (m.map) texSRGB(m.map); }
    else if (m.isMeshBasicMaterial || m.isSpriteMaterial || m.isPointsMaterial || m.isLineBasicMaterial){
      // Beschriftungen, Effekte, Fake-Schatten: Farben unverändert lassen (kein Filmlook)
      m.toneMapped = false; if (!neu && m.color) lin(m.color); if (m.map) texSRGB(m.map);
    }
    erledigt.add(m); m.needsUpdate = true; return m;
  }
  function durchgehen(scene, o){
    scene.traverse(function(ob){
      if (ob.isSprite){ ob.material = material(ob.material, o); return; }
      if (!ob.isMesh && !ob.isPoints && !ob.isLine) return;
      if (Array.isArray(ob.material)) ob.material = ob.material.map(function(m){ return material(m, o); });
      else ob.material = material(ob.material, o);
      if (ob.userData.schatten === false || !ob.isMesh) return;
      var mt = ob.material, basis = mt && (mt.isMeshBasicMaterial || (mt.transparent && mt.opacity < 0.6));
      ob.castShadow = !basis; ob.receiveShadow = !basis;
    });
  }

  /* ---------- Bodenverdunkelung: Seitenflächen werden zum Boden hin dunkler (wie Ambient Occlusion) ---------- */
  function bodenAO(meshes, o){
    var v = new T.Vector3(), nrm = new T.Vector3(), nm = new T.Matrix3();
    (meshes || []).forEach(function(mesh){
      var g = mesh.geometry; if (!g || !g.attributes.position || !g.attributes.normal || g.attributes.color || g.userData.bsAO) return;
      mesh.updateMatrixWorld(true); nm.getNormalMatrix(mesh.matrixWorld);
      var P = g.attributes.position, N = g.attributes.normal, C = new Float32Array(P.count * 3);
      for (var i = 0; i < P.count; i++){
        v.fromBufferAttribute(P, i).applyMatrix4(mesh.matrixWorld);
        nrm.fromBufferAttribute(N, i).applyMatrix3(nm).normalize();
        var h = Math.min(1, Math.max(0, (v.y - o.bodenHoehe) / o.aoHoehe)); h = h * h * (3 - 2 * h);
        var seite = 1 - Math.max(0, nrm.y);                  // nach oben zeigende Flächen bleiben hell
        var k = 1 - seite * (1 - h) * o.aoStaerke;
        if (nrm.y < -0.5) k *= 0.82;                         // Unterseiten
        if (o.rauschen && nrm.y > 0.7){                      // große Flächen leicht lebendig statt einfarbig
          var r = Math.sin(v.x * 0.37 + Math.sin(v.z * 0.23) * 2.1) * Math.cos(v.z * 0.31 - v.x * 0.11);
          k *= 1 + r * o.rauschen;
        }
        C[i*3] = C[i*3+1] = C[i*3+2] = k;
      }
      g.setAttribute('color', new T.BufferAttribute(C, 3)); g.userData.bsAO = true;
      // eigenes Material, damit andere Meshes mit derselben Farbe (ohne Farbwerte) nicht schwarz werden
      var mt = mesh.material; if (mt && !Array.isArray(mt)){ mt = mesh.material = mt.clone(); mt.vertexColors = true; mt.needsUpdate = true; }
    });
  }

  /* ---------- Vignette (reines CSS, kostet keine Leistung) ---------- */
  function vignette(canvas){
    if (!canvas || !canvas.parentNode || canvas.nextElementSibling && canvas.nextElementSibling.classList.contains('bs-szene-vignette')) return;
    var cs = getComputedStyle(canvas), d = document.createElement('div');
    d.className = 'bs-szene-vignette'; d.setAttribute('aria-hidden', 'true');
    d.style.cssText = 'position:' + (cs.position === 'fixed' ? 'fixed' : 'absolute') + ';left:' + canvas.offsetLeft + 'px;top:' + canvas.offsetTop + 'px;width:' + (cs.position === 'fixed' ? '100%' : canvas.clientWidth + 'px') + ';height:' + (cs.position === 'fixed' ? '100%' : canvas.clientHeight + 'px') +
      ';pointer-events:none;z-index:' + (cs.zIndex === 'auto' ? 0 : cs.zIndex) + ';background:radial-gradient(120% 95% at 50% 42%,transparent 58%,rgba(10,25,45,.22) 100%)';
    canvas.parentNode.insertBefore(d, canvas.nextSibling);
  }

  /* ---------- Hauptfunktion ---------- */
  function aufwerten(renderer, scene, opt){
    opt = opt || {};
    var o = {
      himmel: opt.himmel || [0x86bdf0, (scene.fog && scene.fog.color) ? scene.fog.color.getHex() : 0xd6ecff],
      grund: opt.grund != null ? opt.grund : 0x7a9a6a,
      belichtung: opt.belichtung != null ? opt.belichtung : 0.62,
      rauheit: opt.rauheit != null ? opt.rauheit : 0.82,
      glanz: opt.glanz != null ? opt.glanz : 0.42,
      schattenRadius: opt.schattenRadius || 34,
      bodenHoehe: opt.bodenHoehe || 0, aoHoehe: opt.aoHoehe || 1.6, aoStaerke: opt.aoStaerke != null ? opt.aoStaerke : 0.45, rauschen: opt.rauschen != null ? opt.rauschen : 0.06
    };
    var mobil = /iPad|iPhone|Android/.test(navigator.userAgent) || (navigator.maxTouchPoints > 1 && /Mac/.test(navigator.platform));

    // Farbausgabe + Filmlook
    if ('outputColorSpace' in renderer) renderer.outputColorSpace = 'srgb'; else renderer.outputEncoding = T.sRGBEncoding;
    renderer.toneMapping = T.ACESFilmicToneMapping; renderer.toneMappingExposure = o.belichtung;
    if ('physicallyCorrectLights' in renderer) renderer.physicallyCorrectLights = false;

    // Himmel + Nebel in denselben Farben
    scene.background = himmelTextur(o.himmel[0], o.himmel[1]);
    if (scene.fog) scene.fog.color.setHex(o.himmel[1]);
    scene.environment = umgebung(renderer, o.himmel[0], o.himmel[1], o.grund);

    // Licht: Umgebung übernimmt das Grundlicht, die Sonne setzt Akzente und Schatten
    var sonne = opt.sonne;
    scene.traverse(function(l){
      if (l.isHemisphereLight){ l.intensity *= 0.3; }
      if (l.isAmbientLight){ l.intensity *= 0.35; }
      if (!sonne && l.isDirectionalLight) sonne = l;
    });
    if (!sonne){ sonne = new T.DirectionalLight(0xffffff, 1); sonne.position.set(-30, 60, 25); scene.add(sonne); }
    sonne.color.setHex(opt.sonnenFarbe || 0xffe6c2);
    sonne.intensity = opt.sonnenKraft || 1.1;
    var richtung = sonne.position.clone().sub(sonne.target.position).normalize();
    if (!sonne.target.parent) scene.add(sonne.target);

    renderer.shadowMap.enabled = opt.schatten !== false;
    renderer.shadowMap.type = T.PCFSoftShadowMap;
    sonne.castShadow = opt.schatten !== false;
    var sm = sonne.shadow, R = o.schattenRadius, groesse = mobil ? 1024 : 2048;
    sm.mapSize.set(groesse, groesse); sm.radius = 3;
    sm.camera.left = -R; sm.camera.right = R; sm.camera.top = R; sm.camera.bottom = -R;
    sm.camera.near = 1; sm.camera.far = 220; sm.bias = -0.0004; if ('normalBias' in sm) sm.normalBias = 0.04;
    sm.camera.updateProjectionMatrix();

    bodenAO(opt.boden, o);
    durchgehen(scene, o);
    vignette(opt.canvas || renderer.domElement);

    // Laufzeit: Schatten folgen dem Fokus, neue Objekte bekommen automatisch den Look, Qualität passt sich an
    var fokus = new T.Vector3(), zaehler = 0, anzahl = -1, zeit = 0, bilder = 0, stufe = 0, letzte = performance.now();
    function zaehle(){ var n = 0; scene.traverse(function(){ n++; }); return n; }
    var api = {
      sonne: sonne,
      update: function(ziel){
        if (ziel) fokus.copy(ziel.position || ziel);
        if (sonne.castShadow){
          var texel = (2 * R) / sm.mapSize.x;                 // auf Schatten-Pixel einrasten → kein Flimmern beim Laufen
          var fx = Math.round(fokus.x / texel) * texel, fz = Math.round(fokus.z / texel) * texel;
          sonne.target.position.set(fx, 0, fz);
          sonne.position.set(fx, 0, fz).addScaledVector(richtung, 90);
          sonne.target.updateMatrixWorld();
        }
        if (++zaehler % 60 === 0){ var n = zaehle(); if (n !== anzahl){ anzahl = n; durchgehen(scene, o); } }
        var jetzt = performance.now(), dt = (jetzt - letzte) / 1000; letzte = jetzt;
        if (dt < 0.5 && !document.hidden){ zeit += dt; bilder++; }
        if (zeit > 4){ var fps = bilder / zeit; zeit = 0; bilder = 0;
          if (fps < 30 && renderer.getPixelRatio() <= 1.01 && stufe < 2){ api.leichter(); }
        }
      },
      leichter: function(){
        stufe++;
        if (stufe === 1 && sm.mapSize.x > 1024){ sm.mapSize.set(1024, 1024); if (sm.map){ sm.map.dispose(); sm.map = null; } }
        else { sonne.castShadow = false; renderer.shadowMap.enabled = false; stufe = 2; durchgehen(scene, o); }
      },
      verfeinern: function(obj){ durchgehen(obj || scene, o); },
      material: function(m){ return material(m, o); }
    };
    return api;
  }

  /* ---------- Formen mit runden Kanten (statt harter Kisten) ---------- */
  function rundbox(w, h, d, r, seg){
    r = Math.min(r == null ? 0.08 : r, w/2 - 1e-4, h/2 - 1e-4, d/2 - 1e-4); seg = seg || 3;
    var g = new T.BoxGeometry(1, 1, 1, seg * 2 + 1, seg * 2 + 1, seg * 2 + 1), p = g.attributes.position, v = new T.Vector3(), inn = new T.Vector3();
    var hx = w/2 - r, hy = h/2 - r, hz = d/2 - r;
    for (var i = 0; i < p.count; i++){
      v.fromBufferAttribute(p, i); v.set(v.x * w, v.y * h, v.z * d);
      inn.set(Math.max(-hx, Math.min(hx, v.x)), Math.max(-hy, Math.min(hy, v.y)), Math.max(-hz, Math.min(hz, v.z)));
      var dlt = v.clone().sub(inn); if (dlt.lengthSq() > 0) dlt.setLength(r);
      p.setXYZ(i, inn.x + dlt.x, inn.y + dlt.y, inn.z + dlt.z);
    }
    g.computeVertexNormals(); return g;
  }
  function kapsel(r, h, seg){
    seg = seg || 12; var pts = [], half = Math.max(0, h/2 - r), n = 6;
    for (var i = 0; i <= n; i++){ var a = -Math.PI/2 + (i/n) * Math.PI/2; pts.push(new T.Vector2(Math.cos(a) * r, Math.sin(a) * r - half)); }
    for (i = 0; i <= n; i++){ a = (i/n) * Math.PI/2; pts.push(new T.Vector2(Math.cos(a) * r, Math.sin(a) * r + half)); }
    pts[0].x = 0.0001; pts[pts.length - 1].x = 0.0001;
    return new T.LatheGeometry(pts, seg);
  }

  window.BuildspaceSzene = { aufwerten: aufwerten, rundbox: rundbox, kapsel: kapsel, version: 1 };
})();
