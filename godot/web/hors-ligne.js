// LE JEU HORS LIGNE, côté page (scripts/hors_ligne.gd le pilote). outils/publie-web.sh pose ce script
// dans index.html, avec window.GRIP_HORS_LIGNE : le nom du cache du service worker de Godot (une
// version, un cache), les fichiers du moteur et leurs tailles, les décors des circuits et les leurs.
// Le moteur va dans ce cache : le service worker l'y trouve, et la page démarre sans réseau. La marque
// « grip-hors-ligne » y dit que le joueur a accepté : sans elle, le service worker n'y range pas le moteur
// de lui-même (rien ne se télécharge sans accord, comme dans le jeu web), et il la reporte d'une
// version à la suivante.
// Les décors des circuits vont dans un cache à part, « GRIP-decors », que les versions se passent : le
// service worker y range aussi ceux qu'une course reçoit, et les y reprend (outils/publie-web.sh).
// Avant, Godot les gardait dans ses sauvegardes (user://), que le navigateur recharge en mémoire à
// chaque ouverture : 66 Mo de plus, tout le temps, pour les quatorze.
(function () {
  'use strict';
  var M = window.GRIP_HORS_LIGNE || null;
  var HL = window.gripHL = { verifie: false, sw: false, manque: [], decorsManquants: [], octets: 0, fait: 0, fini: false, erreur: '' };
  var MARQUE = 'grip-hors-ligne';
  var DECORS = 'GRIP-decors';
  function possible() { return !!M && window.isSecureContext && 'serviceWorker' in navigator && typeof caches !== 'undefined'; }
  // les trois fichiers d'un décor, à l'adresse exacte que Godot demande (Decor.telecharge, ?v= d'une révision)
  function fichiersDecor(id) {
    var v = M.revisions && M.revisions[id] ? '?v=' + M.revisions[id] : '';
    return ['json', 'png', 'bin'].map(function (x) { return new URL('decors/' + id + '-decor.' + x + v, window.GRIP_DECORS ? new URL(window.GRIP_DECORS, location.href).href : location.href).href; });
  }

  // ce qui manque : du moteur dans le cache de cette version, des décors dans le leur
  HL.verifier = function () {
    HL.verifie = false;
    if (!possible()) { HL.sw = false; HL.verifie = true; return; }
    HL.sw = true;
    var ids = Object.keys(M.decors || {});
    caches.open(M.cache).then(function (c) {
      return Promise.all(Object.keys(M.moteur).map(function (f) { return c.match(f).then(function (r) { return r ? '' : f; }); }));
    }).then(function (l) { HL.manque = l.filter(Boolean); }, function () { HL.manque = Object.keys(M.moteur); })
      .then(function () { return caches.open(DECORS); })
      .then(function (c) {
        return Promise.all(ids.map(function (id) {
          return Promise.all(fichiersDecor(id).map(function (u) { return c.match(u); })).then(function (r) { return r.every(Boolean) ? '' : id; });
        }));
      }).then(function (l) { HL.decorsManquants = l.filter(Boolean); }, function () { HL.decorsManquants = ids; })
      .then(function () {
        HL.octets = HL.manque.reduce(function (n, f) { return n + M.moteur[f]; }, 0)
          + HL.decorsManquants.reduce(function (n, id) { return n + M.decors[id]; }, 0);
        HL.verifie = true;
      });
  };

  // un fichier, en comptant les octets reçus, rangé dans un cache
  async function range(c, url, cle) {
    var r = await fetch(url, { cache: 'no-cache' });
    if (!r.ok || !r.body) throw new Error(url + ' : HTTP ' + r.status);
    var lecteur = r.body.getReader(), morceaux = [];
    for (;;) {
      var m = await lecteur.read();
      if (m.done) break;
      morceaux.push(m.value);
      HL.fait += m.value.length;
    }
    var type = r.headers.get('content-type') || 'application/octet-stream';
    await c.put(cle || url, new Response(new Blob(morceaux, { type: type }), { headers: { 'content-type': type } }));
  }

  // le moteur, fichier par fichier, en comptant les octets reçus (le service worker, s'il tient la page,
  // revérifie chaque fichier sur le réseau : jamais un moteur d'une version mêlé à celui d'une autre)
  HL.telecharger = function () {
    HL.fini = false; HL.erreur = ''; HL.fait = 0;
    try { if (navigator.storage && navigator.storage.persist) navigator.storage.persist(); } catch (e) { /* le navigateur décide */ }
    (async function () {
      var c = await caches.open(M.cache);
      await c.put(MARQUE, new Response('1'));
      for (var i = 0; i < HL.manque.length; i++) await range(c, HL.manque[i]);
      var d = await caches.open(DECORS);
      for (var j = 0; j < HL.decorsManquants.length; j++) {
        var urls = fichiersDecor(HL.decorsManquants[j]);
        for (var k = 0; k < urls.length; k++) await range(d, urls[k]);
      }
    })().then(function () { HL.fini = true; }, function (e) { HL.erreur = String((e && e.message) || e); HL.fini = true; });
  };

  // supprimer : la marque, le moteur et les décors (la page d'erreur hors ligne de Godot reste)
  HL.supprimer = function () {
    HL.fini = false;
    if (!possible()) { HL.fini = true; return; }
    caches.open(M.cache).then(function (c) {
      return Promise.all([MARQUE].concat(M.lourds).map(function (f) { return c.delete(f); }));
    }).then(function () { return caches.delete(DECORS); })
      .then(function () { HL.fini = true; }, function () { HL.fini = true; });
  };
})();
