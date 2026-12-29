// Prüft daten.js und gibt die Standardkonfiguration für den Selbsttest der App aus.
import "../ui/daten.js";
import "../ui/symbole.js";
import assert from "node:assert";
const D = globalThis.PadDaten, S = globalThis.PadSymbole;
const c = D.pruefen(null);
assert.deepEqual(D.pruefen(JSON.parse(JSON.stringify(c))), c, "Prüfen ändert eine gültige Konfiguration nicht");
for (const a of Object.values(D.AKTIONEN)) assert(S[a.ic], "Symbol fehlt: " + a.ic);
for (const a of Object.values(D.REGLER)) assert(S[a.ic], "Symbol fehlt: " + a.ic);
const texte = JSON.stringify(D.pruefen({ layouts: [{ name: 5, left: { on: 1, f: "__proto__" }, top: { on: true, buttons: [{ act: { k: "constructor" } }] } }], shapes: [{ id: "x", samples: [[["a"]]] }] }));
assert(texte.includes('"k":"nichts"'));
const alle = [];
for (const v of D.VORLAGEN) {
  const l = D.belegung(v.l);
  const pr = (a, b) => assert(b === "nichts" || a.k !== "nichts", v.id + ": unbekannte Aktion " + JSON.stringify(b));
  (v.l.top?.buttons || []).forEach((b, i) => pr(l.top.buttons[i].act, b.act));
  (v.l.middle.cells || []).forEach((b, i) => pr(l.middle.cells[i], b));
  if (v.l.middle.cells) assert.equal(v.l.middle.cells.length, l.middle.rows * l.middle.cols, v.id);
  for (const k of Object.keys(v.l.middle.shapes || {})) { assert(D.FORMEN.some((f) => f.id === k), k); pr(l.middle.shapes[k], v.l.middle.shapes[k]); }
  for (const r of ["left", "right", "bottom"]) if (v.l[r]) assert.equal(l[r].f, v.l[r], v.id);
  if (v.ic) assert(S[v.ic], v.ic);
  alle.push(l);
}
// Alle Aktionen und Vorlagen mitgeben, damit die App jedes Symbol prüft
c.pruefliste = [Object.values(D.AKTIONEN).map((a) => D.aktion(a.id)), Object.values(D.REGLER).map((r) => D.regler(r.id)), alle];
console.log(JSON.stringify(c));
