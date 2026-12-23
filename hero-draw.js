/* ---------------------------------------------------------
   hero-draw.js
   Der Schriftzug "buildspace" im Hero: Die Kontur wird beim Laden
   einmal gezeichnet, dann füllt sich die Schrift und bleibt stehen.
   Bei "Bewegung reduzieren" steht sie sofort fertig da.
--------------------------------------------------------- */
(function () {
  "use strict";
  var host = document.getElementById("hero-draw");
  if (!host) return;

  var NS = "http://www.w3.org/2000/svg";
  var FONT = '700 160px "Familjen Grotesk"';
  var calm = document.documentElement.classList.contains("calm") ||
    (window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches);

  var svg = document.createElementNS(NS, "svg");
  svg.setAttribute("viewBox", "0 0 780 176");
  var text = document.createElementNS(NS, "text");
  text.setAttribute("x", "2");
  text.setAttribute("y", "126");
  text.setAttribute("stroke-width", "2");
  text.setAttribute("stroke-linejoin", "round");
  text.style.font = FONT + ", system-ui, sans-serif";
  text.style.letterSpacing = "-0.035em";
  text.style.opacity = "0";
  text.textContent = (host.getAttribute("data-text") || "buildspace").trim();
  svg.appendChild(text);
  host.appendChild(svg);

  function show() {
    /* Breite an die tatsächlich geladene Schrift anpassen, damit nichts abgeschnitten wird. */
    try {
      var b = text.getBBox();
      if (b.width) svg.setAttribute("viewBox", "0 0 " + Math.ceil(b.x + b.width + 4) + " 176");
    } catch (e) {}
    text.style.opacity = "1";
    if (calm || !text.animate) return;
    text.animate(
      [
        { strokeDasharray: "900 900", strokeDashoffset: 900, fillOpacity: 0, easing: "cubic-bezier(.4,0,.3,1)" },
        { strokeDasharray: "900 900", strokeDashoffset: 0, fillOpacity: 0, offset: 0.72 },
        { strokeDasharray: "900 900", strokeDashoffset: 0, fillOpacity: 1 }
      ],
      { duration: 1900 }
    );
  }

  var ready = document.fonts && document.fonts.load ? document.fonts.load(FONT) : Promise.resolve();
  Promise.race([ready, new Promise(function (r) { setTimeout(r, 1200); })]).then(show, show);
})();
