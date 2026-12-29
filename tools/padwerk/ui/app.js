"use strict";
const D = window.PadDaten, SYM = window.PadSymbole;
const $ = (s, w = document) => w.querySelector(s), $$ = (s, w = document) => [...w.querySelectorAll(s)];
const esc = (s) => String(s == null ? "" : s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const ic = (n) => `<svg class="ic" viewBox="0 0 24 24" aria-hidden="true">${SYM[n] || SYM["circle-dashed"]}</svg>`;
const PFEIL = { 123: "arrow-left", 124: "arrow-right", 36: "play", 49: "play", 53: "x" };
const icA = (a) => ic((a.k === "tasten" && !(a.m || []).includes("cmd") && PFEIL[a.code]) || (D.AKTIONEN[a.k] || D.AKTIONEN.nichts).ic);
const klon = (x) => JSON.parse(JSON.stringify(x));

/* ---------- Verbindung zur Mac-App ---------- */
const bruecke = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.pad;
const senden = (t, d = {}) => { if (bruecke) bruecke.postMessage({ t, ...d }); else if (window.padProbe) window.padProbe(t, d); };

let C = D.pruefen(null), status = { erlaubt: true, pads: 1, ort: true, login: false, version: "" };
let tab = "belegung", akt = "standard", wahl = "top:0", suche = "", apps = null, kurzbefehle = null, warten = null;
const L = () => C.layouts.find((l) => l.id === akt) || C.layouts[0];

let spaeter;
function sichern(sofort) {
  clearTimeout(spaeter);
  spaeter = setTimeout(() => { C = D.pruefen(C); senden("sichern", { config: C }); }, sofort ? 0 : 220);
}
/** Größere Änderung mit „Rückgängig“ */
function aendern(text, fn) {
  const alt = klon(C), altAkt = akt;
  fn(); C = D.pruefen(C); sichern(true); zeichne();
  toast(text, () => { C = alt; akt = altAkt; sichern(true); zeichne(); });
}
let toastZeit;
function toast(text, zurueck) {
  const t = $("#toast"); clearTimeout(toastZeit);
  t.innerHTML = `<span>${esc(text)}</span>${zurueck ? "<button>Rückgängig</button>" : ""}`;
  t.hidden = false;
  if (zurueck) $("button", t).onclick = () => { t.hidden = true; zurueck(); };
  toastZeit = setTimeout(() => { t.hidden = true; }, zurueck ? 7000 : 3500);
}

window.padwerk = (m) => {
  if (m.t === "config") { C = D.pruefen(m.config); if (!m.config) sichern(true); if (!C.layouts.some((l) => l.id === akt)) akt = C.layouts[0].id; senden("vorschau", { id: akt }); if (!apps) senden("apps"); zeichne(); }
  else if (m.t === "status") { const neu = JSON.stringify(m) !== JSON.stringify(status); const warErlaubt = status.erlaubt; status = m; if (neu) { rahmen(); if (tab === "einstellungen") zeichne(); if ($("#dialog").open && $("#dialog").dataset.art === "start") startDialog(); else if (!m.erlaubt && (warErlaubt || !startGezeigt)) startDialog(); } }
  else if (m.t === "apps") { apps = m.apps; zeichne(); if ($("#dialog").open && $("#dialog").dataset.art === "apps") $("#dialog").neu(); }
  else if (m.t === "kurzbefehle") { kurzbefehle = m.namen; if (warten) zeichneInsp(); }
  else if (m.t === "finger") finger(m);
  else if (m.t === "wert") { const z = $(`.pad [data-z="${m.zone}"]`); if (z && m.fuellung != null) { const u = $(".spur u", z); if (u) u.style[m.zone === "bottom" ? "width" : "height"] = m.fuellung * 100 + "%"; } }
  else if (m.t === "ausgeloest") { const z = $(`.pad [data-z="${m.zone}"]`); if (z) { z.classList.remove("blitz"); void z.offsetWidth; z.classList.add("blitz"); } }
  else if (m.t === "taste" && warten) { const f = warten; warten = null; f({ code: m.code, m: m.m, label: m.name }); }
  else if (m.t === "gewaehlt" && warten) { const f = warten; warten = null; f({ path: m.path, datei: m.name }); }
  else if (m.t === "strich") { if (lehrer) lehrer(m.punkte); }
  else if (m.t === "import") einlesen(m.text);
  else if (m.t === "hinweis" || m.t === "fehler") toast(m.text);
  else if (m.t === "zu") { const d = $("#dialog"); if (d.open && d.dataset.art === "lernen") d.close(); }
};

/* ---------- Rahmen ---------- */
const NAV = [["belegung", "Belegung", "touchpad"], ["vorlagen", "Vorlagen", "layout-dashboard"], ["formen", "Formen", "signature"], ["einstellungen", "Einstellungen", "settings-2"]];
function rahmen() {
  document.documentElement.dataset.look = C.look;
  $("#nav").innerHTML = NAV.map(([id, n, s]) => `<button data-tab="${id}" class="${tab === id ? "on" : ""}" ${tab === id ? 'aria-current="page"' : ""}>${ic(s)}${n}</button>`).join("");
  $("#anSchalter").checked = C.enabled; $("#anText").textContent = C.enabled ? "An" : "Aus";
  $("#themeBtn").innerHTML = ic(C.look === "dunkel" ? "sun" : "moon");
  const w = $("#warnung"); w.hidden = status.erlaubt;
  w.innerHTML = `${ic("shield-alert")}<span>Padwerk braucht noch deine Freigabe, damit es arbeiten kann.</span><button class="knopf klein" id="einrichten">Einrichten</button>`;
}
function zeichne() {
  rahmen();
  const m = $("#inhalt"), oben = m.scrollTop;
  m.innerHTML = { belegung: vBelegung, vorlagen: vVorlagen, formen: vFormen, einstellungen: vEinstellungen }[tab]();
  m.scrollTop = oben;
  if (tab === "belegung") zeichneInsp();
  fuelleRegler();
}
const fuelleRegler = () => $$("input[type=range]").forEach((r) => r.style.setProperty("--p", (r.value - r.min) / (r.max - r.min) * 100 + "%"));
const appBild = (l) => { const a = apps && l.app && apps.find((x) => x.bundle === l.app.bundle); return a && /^data:image\/png;base64,[\w+/=]*$/.test(a.icon || "") ? `<img src="${a.icon}" alt="">` : ""; };

/* ---------- Trackpad-Bild ---------- */
function formBild(s) {
  const p = s.samples[0], xs = p.map((q) => q[0]), ys = p.map((q) => q[1]);
  const x0 = Math.min(...xs), y0 = Math.min(...ys), b = Math.max(...xs) - x0, h = Math.max(...ys) - y0, k = 80 / Math.max(b, h, 0.01);
  const pt = p.map((q) => [10 + (80 - b * k) / 2 + (q[0] - x0) * k, 10 + (80 - h * k) / 2 + (q[1] - y0) * k].map((v) => v.toFixed(1)));
  return `<svg class="formbild" viewBox="0 0 100 100" aria-hidden="true"><path d="M${pt.map((q) => q.join(" ")).join("L")}"/><circle cx="${pt[0][0]}" cy="${pt[0][1]}" r="8"/></svg>`;
}
/** Alle Flächen einer Belegung: [Schlüssel, x, y, Breite, Höhe] in Anteilen */
function flaechen(l, alle) {
  const r = [], y0 = l.top.on ? l.top.h : 0, x0 = l.left.on ? l.left.w : 0, x1 = l.right.on ? 1 - l.right.w : 1, y1 = l.bottom.on ? 1 - l.bottom.w : 1;
  // Ausgeschaltete Bereiche im Editor als schmale gestrichelte Fläche zeigen
  const oy = l.top.on ? y0 : alle ? 0.13 : 0, lx = l.left.on ? x0 : alle ? 0.09 : 0, rx = l.right.on ? x1 : alle ? 0.91 : 1, uy = l.bottom.on ? y1 : alle ? 0.88 : 1;
  if (l.top.on) { const s = l.top.buttons.reduce((a, b) => a + b.w, 0); let x = 0; l.top.buttons.forEach((b, i) => { r.push(["top:" + i, x, 0, b.w / s, oy]); x += b.w / s; }); }
  else if (alle) r.push(["top", 0, 0, 1, oy]);
  if (l.left.on || alle) r.push(["left", 0, oy, lx, 1 - oy]);
  if (l.right.on || alle) r.push(["right", rx, oy, 1 - rx, 1 - oy]);
  if (l.bottom.on || alle) r.push(["bottom", lx, uy, rx - lx, 1 - uy]);
  if (l.middle.mode === "raster") { const c = l.middle.cols, w = (rx - lx) / c, h = (uy - oy) / l.middle.rows; l.middle.cells.forEach((_, i) => r.push(["cell:" + i, lx + (i % c) * w, oy + Math.floor(i / c) * h, w, h])); }
  else r.push(["middle", lx, oy, rx - lx, uy - oy]);
  return r;
}
const lage = (f) => `left:${f[1] * 100}%;top:${f[2] * 100}%;width:${f[3] * 100}%;height:${f[4] * 100}%`;
const teil = (l, z) => { const [a, i] = z.split(":"); return a === "top" && i != null ? l.top.buttons[i] && l.top.buttons[i].act : a === "cell" ? l.middle.cells[i] : null; };
function padBild(l) {
  return flaechen(l, true).map((f) => {
    const z = f[0], a = teil(l, z), rg = ["left", "right", "bottom"].includes(z) ? l[z] : null;
    let innen, kl = "z", titel;
    if (a) { innen = `${icA(a)}<b>${esc(a.n)}</b>`; titel = a.n; if (a.k === "nichts") { kl += " aus"; innen = ic("plus"); titel = "Freie Taste belegen"; } }
    else if (rg && rg.on) { kl += " regler" + (z === "bottom" ? " quer" : ""); titel = "Regler: " + rg.n; innen = `${ic(D.REGLER[rg.f].ic)}<span class="spur"><u></u></span>${z === "bottom" ? `<b>${esc(rg.n)}</b>` : ""}`; }
    else if (z === "middle" && l.middle.mode === "zeichnen") {
      titel = "Formen in der Mitte";
      const fs = C.shapes.filter((s) => l.middle.shapes[s.id] && l.middle.shapes[s.id].k !== "nichts");
      innen = fs.length ? `<span class="formreihe">${fs.slice(0, 8).map((s) => `<span>${formBild(s)}<em>${esc(l.middle.shapes[s.id].n)}</em></span>`).join("")}</span>${fs.length > 8 ? `<b>und ${fs.length - 8} weitere</b>` : ""}` : `${ic("signature")}<b>Noch keine Form belegt</b>`;
    } else { kl += " aus"; titel = { top: "Tasten oben einschalten", left: "Regler links einschalten", right: "Regler rechts einschalten", bottom: "Regler unten einschalten", middle: "Mitte: normales Trackpad" }[z]; innen = z === "middle" ? `${ic("mouse-pointer-2")}<b>Normales Trackpad</b>` : ic("plus"); }
    return `<button class="${kl}${wahl === z ? " on" : ""}" data-z="${z}" style="${lage(f)}" aria-label="${esc(titel)}" title="${esc(titel)}" aria-pressed="${wahl === z}"><i>${innen}</i></button>`;
  }).join("");
}
const miniBild = (l) => `<div class="mini" aria-hidden="true">${flaechen(l, false).map((f) => { const a = teil(l, f[0]), r = l[f[0]]; return `<div style="${lage(f)}"><i>${a ? (a.k === "nichts" ? "" : icA(a)) : f[0] === "middle" ? ic("signature") : ic(D.REGLER[r.f].ic)}</i></div>`; }).join("")}</div>`;
const kappen = () => C.trigger.keys.map((k) => `<span class="kappe">${D.TASTEN[k][0]}${D.TASTEN[k][1] && D.TASTEN[k][1] !== "egal welche" ? " " + D.TASTEN[k][1] : ""}</span>`).join(" + ");

function finger(m) {
  if (tab !== "belegung") return;
  const p = $(".pad"); if (!p) return;
  $$(".punkt", p).forEach((e) => e.remove());
  for (const [x, y] of m.f) { const e = document.createElement("div"); e.className = "punkt"; e.style.left = x * 100 + "%"; e.style.top = y * 100 + "%"; p.append(e); }
  $$(".z", p).forEach((z) => z.classList.toggle("live", z.dataset.z === m.zone && m.zone !== "middle"));
}

/* ---------- Belegung ---------- */
function vBelegung() {
  const l = L(), eintrag = (x) => `<button class="bel ${x.id === l.id ? "on" : ""}" data-bel="${x.id}" ${x.id === l.id ? 'aria-current="true"' : ""}>${appBild(x) || `<span class="kachel">${ic(x.app ? "app-window" : "touchpad")}</span>`}<span>${esc(x.name)}</span></button>`;
  const mit = C.layouts.filter((x) => x.app);
  return `<div class="werk">
  <aside class="liste" aria-label="Belegungen"><h3>Belegungen</h3>${C.layouts.filter((x) => !x.app).map(eintrag).join("")}
    ${mit.length ? `<div class="gr">Nur in dieser App</div>${mit.map(eintrag).join("")}` : ""}
    <button class="bel" id="appNeu"><span class="kachel">${ic("plus")}</span><span>App hinzufügen</span></button></aside>
  <section class="buehne" aria-label="Trackpad">
    <div class="kopfz"><h1>${esc(l.name)}</h1><button class="knopf klein" id="teilen">${ic("upload")}Sichern als Datei</button>${l.app ? `<button class="knopf klein halten" data-halten="belWeg">${ic("trash-2")}<span>Halten zum Löschen</span></button>` : ""}</div>
    <div class="pad">${padBild(l)}</div>
    <div class="merk">${kappen()}<span>${C.trigger.mode === "doppelt" ? "doppelt tippen, dann mit einem Finger bedienen. Noch einmal tippen beendet." : "halten, dann mit einem Finger bedienen. Loslassen, und das Trackpad ist wieder normal."} Hier siehst du live, was dein Finger trifft.</span></div>
  </section>
  <aside class="insp" id="insp" aria-label="Einstellungen der gewählten Fläche"></aside></div>`;
}

const bereich = (n, wert, min, max, schritt, ziel, text) => `<label class="feld"><span>${n}<output>${text(wert)}</output></span><input type="range" min="${min}" max="${max}" step="${schritt}" value="${wert}" data-r="${ziel}"></label>`;
const REGLERTEXT = { w: (v) => Math.round(v * 100) + " % der Fläche", sens: (v) => (v < 0.75 ? "ruhig" : v > 1.35 ? "schnell" : "normal"), h: (v) => Math.round(v * 100) + " % der Höhe", bw: (v) => (v < 0.85 ? "schmal" : v > 1.25 ? "breit" : "normal") };
const schalter = (n, an, id, klein = "") => `<label class="zeile"><span>${n}${klein ? `<small>${klein}</small>` : ""}</span><input type="checkbox" class="schalter" data-s="${id}" ${an ? "checked" : ""}></label>`;
const stufe = (n, v, id) => `<div class="zeile"><span>${n}</span><div class="stufe"><button data-st="${id}:-1" aria-label="${n}: weniger">${ic("minus")}</button><b>${v}</b><button data-st="${id}:1" aria-label="${n}: mehr">${ic("plus")}</button></div></div>`;

/** Welche Aktion wird gerade bearbeitet? wahl-Schlüssel: top:0 · cell:3 · left:a · right:b · shape:kreis */
function ziel(l = L(), z = wahl) {
  const [a, b] = z.split(":");
  if (a === "top" && b != null && l.top.buttons[b]) return { lies: () => l.top.buttons[b].act, setze: (x) => { l.top.buttons[b].act = x; } };
  if (a === "cell" && l.middle.cells[b]) return { lies: () => l.middle.cells[b], setze: (x) => { l.middle.cells[b] = x; } };
  if (a === "shape") return { lies: () => l.middle.shapes[b] || D.aktion("nichts"), setze: (x) => { if (x.k === "nichts") delete l.middle.shapes[b]; else l.middle.shapes[b] = x; } };
  if (["left", "right", "bottom"].includes(a) && b) return { lies: () => l[a][b], setze: (x) => { l[a][b] = x; } };
  return null;
}

function zeichneInsp() {
  const e = $("#insp"); if (!e) return;
  const l = L(), [a, b] = wahl.split(":"), oben = $(".koerper", e) ? $(".koerper", e).scrollTop : 0, gleich = e.dataset.w === akt + wahl;
  let kopf = "", k = "";
  const zurueck = (z) => `<button class="rund" data-z="${z}" aria-label="Zurück">${ic("arrow-left")}</button>`;
  if (["left", "right", "bottom"].includes(a)) {
    const r = l[a], n = { left: "Regler links", right: "Regler rechts", bottom: "Regler unten" }[a];
    if (b) { kopf = `${zurueck(a)}<h2>${b === "a" ? (a === "bottom" ? "Nach rechts" : "Nach oben") : (a === "bottom" ? "Nach links" : "Nach unten")}</h2>`; k = aktionsWahl(); }
    else {
      kopf = `<h2>${n}</h2><input type="checkbox" class="schalter" data-s="${a}.on" ${r.on ? "checked" : ""} aria-label="${n} an oder aus">`;
      k = !r.on ? `<p class="leer">Dieser Rand ist ein normales Stück Trackpad. Schalte ihn ein, um ihn als Regler zu benutzen.</p>` :
        `<div class="auswahl">${Object.values(D.REGLER).map((f) => `<button class="wahl ${r.f === f.id ? "on" : ""}" data-f="${f.id}" aria-pressed="${r.f === f.id}">${ic(f.ic)}<span>${f.name}</span></button>`).join("")}</div>
        ${r.f === "custom" ? ["a", "b"].map((x) => `<div class="feld">${x === "a" ? (a === "bottom" ? "Schieben nach rechts" : "Schieben nach oben") : (a === "bottom" ? "Schieben nach links" : "Schieben nach unten")}<button class="wahl breit" data-z="${a}:${x}">${icA(r[x])}<span>${esc(r[x].n)}</span>${ic("chevron-right")}</button></div>`).join("") : ""}
        <hr class="trenn">${bereich("Tempo", r.sens, 0.25, 3, 0.05, a + ".sens", REGLERTEXT.sens)}${bereich(a === "bottom" ? "Höhe" : "Breite", r.w, 0.06, 0.28, 0.01, a + ".w", REGLERTEXT.w)}${schalter("Richtung umkehren", r.inv, a + ".inv")}`;
    }
  } else if (a === "top") {
    const t = l.top;
    if (t.on && b != null && t.buttons[b]) {
      kopf = `<h2>Taste ${+b + 1} oben</h2><button class="rund" data-tw="-1" aria-label="Taste nach links schieben" ${+b ? "" : "disabled"}>${ic("arrow-left")}</button><button class="rund" data-tw="1" aria-label="Taste nach rechts schieben" ${+b < t.buttons.length - 1 ? "" : "disabled"}>${ic("arrow-right")}</button>`;
      k = `${stufe("Tasten in dieser Reihe", t.buttons.length, "tasten")}${bereich("Breite dieser Taste", t.buttons[b].w, 0.3, 4, 0.1, "bw", REGLERTEXT.bw)}${bereich("Höhe der Reihe", t.h, 0.12, 0.42, 0.01, "top.h", REGLERTEXT.h)}${schalter("Tastenreihe oben", true, "top.on")}<hr class="trenn">${aktionsWahl()}`;
    } else { kopf = `<h2>Tasten oben</h2><input type="checkbox" class="schalter" data-s="top.on" aria-label="Tastenreihe an oder aus">`; k = `<p class="leer">Oben ist Platz für bis zu acht Tasten. Schalte die Reihe ein und belege sie.</p>`; }
  } else {
    const m = l.middle;
    const modus = `<div class="seg" role="group" aria-label="Mitte">${[["zeichnen", "Formen"], ["raster", "Tastenfeld"], ["aus", "Normal"]].map(([id, n]) => `<button data-modus="${id}" class="${m.mode === id ? "on" : ""}" aria-pressed="${m.mode === id}">${n}</button>`).join("")}</div>`;
    if (a === "shape") { const s = C.shapes.find((x) => x.id === b); kopf = `${zurueck("middle")}<h2>${esc(s ? s.name : "Form")}</h2>${s ? formBild(s) : ""}`; k = aktionsWahl(); }
    else if (m.mode === "raster") {
      const i = a === "cell" ? +b : 0;
      kopf = `<h2>${a === "cell" ? `Feld ${i + 1}` : "Mitte"}</h2>`;
      k = `${modus}${stufe("Reihen", m.rows, "rows")}${stufe("Spalten", m.cols, "cols")}<hr class="trenn">${a === "cell" ? aktionsWahl() : `<p class="leer">Wähle links ein Feld aus, um es zu belegen.</p>`}`;
    } else {
      kopf = "<h2>Mitte</h2>";
      k = modus + (m.mode === "aus" ? `<p class="leer">In der Mitte bewegst du wie gewohnt den Zeiger, auch bei gehaltener Taste.</p>` :
        `<p class="leise">Zeichne eine Form mit einem Finger, und Padwerk führt die Aktion aus. Der orange Punkt zeigt, wo du anfängst.</p>
         ${C.shapes.map((s) => { const x = m.shapes[s.id]; return `<button class="wahl breit" data-z="shape:${s.id}">${formBild(s)}<span><strong>${esc(s.name)}</strong><br>${x ? esc(x.n) : '<span class="leise">Nicht belegt</span>'}</span>${ic("chevron-right")}</button>`; }).join("")}
         <button class="knopf" data-tab="formen">${ic("plus")}Eigene Form beibringen</button>`);
    }
  }
  e.innerHTML = `<div class="kopf">${kopf}</div><div class="koerper">${k}</div>`;
  e.dataset.w = akt + wahl;
  if (gleich) $(".koerper", e).scrollTop = oben;
  fuelleRegler();
}

function aktionsWahl() {
  const z = ziel(); if (!z) return "";
  const a = z.lies(), g = suche.trim().toLowerCase();
  const knopf = (x) => `<button class="wahl ${a.k === x.id ? "on" : ""}" data-akt="${x.id}" aria-pressed="${a.k === x.id}">${ic(x.ic)}<span>${x.name}</span></button>`;
  const gruppen = D.GRUPPEN.map(([n, l]) => [n, l.map(([id]) => D.AKTIONEN[id]).filter((x) => !g || (x.name + " " + n).toLowerCase().includes(g))]).filter(([, l]) => l.length);
  gruppen.sort((p, q) => (q[0] === "Eigenes") - (p[0] === "Eigenes"));
  return `${extra(a)}<input type="search" id="suche" placeholder="Aktion suchen" value="${esc(suche)}" aria-label="Aktion suchen">
    ${g ? "" : `<div class="auswahl">${knopf(D.AKTIONEN.nichts)}</div>`}
    ${gruppen.map(([n, l]) => `<div class="gruppe">${n}</div><div class="auswahl">${l.map(knopf).join("")}</div>`).join("") || `<p class="leer">Nichts gefunden. Unter „Tastenkürzel“ kannst du jede Tastenkombination selbst aufnehmen.</p>`}`;
}
/** Zusatzangaben der gewählten Aktion */
function extra(a) {
  if (a.k === "nichts") return "";
  const name = `<label class="feld">Eigene Beschriftung<input type="text" data-p="titel" maxlength="40" value="${esc(a.titel || "")}" placeholder="${esc(D.aktion({ ...a, titel: "" }).n)}"></label>`;
  let k = "";
  if (a.k === "app") k = `<button class="wahl breit" id="appWahl">${appBild({ app: a }) || ic("rocket")}<span>${esc(a.app || "App auswählen")}</span>${ic("chevron-right")}</button>`;
  if (a.k === "datei") k = `<div class="wahl breit">${ic("folder-open")}<span>${esc(a.datei || "Noch nichts ausgewählt")}</span></div><div class="auswahl"><button class="knopf klein" data-wahl="0">Datei wählen</button><button class="knopf klein" data-wahl="1">Ordner wählen</button></div>`;
  if (a.k === "link") k = `<label class="feld">Adresse<input type="text" data-p="url" value="${esc(a.url)}" placeholder="https://buildspaceos.de" spellcheck="false"></label>`;
  if (a.k === "text") k = `<label class="feld">Dieser Text wird eingetippt<textarea data-p="text" placeholder="Zum Beispiel deine Grußformel">${esc(a.text)}</textarea></label>`;
  if (a.k === "tasten") k = `<button class="wahl breit ${warten ? "on" : ""}" id="aufnahme">${ic("keyboard")}<span>${warten ? "Jetzt die Tasten drücken …" : esc(D.kuerzel(a) || "Kürzel aufnehmen")}</span></button>`;
  if (a.k === "kurzbefehl") {
    if (!kurzbefehle) senden("kurzbefehle");
    k = `<label class="feld">Name des Kurzbefehls<input type="text" data-p="short" list="kb" value="${esc(a.short)}" placeholder="Genau wie in der App Kurzbefehle"></label><datalist id="kb">${(kurzbefehle || []).map((n) => `<option value="${esc(n)}">`).join("")}</datalist>`;
  }
  return `${k}${name}<hr class="trenn">`;
}
function setze(x, ganz = true) { const z = ziel(); if (!z) return; z.setze(D.aktion(x)); sichern(); if (ganz) zeichne(); else padNeu(); }
const padNeu = () => { const p = $(".pad"); if (p) p.innerHTML = padBild(L()); };

/* ---------- Vorlagen ---------- */
function vVorlagen() {
  const karte = (v) => { const l = D.belegung(v.l), a = v.app && apps && apps.find((x) => v.app.includes(x.bundle)); return `<article class="karte">${miniBild(l)}<div class="kz">${a ? appBild({ app: a }) : ic(v.ic || "app-window")}<h3>${esc(v.name)}</h3></div><p>${esc(v.text)}</p><button class="knopf klein" data-vorlage="${v.id}">${v.app ? "Für diese App nutzen" : "Übernehmen"}</button></article>`; };
  const da = (v) => !apps || apps.some((a) => v.app.includes(a.bundle));
  const appV = D.VORLAGEN.filter((v) => v.app && da(v));
  return `<div class="seite"><h1>Vorlagen</h1><p class="leise">Eine Vorlage ist ein Startpunkt. Danach änderst du jede Taste und jeden Regler, wie du willst.</p>
    <h2>Für deine Aufgaben</h2><div class="karten">${D.VORLAGEN.filter((v) => !v.app).map(karte).join("")}</div>
    ${appV.length ? `<h2>Für einzelne Apps</h2><p class="leise">Diese Belegung gilt automatisch, sobald die App vorne ist.</p><div class="karten">${appV.map(karte).join("")}</div>` : ""}</div>`;
}
function vorlage(id) {
  const v = D.VORLAGEN.find((x) => x.id === id); if (!v) return;
  if (v.app) {
    const a = (apps || []).find((x) => v.app.includes(x.bundle)) || { bundle: v.app[0], name: v.name };
    return aendern(`Belegung für ${a.name} übernommen`, () => {
      const alt = C.layouts.find((l) => l.app && l.app.bundle === a.bundle);
      const n = D.belegung({ ...klon(v.l), id: alt ? alt.id : undefined, name: a.name, app: { bundle: a.bundle, name: a.name } });
      if (alt) C.layouts[C.layouts.indexOf(alt)] = n; else C.layouts.push(n);
      geheZu(n.id);
    });
  }
  dialog("ziel", `<h2>„${esc(v.name)}“ übernehmen</h2><p>Für welche Belegung? Was dort eingestellt ist, wird ersetzt.</p><div class="applist">${C.layouts.map((l) => `<button class="bel" data-ziel="${l.id}">${appBild(l) || `<span class="kachel">${ic(l.app ? "app-window" : "touchpad")}</span>`}<span>${esc(l.name)}</span></button>`).join("")}</div><div class="knoepfe"><button class="knopf" data-zu>Abbrechen</button></div>`);
  $$("[data-ziel]").forEach((b) => b.onclick = () => { $("#dialog").close(); aendern(`„${v.name}“ übernommen`, () => { const i = C.layouts.findIndex((l) => l.id === b.dataset.ziel), l = C.layouts[i]; C.layouts[i] = D.belegung({ ...klon(v.l), id: l.id, name: l.name, app: l.app }); geheZu(l.id); }); });
}
function geheZu(id) { akt = id; tab = "belegung"; wahl = "middle"; suche = ""; senden("vorschau", { id }); }

/* ---------- Formen ---------- */
function vFormen() {
  const nutzung = (id) => C.layouts.filter((l) => l.middle.shapes[id]).length;
  return `<div class="seite"><div class="zeile"><h1>Formen</h1><button class="knopf haupt" id="formNeu">${ic("plus")}Form beibringen</button></div>
  <p class="leise">Diese Formen erkennt Padwerk in der Mitte des Trackpads. Was sie auslösen, stellst du unter Belegung ein. Der orange Punkt ist der Anfang.</p>
  <div class="karten">${C.shapes.map((s) => { const n = nutzung(s.id); return `<article class="karte formkarte">${formBild(s)}<h3>${esc(s.name)}</h3><p>${n ? `In ${n} ${n === 1 ? "Belegung" : "Belegungen"} benutzt` : "Noch nicht benutzt"}</p>${s.fest ? "" : `<button class="knopf klein halten" data-halten="formWeg" data-id="${s.id}">${ic("trash-2")}<span>Halten zum Löschen</span></button>`}</article>`; }).join("")}</div></div>`;
}
let lehrer = null;
function lernen() {
  const proben = [];
  const bild = (fehler) => {
    dialog("lernen", `<h2>Neue Form beibringen</h2><p>Zeichne deine Form dreimal in dieselbe Richtung. ${bruecke ? `${kappen()} ${C.trigger.mode === "doppelt" ? "doppelt tippen" : "halten"} und mit einem Finger auf dem Trackpad zeichnen, oder` : "Zeichne"} mit gedrückter Maustaste hier im Feld.</p>
      <canvas class="tafel" width="1132" height="730" aria-label="Zeichenfeld"></canvas>
      <div class="proben">${[0, 1, 2].map((i) => `<div class="${proben[i] ? "da" : ""}">${proben[i] ? formBild({ samples: [proben[i]] }) : i + 1}</div>`).join("")}</div>
      <label class="feld">Name<input type="text" id="formName" maxlength="40" placeholder="Zum Beispiel Stern" value="${esc(name)}"></label>
      ${fehler ? `<p class="stand fehlt">${ic("info")}${fehler}</p>` : ""}
      <div class="knoepfe"><button class="knopf" id="formNochmal">${ic("rotate-ccw")}Neu anfangen</button><button class="knopf" data-zu>Abbrechen</button><button class="knopf haupt" id="formFertig">Form sichern</button></div>`);
    $("#dialog").onclose = () => { lehrer = null; senden("lernen", { an: false }); };
    $("#formName").oninput = (e) => { name = e.target.value; };
    $("#formNochmal").onclick = () => { proben.length = 0; bild(); };
    $("#formFertig").onclick = () => {
      if (proben.length < 3) return wackeln($("#formFertig"), () => bild(`Es ${proben.length === 2 ? "fehlt" : "fehlen"} noch ${3 - proben.length} ${proben.length === 2 ? "Zeichnung" : "Zeichnungen"}.`));
      const s = D.form({ id: D.neueId("f"), name: name.trim() || "Meine Form", samples: klon(proben) });
      C.shapes.unshift(s); if (L().middle.mode === "zeichnen") wahl = "shape:" + s.id;
      sichern(true); $("#dialog").close(); if (L().middle.mode === "zeichnen") tab = "belegung"; zeichne();
      toast(L().middle.mode === "zeichnen" ? "Form gelernt. Wähle jetzt, was sie auslöst." : "Form gelernt");
    };
    const c = $(".tafel"), x = c.getContext("2d"); let p = null;
    const pos = (e) => { const r = c.getBoundingClientRect(); return [(e.clientX - r.left) / r.width * 1.55, (e.clientY - r.top) / r.height]; };
    c.onpointerdown = (e) => { p = [pos(e)]; c.setPointerCapture(e.pointerId); x.clearRect(0, 0, c.width, c.height); };
    c.onpointermove = (e) => { if (!p) return; const q = pos(e), l = p[p.length - 1]; if (Math.hypot(q[0] - l[0], q[1] - l[1]) < 0.006) return; p.push(q); x.lineWidth = 12; x.lineCap = "round"; x.strokeStyle = getComputedStyle(document.documentElement).getPropertyValue("--blau"); x.beginPath(); x.moveTo(l[0] / 1.55 * c.width, l[1] * c.height); x.lineTo(q[0] / 1.55 * c.width, q[1] * c.height); x.stroke(); };
    c.onpointerup = () => { const q = p; p = null; if (q) lehrer(q); };
  };
  let name = "";
  lehrer = (p) => {
    let weg = 0; for (let i = 1; i < p.length; i++) weg += Math.hypot(p[i][0] - p[i - 1][0], p[i][1] - p[i - 1][1]);
    if (p.length < 5 || weg < 0.15) return bild("Das war zu kurz. Zeichne etwas größer.");
    if (proben.length < 3) proben.push(p.map((q) => q.map((v) => Math.round(v * 1000) / 1000)));
    bild();
  };
  bild(); senden("lernen", { an: true });
}
function wackeln(e, danach) { e.classList.add("wackeln"); setTimeout(danach, 380); }

/* ---------- Einstellungen ---------- */
function vEinstellungen() {
  const f = C.feedback, seg = (id, w, l) => `<div class="seg" role="group">${l.map(([v, n]) => `<button data-e="${id}:${v}" class="${String(w) === String(v) ? "on" : ""}" aria-pressed="${String(w) === String(v)}">${n}</button>`).join("")}</div>`;
  return `<div class="seite"><h1>Einstellungen</h1><div class="zwei">
  <section class="block"><h2>Auslösetaste</h2><p class="leise">Diese Taste macht aus dem Trackpad ein Bedienfeld. Du kannst auch zwei zusammen wählen.</p>
    <div class="tastenwahl">${Object.entries(D.TASTEN).map(([k, [z, s]]) => `<button data-taste="${k}" class="${C.trigger.keys.includes(k) ? "on" : ""}" aria-pressed="${C.trigger.keys.includes(k)}">${z}${s ? `<small>${s}</small>` : ""}</button>`).join("")}</div>
    ${seg("mode", C.trigger.mode, [["halten", "Gedrückt halten"], ["doppelt", "Doppelt tippen"]])}
    <p class="leise">${C.trigger.mode === "doppelt" ? "Zweimal kurz tippen schaltet ein. Noch einmal tippen oder esc schaltet aus." : "Loslassen, und das Trackpad arbeitet sofort wieder normal."}</p></section>
  <section class="block"><h2>Rückmeldung</h2>
    ${schalter("Ticken im Trackpad", f.haptic, "haptic", "Du spürst jede Stufe und jede Taste.")}
    ${f.haptic ? seg("strength", f.strength, [[1, "Leicht"], [2, "Mittel"], [3, "Kräftig"]]) : ""}<hr class="trenn">
    <div class="feld">Anzeige auf dem Bildschirm${seg("hud", f.hud, [["element", "Klein"], ["pad", "Ganzes Pad"], ["aus", "Keine"]])}</div>
    ${f.hud !== "aus" ? `<div class="feld">Ort${seg("position", f.position, [["unten", "Unten in der Mitte"], ["zeiger", "Neben dem Zeiger"]])}</div>` : ""}</section>
  <section class="block"><h2>Freigabe und Start</h2>
    ${status.erlaubt ? `<div class="stand gut">${ic("shield-check")}Bedienungshilfen sind freigegeben.</div>` : `<div class="stand fehlt">${ic("shield-alert")}Die Freigabe für Bedienungshilfen fehlt noch.</div><button class="knopf haupt" id="einrichten2">Jetzt einrichten</button>`}
    ${status.pads ? "" : `<div class="stand fehlt">${ic("info")}Kein Trackpad gefunden.</div>`}
    ${schalter("Beim Anmelden starten", status.login, "login")}
    <p class="leise">Padwerk speichert keine Berührungen und geht nicht ins Internet. Deine Belegungen liegen nur auf diesem Mac.</p></section>
  <section class="block"><h2>Sichern und übertragen</h2><p class="leise">Speichere alles in einer Datei, zum Beispiel für einen anderen Mac.</p>
    <button class="knopf" id="allesExport">${ic("upload")}Alles sichern</button><button class="knopf" id="importBtn">${ic("folder-input")}Datei laden</button>
    <button class="knopf halten" data-halten="reset">${ic("rotate-ccw")}<span>Halten: alles auf Anfang</span></button>
    ${status.version ? `<p class="leise">Version ${esc(status.version)}</p>` : ""}</section></div></div>`;
}
function einlesen(text) {
  let j; try { j = JSON.parse(text); } catch (e) { return toast("Diese Datei ist keine Padwerk-Datei."); }
  if (j && j.padwerk === "belegung" && j.layout) return aendern("Belegung geladen", () => {
    const l = D.belegung(j.layout), alt = C.layouts.findIndex((x) => (x.app ? x.app.bundle : "") === (l.app ? l.app.bundle : ""));
    for (const s of Array.isArray(j.shapes) ? j.shapes : []) { const f = D.form(s); if (f && !C.shapes.some((x) => x.id === f.id)) C.shapes.unshift(f); }
    if (alt >= 0) { l.id = C.layouts[alt].id; C.layouts[alt] = l; } else { l.id = D.neueId("b"); C.layouts.push(l); }
    geheZu(l.id);
  });
  if (j && j.padwerk === "alles" && j.config) return aendern("Alles geladen", () => { C = D.pruefen(j.config); geheZu(C.layouts[0].id); });
  toast("Diese Datei ist keine Padwerk-Datei.");
}

/* ---------- Dialoge ---------- */
function dialog(art, html) {
  const d = $("#dialog"); d.onclose = null; d.dataset.art = art; d.innerHTML = `<div class="dk">${html}</div>`; d.neu = () => {};
  $$("[data-zu]", d).forEach((b) => b.onclick = () => d.close());
  if (!d.open) d.showModal();
}
function appDialog(titel, fertig) {
  let q = "";
  dialog("apps", `<h2>${titel}</h2><input type="search" id="appSuche" placeholder="App suchen" aria-label="App suchen"><div class="applist"></div><div class="knoepfe"><button class="knopf" data-zu>Abbrechen</button></div>`);
  const d = $("#dialog");
  d.neu = () => {
    const l = (apps || []).filter((a) => a.name.toLowerCase().includes(q));
    $(".applist", d).innerHTML = !apps ? `<p class="leise">Apps werden gesucht …</p>` : l.map((a) => `<button class="bel" data-b="${esc(a.bundle)}">${appBild({ app: a }) || `<span class="kachel">${ic("app-window")}</span>`}<span>${esc(a.name)}</span></button>`).join("") || `<p class="leise">Keine App gefunden.</p>`;
    $$("[data-b]", d).forEach((b) => b.onclick = () => { d.close(); fertig(apps.find((a) => a.bundle === b.dataset.b)); });
  };
  $("#appSuche").oninput = (e) => { q = e.target.value.toLowerCase(); d.neu(); };
  d.neu(); if (!apps) senden("apps");
}
let startGezeigt = false;
function startDialog() {
  startGezeigt = true;
  const ok = status.erlaubt;
  dialog("start", `<h2>${ok ? "Padwerk ist bereit" : "In drei Schritten startklar"}</h2><ol class="schritte">
    <li class="${status.ort ? "fertig" : ""}"><span class="nr">${status.ort ? ic("check") : 1}</span><div><h3>In den Ordner Programme legen</h3><p class="leise">${status.ort ? "Erledigt." : "Beende Padwerk, ziehe die App in den Ordner Programme und öffne sie dort. Sonst vergisst macOS die Freigabe."}</p></div></li>
    <li class="${ok ? "fertig" : ""}"><span class="nr">${ok ? ic("check") : 2}</span><div><h3>Bedienungshilfen freigeben</h3><p class="leise">${ok ? "Erledigt." : "Damit darf Padwerk den Zeiger festhalten und Tasten für dich drücken. Schalte Padwerk in der Liste ein, dieses Fenster merkt es von selbst."}</p>${ok ? "" : `<button class="knopf haupt klein" id="recht">Systemeinstellungen öffnen</button><button class="knopf klein" id="rechtNeu">Schalter ist an, aber es klappt nicht</button>`}</div></li>
    <li><span class="nr">3</span><div><h3>Ausprobieren</h3><p class="leise">${kappen()} ${C.trigger.mode === "doppelt" ? "doppelt tippen" : "halten"} und mit einem Finger am rechten Rand nach oben streichen.</p></div></li></ol>
    <div class="knoepfe"><button class="knopf ${ok ? "haupt" : ""}" data-zu>${ok ? "Los geht’s" : "Später"}</button></div>`);
  if ($("#recht")) $("#recht").onclick = () => senden("recht");
  if ($("#rechtNeu")) $("#rechtNeu").onclick = () => { senden("rechtNeu"); setTimeout(() => senden("recht"), 700); toast("Alte Freigabe gelöscht. Schalte Padwerk jetzt neu ein."); };
}

/* ---------- Ereignisse ---------- */
const HALTEN = {
  belWeg: () => { const l = L(); aendern(`${l.name} gelöscht`, () => { C.layouts = C.layouts.filter((x) => x.id !== l.id); geheZu(C.layouts[0].id); }); },
  formWeg: (e) => { const id = e.dataset.id; aendern("Form gelöscht", () => { C.shapes = C.shapes.filter((s) => s.id !== id); C.layouts.forEach((l) => delete l.middle.shapes[id]); if (wahl === "shape:" + id) wahl = "middle"; }); },
  reset: () => aendern("Alles auf Anfang gesetzt", () => { const look = C.look; C = D.pruefen({ look }); geheZu(C.layouts[0].id); })
};
let haltZeit;
const haltAn = (b) => { b.classList.add("druck"); clearTimeout(haltZeit); haltZeit = setTimeout(() => { b.classList.remove("druck"); HALTEN[b.dataset.halten](b); }, 700); };
const haltAus = () => { clearTimeout(haltZeit); $$(".druck").forEach((b) => b.classList.remove("druck")); };
document.addEventListener("pointerdown", (e) => { const b = e.target.closest("[data-halten]"); if (b) haltAn(b); });
["pointerup", "pointercancel", "blur"].forEach((n) => window.addEventListener(n, haltAus));
document.addEventListener("keydown", (e) => { const b = e.target.closest && e.target.closest("[data-halten]"); if (b && (e.key === " " || e.key === "Enter")) { e.preventDefault(); if (!e.repeat) haltAn(b); } });
document.addEventListener("keyup", haltAus);

function aufnahmeEnde() { if (warten) { warten = null; senden("aufnahme", { an: false }); } }
document.addEventListener("click", (e) => {
  const b = e.target.closest("button"); if (!b || b.closest("dialog")) return;
  const d = b.dataset, l = L();
  if (b.id !== "aufnahme") aufnahmeEnde();
  if (d.tab) { tab = d.tab; $("#inhalt").scrollTop = 0; return zeichne(); }
  if (d.bel) { akt = d.bel; wahl = "middle"; suche = ""; senden("vorschau", { id: akt }); return zeichne(); }
  if (d.z) { wahl = d.z === "middle" && l.middle.mode === "raster" ? "cell:0" : d.z; suche = ""; padNeu(); return zeichneInsp(); }
  if (d.akt) { const alt = ziel().lies(); if (alt.k !== d.akt) setze({ k: d.akt }); if (["link", "text", "kurzbefehl"].includes(d.akt)) { const i = $("#insp [data-p]"); $(".koerper").scrollTop = 0; i.focus(); } if (["app", "tasten", "datei"].includes(d.akt)) $(".koerper").scrollTop = 0; return; }
  if (d.f) { l[wahl].f = d.f; Object.assign(l[wahl], D.regler(l[wahl])); sichern(); return zeichne(); }
  if (d.modus) { l.middle.mode = d.modus; wahl = d.modus === "raster" ? "cell:0" : "middle"; sichern(); return zeichne(); }
  if (d.st) {
    const [w, r] = d.st.split(":"), n = +r;
    if (w === "tasten") { const t = l.top.buttons; if (n > 0 && t.length < 8) { t.push({ act: D.aktion("nichts"), w: 1 }); wahl = "top:" + (t.length - 1); } else if (n < 0 && t.length > 1) { t.splice(+wahl.split(":")[1], 1); wahl = "top:" + Math.min(+wahl.split(":")[1], t.length - 1); } else return wackeln(b, () => b.classList.remove("wackeln")); }
    else {
      const m = l.middle, alt = m.cols, neuR = m.rows + (w === "rows" ? n : 0), neuC = m.cols + (w === "cols" ? n : 0);
      if (neuR < 1 || neuR > 4 || neuC < 1 || neuC > 5) return wackeln(b, () => b.classList.remove("wackeln"));
      m.cells = Array.from({ length: neuR * neuC }, (_, i) => { const y = Math.floor(i / neuC), x = i % neuC; return x < alt && y < m.rows ? m.cells[y * alt + x] : D.aktion("nichts"); });
      m.rows = neuR; m.cols = neuC; wahl = "cell:0";
    }
    sichern(); return zeichne();
  }
  if (d.tw) { const i = +wahl.split(":")[1], j = i + +d.tw, t = l.top.buttons; if (t[j]) { [t[i], t[j]] = [t[j], t[i]]; wahl = "top:" + j; sichern(); zeichne(); } return; }
  if (d.wahl) { warten = (x) => setze({ ...ziel().lies(), ...x }); return senden("waehlen", { ordner: d.wahl === "1" }); }
  if (d.vorlage) return vorlage(d.vorlage);
  if (d.taste) { let k = C.trigger.keys; k = k.includes(d.taste) ? k.filter((x) => x !== d.taste) : [...k, d.taste].slice(-2); if (!k.length) return toast("Eine Taste muss es sein."); if (k.length === 2 && k[0].replace(/^[lr](?=cmd|alt|ctrl|shift)/, "") === k[1].replace(/^[lr](?=cmd|alt|ctrl|shift)/, "")) k = [d.taste]; C.trigger.keys = k; sichern(); return zeichne(); }
  if (d.e) { const [w, v] = d.e.split(":"); if (w === "mode") C.trigger.mode = v; else C.feedback[w] = w === "strength" ? +v : v; if (w === "strength") senden("ticken", { staerke: +v }); sichern(); return zeichne(); }
  if (b.id === "themeBtn") { C.look = C.look === "dunkel" ? "hell" : "dunkel"; sichern(); return rahmen(); }
  if (b.id === "einrichten" || b.id === "einrichten2") return startDialog();
  if (b.id === "appNeu") return appDialog("Eigene Belegung für welche App?", (a) => {
    const da = C.layouts.find((x) => x.app && x.app.bundle === a.bundle); if (da) { geheZu(da.id); return zeichne(); }
    const v = D.VORLAGEN.find((x) => x.app && x.app.includes(a.bundle));
    aendern(`Belegung für ${a.name} angelegt`, () => { const basis = v ? klon(v.l) : klon(C.layouts[0]); const n = D.belegung({ ...basis, id: undefined, name: a.name, app: { bundle: a.bundle, name: a.name } }); C.layouts.push(n); geheZu(n.id); });
  });
  if (b.id === "appWahl") return appDialog("Welche App öffnen?", (a) => setze({ ...ziel().lies(), bundle: a.bundle, app: a.name }));
  if (b.id === "aufnahme") { if (warten) { aufnahmeEnde(); } else { warten = (x) => setze({ k: "tasten", titel: ziel().lies().titel, ...x }); senden("aufnahme", { an: true }); } return zeichneInsp(); }
  if (b.id === "formNeu") return lernen();
  if (b.id === "teilen") return senden("export", { name: l.name.replace(/[/:]/g, "-"), text: JSON.stringify({ padwerk: "belegung", version: 1, layout: l, shapes: C.shapes.filter((s) => !s.fest && l.middle.shapes[s.id]) }, null, 1) });
  if (b.id === "allesExport") return senden("export", { name: "Padwerk-Sicherung", text: JSON.stringify({ padwerk: "alles", version: 1, config: C }, null, 1) });
  if (b.id === "importBtn") return senden("import");
});
document.addEventListener("input", (e) => {
  const t = e.target, l = L();
  if (t.id === "suche") { suche = t.value; const p = t.selectionStart; zeichneInsp(); const n = $("#suche"); n.focus(); n.setSelectionRange(p, p); return; }
  if (t.dataset.r) {
    const v = +t.value, [a, b] = t.dataset.r.split(".");
    if (a === "bw") l.top.buttons[+wahl.split(":")[1]].w = v; else l[a][b] = v;
    $("output", t.parentElement).textContent = REGLERTEXT[b || a](v);
    fuelleRegler(); padNeu(); sichern(); return;
  }
  if (t.dataset.p) { let v = t.value; if (t.dataset.p === "url" && v && !/^[a-z]+:/i.test(v)) v = "https://" + v; setze({ ...ziel().lies(), [t.dataset.p]: v }, false); return; }
  if (t.id === "anSchalter") { C.enabled = t.checked; sichern(true); rahmen(); return; }
  if (t.dataset.s) {
    const s = t.dataset.s, [a, b] = s.split(".");
    if (s === "login") { status.login = t.checked; return senden("login", { an: t.checked }); }
    if (s === "haptic") C.feedback.haptic = t.checked;
    else if (s === "top.on") { l.top.on = t.checked; if (t.checked && !l.top.buttons.length) l.top.buttons = ["prev", "playpause", "next"].map((x) => ({ act: D.aktion(x), w: 1 })); wahl = t.checked ? "top:0" : "top"; }
    else l[a][b] = t.checked;
    sichern(); setTimeout(zeichne, 180);
  }
});
zeichne();
senden("bereit");
