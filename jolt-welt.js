/* jolt-welt.js – lose Teile mit echter Physik (Jolt, assets/jolt/) für die 3D-Spiele auf buildspace.
   Kennt kein Three.js: Das Spiel zeichnet selbst und liest nur Lage (t.x, t.y, t.z) und Drehung (t.q) ab.

   BuildspaceJolt.welt({ g: 9.81, hoehe: (x, z) => y, koerper: (x0, z0, x1, z1) => [ … ], kachel: 8, raster: 1, auf: (t, wucht) => {} })
     .then(w => …).catch(() => …ohne Jolt weiter…)
   hoehe    Bodenhöhe; der Boden entsteht nur dort, wo sich etwas bewegt (kachelweise). undefined = kein Boden
   koerper  feste Körper im Bereich: { x, y, z, hx, hy, hz, rot } Kasten (Mitte, halbe Maße, Drehung um y) oder { x, z, r, y0, y1 } Säule
   w.teil({ kasten: [hx, hy, hz] } | { rolle: [r, halbeHöhe] } | { kugel: r }, { x, y, z, q, v, w, m, mu, e, schlaf, ld, ad })
     → t mit x, y, z, q, tempo, wach; t.weg(), t.setze({…}), t.schub(vx, vy, vz)
   w.schieber('name', { x, y, z, r, h })              Figur (Kapsel, y = Füße), jedes Bild neu melden
   w.schieber('name', { x, y, z, kasten, rot | q })   Fahrzeug (Mitte)
   w.knall(x, y, z, radius, tempo)                    Explosion
   w.schuss(ox, oy, oz, dx, dy, dz, weite, tempo)     Treffer schubst das erste Teil auf dem Strahl
   w.schritt(dt)                                      einmal je Bild
   w.leer()                                           alles weg (neue Karte)                                              */
(function () {
  'use strict';
  const ORT = (document.currentScript && document.currentScript.src || 'jolt-welt.js').replace(/[^/]*$/, '');
  let kern = null;
  const laden = () => kern || (kern = import(ORT + 'assets/jolt/jolt-physics.wasm-compat.js').then(m => m.default()).catch(e => { kern = null; throw e; }));

  class Welt {
    constructor(J, o) {
      this.J = J; this.o = Object.assign({ g: 9.81, kachel: 8, raster: 1, max: 400 }, o); this.teile = new Set(); this.kacheln = new Map(); this.sch = new Map(); this.formen = new Map(); this.rest = 0; this.t = 0;
      const S = new J.JoltSettings(), of = new J.ObjectLayerPairFilterTable(3); // 0 fest, 1 Teil, 2 Schieber
      for (const [a, b] of [[0, 1], [1, 1], [1, 2]]) of.EnableCollision(a, b);
      const bp = new J.BroadPhaseLayerInterfaceTable(3, 2), b0 = new J.BroadPhaseLayer(0), b1 = new J.BroadPhaseLayer(1); bp.MapObjectToBroadPhaseLayer(0, b0); bp.MapObjectToBroadPhaseLayer(1, b1); bp.MapObjectToBroadPhaseLayer(2, b1);
      S.mMaxBodies = 4000; S.mMaxBodyPairs = 8192; S.mMaxContactConstraints = 4096; S.mMaxWorkerThreads = 0; S.mObjectLayerPairFilter = of; S.mBroadPhaseLayerInterface = bp; S.mObjectVsBroadPhaseLayerFilter = new J.ObjectVsBroadPhaseLayerFilterTable(bp, 2, of, 3);
      this.sys = new J.JoltInterface(S); J.destroy(S); this.bi = this.sys.GetPhysicsSystem().GetBodyInterface();
      this.v = new J.Vec3(0, -this.o.g, 0); this.u = new J.Vec3(0, 0, 0); this.p = new J.RVec3(0, 0, 0); this.q = new J.Quat(0, 0, 0, 1); this.sys.GetPhysicsSystem().SetGravity(this.v);
    }
    form(set) { const r = set.Create(); if (r.HasError()) throw new Error(r.GetError().c_str()); const s = r.Get(); s.AddRef(); this.J.destroy(set); return s; }
    fest(schluessel, bau) { let s = this.formen.get(schluessel); if (!s) this.formen.set(schluessel, s = this.form(bau())); return s; }
    kastenForm(a, b, c) { const J = this.J; return this.fest('k' + a.toFixed(3) + ',' + b.toFixed(3) + ',' + c.toFixed(3), () => { const v = new J.Vec3(a, b, c), s = new J.BoxShapeSettings(v, Math.min(0.05, a * 0.2, b * 0.2, c * 0.2)); J.destroy(v); return s; }); }
    rolleForm(r, h) { const J = this.J; return this.fest('r' + r.toFixed(3) + ',' + h.toFixed(3), () => new J.CylinderShapeSettings(h, r, Math.min(0.05, r * 0.2, h * 0.2))); }
    formVon(f) { const J = this.J; return f.kasten ? this.kastenForm(...f.kasten) : f.rolle ? this.rolleForm(...f.rolle) : this.fest('o' + f.kugel, () => new J.SphereShapeSettings(f.kugel)); }
    koerper(s, art, schicht, x, y, z, q, o) {
      const J = this.J; this.p.Set(x, y, z); this.q.Set(q[0], q[1], q[2], q[3]); const c = new J.BodyCreationSettings(s, this.p, this.q, art, schicht);
      c.mFriction = o.mu == null ? 0.6 : o.mu; c.mRestitution = o.e == null ? 0.15 : o.e;
      if (schicht === 1) { c.mOverrideMassProperties = J.EOverrideMassProperties_CalculateInertia; c.mMassPropertiesOverride.mMass = o.m || 1; c.mMotionQuality = J.EMotionQuality_LinearCast; c.mLinearDamping = o.ld == null ? 0.08 : o.ld; c.mAngularDamping = o.ad == null ? 0.25 : o.ad; c.mMaxLinearVelocity = 60; c.mMaxAngularVelocity = 30; }
      const b = this.bi.CreateBody(c); this.bi.AddBody(b.GetID(), schicht === 0 || o.schlaf ? J.EActivation_DontActivate : J.EActivation_Activate); J.destroy(c); return b;
    }
    loesche(b) { const id = b.GetID(); this.bi.RemoveBody(id); this.bi.DestroyBody(id); }

    teil(f, o) {
      const w = this, q = o.q || [0, 0, 0, 1], b = this.koerper(this.formVon(f), this.J.EMotionType_Dynamic, 1, o.x, o.y, o.z, q, o), id = b.GetID();
      const t = { x: o.x, y: o.y, z: o.z, q: q.slice(), tempo: 0, wach: !o.schlaf, b, id, gr: f.kasten ? Math.max(...f.kasten) : f.rolle ? Math.max(...f.rolle) : f.kugel, daten: o.daten,
        weg() { if (!t.b) return; w.loesche(t.b); t.b = null; w.teile.delete(t); },
        setze(n) { const r = n.q || t.q; w.p.Set(n.x, n.y, n.z); w.q.Set(r[0], r[1], r[2], r[3]); const v = n.v || [0, 0, 0], d = n.w || [0, 0, 0]; w.v.Set(v[0], v[1], v[2]); w.u.Set(d[0], d[1], d[2]); w.bi.SetPositionRotationAndVelocity(id, w.p, w.q, w.v, w.u); if (n.schlaf) w.bi.DeactivateBody(id); else w.bi.ActivateBody(id); t.x = n.x; t.y = n.y; t.z = n.z; t.q = r.slice(); t.wach = !n.schlaf; t.tempo = 0; },
        schub(a, c, d) { w.bi.ActivateBody(id); const v = t.b.GetLinearVelocity(); w.v.Set(v.GetX() + a, v.GetY() + c, v.GetZ() + d); t.b.SetLinearVelocityClamped(w.v); w.u.Set((Math.random() - 0.5) * 8, (Math.random() - 0.5) * 6, (Math.random() - 0.5) * 8); t.b.SetAngularVelocityClamped(w.u); t.wach = true; } };
      if (o.v || o.w) { const v = o.v || [0, 0, 0], d = o.w || [0, 0, 0]; this.v.Set(v[0], v[1], v[2]); b.SetLinearVelocityClamped(this.v); this.v.Set(d[0], d[1], d[2]); b.SetAngularVelocityClamped(this.v); t.tempo = Math.hypot(...v); }
      this.teile.add(t); return t;
    }

    schieber(name, o) {
      let s = this.sch.get(name); const kas = o.kasten, y = kas ? o.y : o.y + o.h / 2, a = o.rot || 0, q = o.q || [0, Math.sin(a / 2), 0, Math.cos(a / 2)];
      if (!s) { const f = kas ? this.kastenForm(...kas) : this.fest('c' + o.r + ',' + o.h, () => new this.J.CapsuleShapeSettings(Math.max(0.02, o.h / 2 - o.r), o.r)); this.sch.set(name, s = { b: this.koerper(f, this.J.EMotionType_Kinematic, 2, o.x, y, o.z, q, { mu: 0.4, e: 0.1 }), x: o.x, y, z: o.z }); }
      s.n = { x: o.x, y, z: o.z, q }; s.zeit = this.t; s.r = kas ? Math.max(kas[0], kas[2]) : o.r;
    }

    knall(x, y, z, r, k) { for (const t of this.teile) { const dx = t.x - x, dy = t.y - y, dz = t.z - z, d = Math.hypot(dx, dy, dz); if (d > r) continue; const f = k * (1 - d / r), l = Math.max(d, 0.3); t.schub(dx / l * f, dy / l * f * 0.6 + f * 0.55, dz / l * f); } }
    schuss(ox, oy, oz, dx, dy, dz, weite, k) { let best = null, bt = weite; for (const t of this.teile) { const x = t.x - ox, y = t.y - oy, z = t.z - oz, s = x * dx + y * dy + z * dz; if (s < 0 || s > bt) continue; const a = x - dx * s, b = y - dy * s, c = z - dz * s; if (a * a + b * b + c * c < t.gr * t.gr) { bt = s; best = t; } } if (best) best.schub(dx * k, dy * k + k * 0.25, dz * k); return best; }

    /* ---- Boden und feste Körper: nur dort, wo sich etwas bewegt ---- */
    brauche(x, z, r) { const K = this.o.kachel; for (let i = Math.floor((x - r) / K); i <= Math.floor((x + r) / K); i++) for (let j = Math.floor((z - r) / K); j <= Math.floor((z + r) / K); j++) { const k = i + '|' + j, a = this.kacheln.get(k); if (a) a.zeit = this.t; else this.kacheln.set(k, this.baue(i, j)); } }
    baue(i, j) {
      const J = this.J, K = this.o.kachel, R = this.o.raster, n = Math.round(K / R), x0 = i * K, z0 = j * K, l = [], E = [0, 0, 0, 1], S = J.EMotionType_Static;
      if (this.o.hoehe) {
        const vl = new J.VertexList(), il = new J.IndexedTriangleList(), f = new J.Float3(0, 0, 0), t = new J.IndexedTriangle(), ml = new J.PhysicsMaterialList(), H = []; let c = 0;
        for (let b = 0; b <= n; b++) for (let a = 0; a <= n; a++) { const x = x0 + a * R, z = z0 + b * R, y = this.o.hoehe(x, z); H.push(y); f.x = x; f.y = y === undefined ? 0 : y; f.z = z; vl.push_back(f); }
        const tri = (a, b, d) => { if (H[a] === undefined || H[b] === undefined || H[d] === undefined) return; t.set_mIdx(0, a); t.set_mIdx(1, b); t.set_mIdx(2, d); il.push_back(t); c++; };
        for (let b = 0; b < n; b++) for (let a = 0; a < n; a++) { const k = b * (n + 1) + a; tri(k, k + n + 1, k + 1); tri(k + 1, k + n + 1, k + n + 2); }
        if (c) { const s = this.form(new J.MeshShapeSettings(vl, il, ml)); l.push(this.koerper(s, S, 0, 0, 0, 0, E, { mu: 0.7, e: 0.1 })); s.Release(); }
        [vl, il, f, t, ml].forEach(q => J.destroy(q));
      }
      if (this.o.koerper) for (const q of this.o.koerper(x0, z0, x0 + K, z0 + K)) {
        if (q.r) { const h = Math.max(0.05, (q.y1 - q.y0) / 2); l.push(this.koerper(this.rolleForm(q.r, h), S, 0, q.x, q.y0 + h, q.z, E, {})); }
        else if (q.hx > 0.01 && q.hy > 0.01 && q.hz > 0.01) l.push(this.koerper(this.kastenForm(q.hx, q.hy, q.hz), S, 0, q.x, q.y, q.z, [0, Math.sin((q.rot || 0) / 2), 0, Math.cos((q.rot || 0) / 2)], {}));
      }
      return { l, zeit: this.t };
    }
    neuBauen() { for (const a of this.kacheln.values()) a.l.forEach(b => this.loesche(b)); this.kacheln.clear(); }
    leer() { for (const t of [...this.teile]) t.weg(); for (const s of this.sch.values()) this.loesche(s.b); this.sch.clear(); this.neuBauen(); }

    schritt(dt) {
      this.rest = Math.min(this.rest + dt, 0.05); const h = 1 / 60; let n = 0; if (this.rest < h) return 0;
      while (this.rest >= h) { this.rest -= h; n++; } this.t += n * h;
      for (const [k, s] of this.sch) { if (this.t - s.zeit > 0.3) { this.loesche(s.b); this.sch.delete(k); continue; } const o = s.n; this.p.Set(o.x, o.y, o.z); this.q.Set(o.q[0], o.q[1], o.q[2], o.q[3]); if (Math.hypot(o.x - s.x, o.y - s.y, o.z - s.z) > 5) this.bi.SetPositionAndRotation(s.b.GetID(), this.p, this.q, this.J.EActivation_Activate); else this.bi.MoveKinematic(s.b.GetID(), this.p, this.q, n * h); s.x = o.x; s.y = o.y; s.z = o.z; }
      for (const t of this.teile) { let nah = t.wach; if (!nah) for (const s of this.sch.values()) if (Math.abs(s.x - t.x) < s.r + 3 && Math.abs(s.z - t.z) < s.r + 3) { nah = true; break; } if (nah) this.brauche(t.x, t.z, t.gr + 1.2); }
      this.sys.Step(n * h, n);
      for (const t of [...this.teile]) {
        if (!t.b.IsActive()) { t.wach = false; t.tempo = 0; continue; } const p = t.b.GetPosition(); t.x = p.GetX(); t.y = p.GetY(); t.z = p.GetZ(); const q = t.b.GetRotation(); t.q[0] = q.GetX(); t.q[1] = q.GetY(); t.q[2] = q.GetZ(); t.q[3] = q.GetW();
        if (this.o.hoehe && this.nr % 8 === 0) { const y = this.o.hoehe(t.x, t.z); if (t.y < y - 0.5) { t.setze({ x: t.x, y: y + t.gr + 0.05, z: t.z }); continue; } } // eingeklemmt und durchgedrückt: zurück nach oben
        const v = t.b.GetLinearVelocity(), s = Math.hypot(v.GetX(), v.GetY(), v.GetZ()), d = Math.abs(s - t.tempo); t.wach = true; if (d > 1.2 && this.o.auf) this.o.auf(t, d); t.tempo = s;
      }
      if ((this.nr = (this.nr || 0) + 1) % 120 === 0) for (const [k, a] of this.kacheln) if (this.t - a.zeit > 15) { a.l.forEach(b => this.loesche(b)); this.kacheln.delete(k); }
      return n;
    }
  }
  window.BuildspaceJolt = { laden, welt: o => laden().then(J => new Welt(J, o)) };
})();
