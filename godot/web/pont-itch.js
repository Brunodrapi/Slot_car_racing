// LE PONT D'ITCH.IO, côté page (scripts/mondial.gd le pilote), comme js/mondial.js du jeu web.
//
// Sur itch.io, le jeu tourne dans un cadre servi par *.itch.zone, une adresse partagée par tous les jeux
// HTML5 d'itch.io : un jeton rangé là serait lisible par n'importe lequel. La session vit donc dans le
// pont, itch.html, servi par la prod (grip-game.github.io) : ce script le glisse, invisible, dans la page
// du jeu, lui parle par messages et n'en reçoit que « connecté : oui ou non » et la réponse du serveur
// des records. La connexion Google se fait dans un nouvel onglet sur itch.html, qui remet la session au
// pont et à lui seul. Le détail est en tête d'itch.html.
//
// Le pont ne s'ouvre que dans un cadre servi par itch.zone : ailleurs, le jeu se connecte lui-même
// (Mondial._entrerWeb).
(function () {
  'use strict';
  var PONT = 'https://grip-game.github.io/itch.html', ORIGINE = 'https://grip-game.github.io';
  var P = window.gripPont = { actif: false, pret: false, connecte: false, erreur: '', enCours: false, change: 0, reponses: {} };
  if (window.self === window.top || !/(^|\.)itch\.zone$/.test(location.hostname)) return;
  P.actif = true;
  var cadre = null, attente = [], onglet = null, veille = null, numero = 0;
  function bouge() { P.change++; }
  function envoie(m) {
    m.grip = 'pont'; m.v = 1;
    if (P.pret && cadre) cadre.contentWindow.postMessage(m, ORIGINE); else attente.push(m);
  }
  function fin() { P.enCours = false; clearInterval(veille); onglet = null; }
  // on n'écoute que le pont : ce cadre-là, et cette origine-là
  window.addEventListener('message', function (e) {
    if (!cadre || e.source !== cadre.contentWindow || e.origin !== ORIGINE) return;
    var m = e.data;
    if (!m || m.grip !== 'pont' || m.v !== 1) return;
    if (m.type === 'pret') {
      P.pret = true;
      attente.splice(0).forEach(function (x) { cadre.contentWindow.postMessage(x, ORIGINE); });
      envoie({ type: 'etat', id: ++numero });
      return;
    }
    if (m.id != null) P.reponses[m.id] = m;
    if (m.type === 'etat') {
      P.connecte = !!m.connecte;
      if (m.erreur) { P.erreur = String(m.erreur); fin(); }
      else if (P.connecte) { P.erreur = ''; fin(); }
    }
    bouge();
  });
  function monte() {
    cadre = document.createElement('iframe');
    cadre.src = PONT; cadre.title = 'GRIP'; cadre.tabIndex = -1; cadre.setAttribute('aria-hidden', 'true');
    cadre.style.cssText = 'position:absolute;width:0;height:0;border:0;visibility:hidden';
    (document.body || document.documentElement).appendChild(cadre);
  }
  if (document.body) monte(); else document.addEventListener('DOMContentLoaded', monte);

  // La connexion, dans un NOUVEL ONGLET, sans `noopener` : c'est par ce lien que la page de retour
  // retrouve le pont. Si l'onglet se ferme sans connexion, on cesse d'attendre.
  P.entrer = function () {
    P.erreur = '';
    var w = null;
    try { w = window.open(PONT + '?entrer=1', '_blank'); } catch (e) { /* refusé */ }
    if (!w) { P.erreur = 'onglet'; bouge(); return false; }
    fin();
    onglet = w; P.enCours = true;
    veille = setInterval(function () {
      var ferme = true;
      try { ferme = w.closed; } catch (e) { /* fermé */ }
      if (!ferme) return;
      clearInterval(veille);
      // le pont annonce la connexion juste avant que l'onglet se ferme : on lui laisse le temps d'arriver
      setTimeout(function () { if (onglet === w && P.enCours) { fin(); bouge(); } }, 1500);
    }, 700);
    bouge();
    return true;
  };
  P.annuler = function () { if (onglet) try { onglet.close(); } catch (e) { /* déjà fermé */ } fin(); bouge(); };
  P.sortir = function () { if (P.connecte) envoie({ type: 'sortir', id: ++numero }); P.connecte = false; bouge(); };
  // un temps, posé par le pont ; la réponse arrive dans P.reponses[id]
  P.poser = function (corps) { var id = ++numero; envoie({ type: 'poser', id: id, corps: corps }); return id; };
})();
