// LA BOÎTE NOIRE, côté page (scripts/boite_noire.gd la lit et l'affiche). Quand Safari relance la page
// sans prévenir, rien dans la page ne le voit venir : on note donc, toutes les deux secondes, où elle en
// est — au premier plan ou en arrière-plan, depuis quand, la mémoire du moteur, le compteur des objets
// WebGL, et ce que le jeu fait (window.gripJournal, posé par Godot) — avec les derniers événements
// (arrière-plan, retour, fermeture, contexte WebGL perdu, erreurs). Une fermeture normale (onglet fermé,
// page quittée ou rechargée à la main) le dit ; au lancement suivant, une session qui ne l'a pas dit s'est
// arrêtée net : son relevé passe dans l'historique (les huit derniers) et dans window.GRIP_ARRET.
// Tout reste sur l'appareil (localStorage), rien ne part sur le réseau.
(function () {
  'use strict';
  var CLE = 'grip-boite-noire', HISTOIRE = 'grip-arrets', GARDE = 8;
  function lit(k) { try { return JSON.parse(localStorage.getItem(k) || 'null'); } catch (e) { return null; } }
  function ecrit(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) { /* stockage plein ou interdit */ } }
  var nav = '';
  try { nav = (performance.getEntriesByType('navigation')[0] || {}).type || ''; } catch (e) { /* ancien navigateur */ }
  var avant = lit(CLE);
  var arrets = lit(HISTOIRE) || [];
  if (avant && !avant.fermee && avant.vu) {
    arrets.unshift({ debut: avant.debut, vu: avant.vu, relance: Date.now(), visible: avant.visible, cache: avant.cache,
      tas: avant.tas, gl: avant.gl, jeu: avant.jeu || null, ev: (avant.ev || []).slice(-8), nav: nav, ua: avant.ua });
    arrets = arrets.slice(0, GARDE);
    ecrit(HISTOIRE, arrets);
    window.GRIP_ARRET = arrets[0];
  }
  var s = { debut: Date.now(), vu: Date.now(), visible: !document.hidden, cache: document.hidden ? Date.now() : 0, ev: [], fermee: false, ua: navigator.userAgent };
  function note(quoi) { s.ev.push([Date.now(), quoi]); if (s.ev.length > 20) s.ev.shift(); }
  function battement() {
    s.vu = Date.now();
    try {
      // `engine` : la constante de la page de Godot (un autre script, la même portée globale)
      var r = typeof engine !== 'undefined' && engine && engine.rtenv;
      if (r && r.HEAP8) s.tas = Math.round(r.HEAP8.length / 1048576);
      if (r && r.GL) s.gl = r.GL.counter;
    } catch (e) { /* le moteur démarre */ }
    if (window.gripJournal) s.jeu = window.gripJournal;
    ecrit(CLE, s);
  }
  note('ouverture' + (nav ? ' (' + nav + ')' : ''));
  setInterval(battement, 2000);
  document.addEventListener('visibilitychange', function () {
    s.visible = !document.hidden;
    if (document.hidden) s.cache = Date.now();
    note(document.hidden ? 'arrière-plan' : 'premier plan');
    battement();
  });
  window.addEventListener('pagehide', function (e) {
    note(e.persisted ? 'mise de côté' : 'fermeture');
    if (!e.persisted) s.fermee = true;
    battement();
  });
  window.addEventListener('pageshow', function (e) { if (e.persisted) { s.fermee = false; note('reprise'); battement(); } });
  window.addEventListener('error', function (e) { note('erreur : ' + String(e.message || '').slice(0, 90)); battement(); });
  document.addEventListener('DOMContentLoaded', function () {
    var c = document.getElementById('canvas');
    if (!c) return;
    c.addEventListener('webglcontextlost', function () { note('contexte WebGL perdu'); battement(); });
    c.addEventListener('webglcontextrestored', function () { note('contexte WebGL rendu'); battement(); });
  });
  battement();
})();
