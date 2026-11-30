// La version Godot sur itch.io, de bout en bout (comme tools/e2e-itch-mondial.js pour le jeu web) :
//
//   bash godot/outils/publie-web.sh && NODE_PATH=$(npm root -g) node godot/outils/essai-itch.cjs [dossier]
//
// Rien ne sort sur le réseau : Playwright sert lui-même les VRAIES adresses — la page d'itch.io, le jeu
// Godot sur html-classic.itch.zone (essais/godot), le pont sur grip-game.github.io (itch.html), et de faux
// Google et Supabase. Sur un iPhone émulé, on vérifie que :
//   1. le jeu, dans son cadre d'itch.io, embarque le pont de la prod et n'est pas connecté ;
//   2. « Se connecter avec Google » (réglages) ouvre un onglet qui passe par Google et revient sur
//      itch.html ; la session va au pont, l'onglet se ferme, le jeu se dit connecté sans recharger ;
//   3. le jeu ne voit jamais le jeton (ni dans les messages reçus, ni dans son stockage, ni dans le pont) ;
//   4. un temps posé passe par le pont, avec le jeton (rafraîchi par le pont s'il arrive à son heure) ;
//   5. la session survit au rechargement de la page ; un tour net d'avant part de lui-même, envoyé par le
//      jeu Godot (Mondial.rattrape → le pont) ; « Se déconnecter » révoque la session.
'use strict';
const { chromium, devices } = require('playwright');
const fs = require('fs');
const path = require('path');

// GRIP_JEU : un autre dossier du jeu, par exemple celui du ZIP d'itch.io (outils/publie-prod.sh --itch)
const ROOT = path.join(__dirname, '..', '..'), JEU = process.env.GRIP_JEU ? path.resolve(process.env.GRIP_JEU) : path.join(ROOT, 'essais/godot');
const SUPA = 'https://fyaifqvghkvrydcldiup.supabase.co';
const ITCH = 'https://html-classic.itch.zone/html/1/';
const DOSSIER = process.argv[2] || '.';
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream',
  '.png': 'image/png', '.json': 'application/json', '.webp': 'image/webp', '.bin': 'application/octet-stream' };
const CORS = { 'access-control-allow-origin': '*', 'access-control-allow-headers': 'authorization, apikey, content-type', 'access-control-allow-methods': 'GET, POST, OPTIONS' };

let fautes = 0;
const dit = (ok, txt) => { if (!ok) fautes++; console.log(`  ${ok ? 'ok  ' : 'FAUX'}  ${txt}`); };
const attends = (ms) => new Promise((r) => setTimeout(r, ms));
// le bouton Réglages du menu, au téléphone
const REGLAGES = (process.env.GRIP_REGLAGES || '90,603').split(',').map(Number);

(async () => {
  const nav = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
  const ctx = await nav.newContext({ ...devices['iPhone 13'], serviceWorkers: 'block', locale: 'fr-FR' });
  const serveur = { poses: [], rafraichis: [], sorties: 0, tours: 0 };
  const page = (corps) => ({ status: 200, contentType: 'text/html', body: `<!doctype html><meta charset="utf-8">${corps}` });
  // chaque cadre note les messages qu'il reçoit : le jeu ne doit jamais recevoir de jeton
  // le jeu d'essai écrit au tableau comme le jeu publié (Mondial.publie) ; sur itch.io seulement
  await ctx.addInitScript(() => { if (/itch\.zone$/.test(location.hostname)) window.GRIP_MONDIAL_PUBLIE = 1; });
  await ctx.addInitScript(() => { window.__messages = []; addEventListener('message', (e) => { try { window.__messages.push(JSON.stringify(e.data)); } catch (_) {} }); });

  await ctx.route('https://itch.io/**', (r) => r.fulfill(page(`<meta name="viewport" content="width=device-width,initial-scale=1"><title>itch.io</title><style>html,body{margin:0;height:100%}</style>
    <iframe id="game_drop" allow="autoplay; fullscreen *; gamepad" src="${ITCH}index.html" style="position:fixed;inset:0;width:100%;height:100%;border:0"></iframe>`)));
  await ctx.route('https://html-classic.itch.zone/**', (r) => {
    const u = new URL(r.request().url());
    const f = path.join(JEU, decodeURIComponent(u.pathname.replace('/html/1/', '')) || 'index.html');
    if (!f.startsWith(JEU) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) return r.fulfill({ status: 404, body: '' });
    return r.fulfill({ status: 200, contentType: TYPES[path.extname(f)] || 'application/octet-stream', body: fs.readFileSync(f) });
  });
  await ctx.route('https://grip-game.github.io/**', (r) => {
    const u = new URL(r.request().url());
    if (u.pathname === '/itch.html') return r.fulfill({ status: 200, contentType: 'text/html', body: fs.readFileSync(path.join(ROOT, 'itch.html')) });
    if (u.pathname === '/art/interface/logo-grip.webp') return r.fulfill({ status: 200, contentType: 'image/webp', body: fs.readFileSync(path.join(ROOT, 'art/interface/logo-grip.webp')) });
    return r.fulfill({ status: 404, body: '' });
  });
  await ctx.route('https://accounts.google.com/**', (r) => r.fulfill(page(`<title>Google</title><p>faux Google</p>
    <script>setTimeout(()=>location.replace('${SUPA}/auth/v1/callback?code=c'),500)</script>`)));
  await ctx.route(SUPA + '/**', async (r) => {
    const q = r.request(), u = new URL(q.url());
    if (q.method() === 'OPTIONS') return r.fulfill({ status: 204, headers: CORS, body: '' });
    const json = (status, corps) => r.fulfill({ status, headers: { ...CORS, 'content-type': 'application/json' }, body: JSON.stringify(corps) });
    if (u.pathname === '/auth/v1/authorize') {
      serveur.retour = u.searchParams.get('redirect_to');
      return r.fulfill(page(`<script>location.replace('https://accounts.google.com/o/oauth2/v2/auth?state=s')</script>`));
    }
    if (u.pathname === '/auth/v1/callback') {
      serveur.tours++;
      const exp = Math.floor(Date.now() / 1000) + 30;   // presque à son heure : le pont la rafraîchira avant d'envoyer
      return r.fulfill(page(`<script>location.replace(${JSON.stringify(serveur.retour)}+'#access_token=JETON-ACCES-${serveur.tours}&expires_at=${exp}&expires_in=30&refresh_token=JETON-RAFR-${serveur.tours}&token_type=bearer')</script>`));
    }
    if (u.pathname === '/auth/v1/token') {
      const c = q.postDataJSON() || {};
      serveur.rafraichis.push(c.refresh_token);
      return json(200, { access_token: 'JETON-ACCES-R' + serveur.rafraichis.length, refresh_token: 'JETON-RAFR-R' + serveur.rafraichis.length, expires_in: 3600, expires_at: Math.floor(Date.now() / 1000) + 3600, token_type: 'bearer' });
    }
    if (u.pathname === '/auth/v1/logout') { serveur.sorties++; return r.fulfill({ status: 204, headers: CORS, body: '' }); }
    if (u.pathname === '/functions/v1/record') {
      serveur.poses.push({ jeton: (q.headers().authorization || '').replace(/^Bearer /, ''), origine: q.headers().origin, corps: q.postDataJSON() });
      return json(200, { ok: true });
    }
    return json(200, []);
  });

  const ouvre = async () => {
    const p = await ctx.newPage();
    p.on('pageerror', (e) => console.log('[pageerror]', e.message));
    if (process.env.GRIP_DEBUG) p.on('console', (m) => { const t = m.text(); if (!/GDExtension|webrtc|gdextension/.test(t)) console.log('[console]', t.slice(0, 200)); });
    await p.goto('https://itch.io/jeu');
    const f = p.frames().find((x) => x.url().startsWith(ITCH)) || await p.waitForEvent('framenavigated', (x) => x.url().startsWith(ITCH));
    await attends(45000);    // le moteur, sans carte graphique
    return { p, f };
  };
  const pont = (f) => f.evaluate(() => ({ actif: gripPont.actif, pret: gripPont.pret, connecte: gripPont.connecte, enCours: gripPont.enCours, erreur: gripPont.erreur }));
  const toucher = async (p, x, y, ms = 3000) => { await p.touchscreen.tap(x, y); await attends(ms); };

  try {
    console.log('\n1. dans le cadre d\'itch.io');
    let { p, f } = await ouvre();
    let e = await pont(f);
    dit(e.actif && e.pret, `le jeu (${new URL(f.url()).origin}) embarque le pont de la prod, prêt`);
    dit(!e.connecte, 'il n\'est pas connecté');

    console.log('\n2. la connexion, dans un onglet');
    await toucher(p, 195, 400, 5000);      // l'écran titre
    // au premier lancement, le nom du pilote : la saisie du navigateur (App.demandeTexte), puis « C'est parti »
    p.once('dialog', (d) => d.accept('Essai'));
    await toucher(p, 195, 400, 1500);
    await toucher(p, 195, 506, 4000);
    await p.screenshot({ path: path.join(DOSSIER, 'itch-0-menu.png') });
    await toucher(p, REGLAGES[0], REGLAGES[1], 3000);
    await p.screenshot({ path: path.join(DOSSIER, 'itch-1-reglages.png') });
    const onglet = ctx.waitForEvent('page', { timeout: 15000 }).catch(() => null);
    await toucher(p, 287, 286, 500);       // « Se connecter avec Google » (la ligne Compte des réglages)
    const o = await onglet;
    dit(!!o, 'un onglet s\'ouvre');
    for (let i = 0; i < 30 && !(await pont(f)).connecte; i++) await attends(500);
    e = await pont(f);
    dit(e.connecte && !e.enCours && !e.erreur, 'la session est au pont : le jeu se dit connecté, sans recharger');
    await attends(2500);
    dit(!o || o.isClosed(), 'l\'onglet s\'est refermé');
    await p.screenshot({ path: path.join(DOSSIER, 'itch-2-connecte.png') });

    console.log('\n3. le jeton ne passe jamais par le jeu');
    const vu = await f.evaluate(() => JSON.stringify(window.__messages) + JSON.stringify(window.gripPont) + JSON.stringify(localStorage) + JSON.stringify(sessionStorage) + document.cookie);
    dit(!/JETON/.test(vu), 'ni dans les messages reçus, ni dans le pont côté jeu, ni dans le stockage du jeu');
    const haut = await p.evaluate(() => JSON.stringify(window.__messages) + JSON.stringify(localStorage));
    dit(!/JETON/.test(haut), 'ni dans la page d\'itch.io');

    console.log('\n4. un temps, posé par le pont');
    const id = await f.evaluate(() => gripPont.poser({ circuit: 'monza', voiture: 'porsche991gt3r', temps: 101.5, pilote: 'Pilote' }));
    for (let i = 0; i < 20 && !serveur.poses.length; i++) await attends(500);
    const pose = serveur.poses[0] || {};
    dit(serveur.poses.length === 1 && /^JETON-ACCES-R/.test(pose.jeton) && pose.origine === 'https://grip-game.github.io', `posé par le pont, avec le jeton rafraîchi (${pose.jeton}, depuis ${pose.origine})`);
    const rep = await f.evaluate((n) => gripPont.reponses[n], id);
    dit(rep && rep.ok === true, 'le jeu reçoit la réponse du serveur des records');

    console.log('\n5. rechargement, puis déconnexion');
    // le jeu écrit lui-même sa sauvegarde (le son, touché dans les réglages), avec ses dossiers
    await toucher(p, 268, 336, 1500);
    await toucher(p, 268, 336, 4000);
    // un tour net d'avant la connexion, glissé dans les sauvegardes du jeu (user://grip.json, dans la base du site)
    const glisse = await f.evaluate(() => new Promise((ok) => {
      const q = indexedDB.open('/userfs');
      q.onsuccess = () => {
        const st = q.result.transaction('FILE_DATA', 'readwrite').objectStore('FILE_DATA');
        const cle = '/userfs/godot/app_userdata/GRIP/grip.json';
        const g = st.get(cle);
        g.onsuccess = () => {
          const v = g.result;
          if (!v || !v.contents) return ok('pas de sauvegarde');
          const r = JSON.parse(new TextDecoder().decode(v.contents));
          r.recordsNets = Object.assign(r.recordsNets || {}, { 'monza/porsche991gt3r': 98.765 });
          r.nom = 'Pilote';
          v.contents = new TextEncoder().encode(JSON.stringify(r));
          v.timestamp = new Date();
          st.put(v, cle).onsuccess = () => ok('ok');
        };
      };
      q.onerror = () => ok('base introuvable');
    }));
    dit(/^ok/.test(glisse), `un tour net glissé dans les sauvegardes (${glisse})`);
    if (process.env.GRIP_DEBUG) console.log('   base :', JSON.stringify(await f.evaluate(() => new Promise((ok) => { const q = indexedDB.open('/userfs'); q.onsuccess = () => { const r = q.result.transaction('FILE_DATA').objectStore('FILE_DATA').getAllKeys(); r.onsuccess = () => ok(r.result.filter((k) => !/shader_cache/.test(k))); }; }))));
    await p.close();
    ({ p, f } = await ouvre());
    for (let i = 0; i < 20 && !(await pont(f)).connecte; i++) await attends(500);
    dit((await pont(f)).connecte, 'après rechargement, le jeu est toujours connecté (la session est dans le pont)');
    for (let i = 0; i < 30 && serveur.poses.length < 2; i++) await attends(500);
    const p2 = serveur.poses[1] || {};
    dit(serveur.poses.length === 2 && p2.corps && p2.corps.circuit === 'monza' && Math.abs(p2.corps.temps - 98.765) < 1e-6 && /^JETON-ACCES/.test(p2.jeton),
      `le jeu Godot envoie de lui-même le tour d'avant, par le pont (${JSON.stringify(p2.corps || {})})`);
    await toucher(p, 195, 400, 5000);
    await toucher(p, REGLAGES[0], REGLAGES[1], 3000);
    await toucher(p, 287, 286, 3000);      // « Connecté à Google · Se déconnecter »
    e = await pont(f);
    dit(!e.connecte && serveur.sorties === 1, '« Se déconnecter » : le pont révoque la session');
    await p.screenshot({ path: path.join(DOSSIER, 'itch-3-deconnecte.png') });
  } catch (err) {
    fautes++;
    console.log('ERREUR', err.message);
  }
  console.log(fautes ? `\n${fautes} FAUTE(S)` : '\nTOUT EST BON');
  await nav.close();
  process.exit(fautes ? 1 : 0);
})();
