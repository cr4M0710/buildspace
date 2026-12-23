/* ---------------------------------------------------------
   space.js
   Hintergrund der Startseite: ein Planet am Horizont bei Nacht
   (assets/bg-nacht.jpg) mit leuchtendem Rand und spiegelnder
   Fläche. Das Bild liegt fest hinter allen Inhalten; ein dunkler
   Verlauf sorgt dafür, dass Text auf den Glas-Flächen gut lesbar
   bleibt. Die Sternschnuppen (stars.js) fliegen darüber in der
   oberen Bildschirmhälfte.
--------------------------------------------------------- */
(function () {
  "use strict";
  var bg = document.createElement("div");
  bg.id = "bg-space";
  bg.setAttribute("aria-hidden", "true");
  document.body.insertBefore(bg, document.body.firstChild);

  /* Das Bild steht fest; beim Scrollen wird es sanft schwächer (siehe style.css). */
  var plan = 0, alt = -1;
  function scrollen() {
    plan = 0; aufgehen();
    var s = Math.max(0, Math.min(1, window.scrollY / (window.innerHeight * 0.85)));
    s = Math.round(s * s * (3 - 2 * s) * 100) / 100;
    if (s !== alt) { alt = s; bg.style.setProperty("--bg-scroll", s); }
  }
  /* Horizonte zwischen den Abschnitten: Das Streiflicht geht auf, sobald die Kante ins Bild kommt. */
  var kanten = [".megaprompt", ".contact", ".site-footer"].map(function (k) { return document.querySelector(k); }).filter(Boolean);
  function aufgehen() {
    var h = window.innerHeight, unten = window.scrollY + h >= document.documentElement.scrollHeight - 4;
    kanten.forEach(function (k) {
      if (!k.offsetHeight) return;
      var a = unten ? 1 : Math.max(0, Math.min(1, (h - k.getBoundingClientRect().top) / (h * 0.42)));
      a = Math.round(a * 50) / 50;
      if (k._auf !== a) { k._auf = a; k.style.setProperty("--auf", a); }
    });
  }
  function planen() { if (!plan) plan = requestAnimationFrame(scrollen); }
  window.addEventListener("scroll", planen, { passive: true });
  window.addEventListener("resize", planen, { passive: true });
  window.addEventListener("hashchange", function () { setTimeout(planen, 60); });
  window.addEventListener("load", planen);
  scrollen();
})();
