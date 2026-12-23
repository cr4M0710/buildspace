/* ---------------------------------------------------------
   handball-look.js – gemeinsamer Auftritt von Hallendienst, Strafenkasse
   und Kabine (dazu gehört handball-look.css): hängt die Liquid-Glass-Linse
   aus glas-linse.js an die Leiste unten.
--------------------------------------------------------- */
document.addEventListener("DOMContentLoaded", function () {
  "use strict";
  var nav = document.querySelector("body > nav");
  if (nav && window.GlasLinse) window.GlasLinse.anbringen(nav, { item: "button", aktiv: ".aktiv", name: ".nav-name", marke: ".badge" });
});
