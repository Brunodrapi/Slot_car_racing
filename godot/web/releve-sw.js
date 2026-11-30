/* GRIP — LA RELÈVE DE L'ANCIEN JEU WEB, publiée en prod sous le nom sw.js (outils/publie-prod.sh).

Jusqu'à la 0.56.4, la prod (grip-game.github.io) était le jeu web : chaque visite inscrivait son service
worker, sw.js, à la racine du site, et ceux qui avaient téléchargé le jeu pour jouer hors ligne avaient
toute la page dans son cache (« slotless-pwa:… »), qu'il leur resservait à chaque ouverture. Depuis la
0.57.8, la racine du site est la version Godot. Le navigateur revérifie sw.js à chaque visite : il reçoit
ce fichier-ci, différent, l'installe, et l'ancien service worker s'en va.

Celui-ci n'intercepte rien (pas de « fetch ») : tout va au réseau, donc à la page Godot, qui inscrit son
propre service worker (index.service.worker.js) à la même adresse et le remplace. Il fait le ménage DÈS
SON INSTALLATION, sans attendre d'être activé : l'activation attend que l'ancien service worker ait fini ses
événements en cours, et Chrome ne les coupe qu'au bout de cinq minutes (mesuré : cinq minutes sur la page
de l'ancien jeu). Il efface les caches de l'ancien jeu web ; s'il y en avait, la page ouverte est l'ancien
jeu sorti du cache : il lui envoie le message de l'ancien jeu « mise à jour prête » (js/maj.js), qui la
recharge dès qu'on est à l'affiche ou au menu, et sans son cache, l'ancien service worker va chercher la
page sur le réseau : c'est la page Godot qui arrive. Activé, il recommence (et recharge lui-même les pages
restées sur l'ancien jeu). */
'use strict';
const ANCIENS = (k) => k.startsWith('slotless-pwa:') || /^grip-0\./.test(k);
async function menage() {
  const vieux = (await caches.keys()).filter(ANCIENS);
  for (const k of vieux) await caches.delete(k);
  return vieux.length > 0;
}
self.addEventListener('install', (e) => {
  self.skipWaiting();
  e.waitUntil((async () => {
    if (!await menage()) return;
    for (const c of await self.clients.matchAll({ type: 'window', includeUncontrolled: true })) c.postMessage({ type: 'pret', premiere: false });
  })());
});
self.addEventListener('activate', (e) => {
  e.waitUntil((async () => {
    const vieux = await menage();
    await self.clients.claim();
    if (!vieux) return;
    for (const c of await self.clients.matchAll({ type: 'window' })) {
      try { await c.navigate(c.url); } catch (_) { /* une page d'un autre service worker : elle est déjà la bonne */ }
    }
  })());
});
