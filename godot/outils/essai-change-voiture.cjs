// CHANGER DE VOITURE ENTRE DEUX COURSES, À LA MÊME TABLE : deux pages de la version web de Godot (un hôte
// sur ordinateur, un invité sur ordinateur ou sur iPhone), un annuaire PeerJS local, deux courses d'un tour
// sans IA, en pilote automatique.
//
//   1. course 1 : l'hôte court en voiture A, l'invité en voiture B ; chaque écran les voit ainsi ;
//   2. retour au salon, sans quitter la table : l'hôte prend la voiture C, l'invité la voiture D ;
//   3. course 2 : sur les deux écrans, l'hôte est en C et l'invité en D (« Les autres joueurs me voient
//      toujours avec mon ancienne voiture », Bruno, décembre 2026 : l'invité courait la course 2 sur la
//      grille de la course 1, que l'hôte gardait dans sa présence — Net.post).
//
// GRIP_INVITE=iphone : l'invité sur iPhone (le salon du téléphone, où sa voiture change par l'ordre du banc).
// GRIP_CHANGE=ordre : les voitures changent par l'ordre du banc (« mine ») ; sinon par l'écran, comme au doigt
// (la carte de la voiture au paddock du salon).
//
//   PEER_BIN=<…>/node_modules/.bin/peerjs NODE_PATH=$(npm root -g) node godot/outils/essai-change-voiture.cjs <recette> [sortie]
'use strict';
const http = require('http'), fs = require('fs'), path = require('path'), { spawn } = require('child_process');
const { chromium, devices } = require('playwright');
const RACINE = path.resolve(process.argv[2] || '.');
const SORTIE = path.resolve(process.argv[3] || '/tmp/grip-change-voiture');
const IPHONE = process.env.GRIP_INVITE === 'iphone';
const PAR_ORDRE = process.env.GRIP_CHANGE === 'ordre';
fs.mkdirSync(SORTIE, { recursive: true });
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.json': 'application/json', '.webp': 'image/webp' };
const attends = async (fn, quoi, ms = 60000) => {
  const fin = Date.now() + ms;
  for (;;) {
    const v = await fn().catch(() => null);
    if (v) return v;
    if (Date.now() > fin) throw new Error('délai dépassé : ' + quoi);
    await new Promise((r) => setTimeout(r, 300));
  }
};
// course 1, puis course 2 : [hôte, invité]
const AVANT = ['porsche991gt3r', 'ferrari488gt3'], APRES = ['huracangt3', 'amggt3'];

(async () => {
  let annuaire = null;
  if (process.env.PEER_BIN) {
    annuaire = spawn(process.env.PEER_BIN, ['--port', '9000', '--host', '127.0.0.1'], { stdio: 'ignore' });
    await new Promise((r) => setTimeout(r, 1500));
  }
  const srv = http.createServer((q, s) => {
    const u = decodeURIComponent(q.url.split('?')[0]);
    const f = path.join(RACINE, u);
    if (!f.startsWith(RACINE) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { s.writeHead(404); return s.end(); }
    s.writeHead(200, { 'Content-Type': TYPES[path.extname(f)] || 'application/octet-stream' });
    fs.createReadStream(f).pipe(s);
  });
  await new Promise((r) => srv.listen(0, '127.0.0.1', r));
  const URL_JEU = `http://127.0.0.1:${srv.address().port}/essais/godot/index.html`;
  const rtc = { peer: { host: '127.0.0.1', port: 9000, path: '/', secure: false, config: { iceServers: [] } } };
  const nav = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
    '--disable-features=WebRtcHideLocalIpsWithMdns', '--autoplay-policy=no-user-gesture-required'] });
  const bilan = { etapes: [], ok: false };
  const note = (m) => { console.log(m); bilan.etapes.push(m); };
  const journal = [];
  const ecrans = {};
  let ok = true;
  const verifie = (vrai) => { if (!vrai) ok = false; return vrai ? 'oui' : 'NON'; };
  try {
    for (const nom of ['hote', 'invite']) {
      const reglage = nom === 'invite' && IPHONE ? { ...devices['iPhone 13'], locale: 'fr-FR' } : { viewport: { width: 1100, height: 700 }, locale: 'fr-FR' };
      const p = await (await nav.newContext(reglage)).newPage();
      p.on('console', (m) => { if (/SCRIPT ERROR/.test(m.text())) journal.push(`${nom} ${m.text()}`); });
      await p.addInitScript((c) => { window.SLOT_RACER_RTC = c; window.GRIP_ESSAI = []; }, rtc);
      ecrans[nom] = p;
    }
    const H = ecrans.hote, G = ecrans.invite;
    const etat = (p) => p.evaluate(() => window.gripEtat || null);
    const ordre = (p, o) => p.evaluate((x) => window.GRIP_ESSAI.push(x), o);
    const photo = (p, n) => p.screenshot({ path: path.join(SORTIE, n + '.png') }).catch(() => {});
    // les voitures des deux humains (human 0 : l'hôte, 1 : l'invité) dans la course d'un écran
    const humains = async (p) => {
      const v = ((await etat(p)).course || {}).voitures || [];
      const h = [0, 1].map((i) => (v.find((x) => x.human === i) || {}).modele);
      return h.every(Boolean) && h;
    };
    // la course de chaque écran, comparée à ce qu'on attend
    const controle = async (attendu) => {
      const vus = await attends(async () => { const h = await humains(H), g = await humains(G); return h && g && { h, g }; }, 'les deux courses tournent');
      const juste = (x) => x[0] === attendu[0] && x[1] === attendu[1];
      return { texte: `chez l’hôte : hôte en ${vus.h[0]}, invité en ${vus.h[1]} ; chez l’invité : hôte en ${vus.g[0]}, invité en ${vus.g[1]}`, ok: juste(vus.h) && juste(vus.g) };
    };
    const prend = async (p, id) => {
      if (PAR_ORDRE || (p === G && IPHONE)) {
        await ordre(p, { op: 'voiture', id });
        await ordre(p, { op: 'mine', patch: { car: { modelId: id, livree: 0 } } });
      } else await ordre(p, { op: 'clic', cle: 'voiture-' + id });
    };
    await Promise.all([H, G].map(async (p) => { await p.goto(URL_JEU); await attends(async () => !!(await etat(p)), 'la page démarre', 120000); }));
    note('les deux pages Godot sont prêtes' + (IPHONE ? ' (invité sur iPhone)' : '') + (PAR_ORDRE ? ', voitures changées par ordre' : ', voitures changées à l’écran'));
    await ordre(H, { op: 'nom', nom: 'Hote' }); await ordre(G, { op: 'nom', nom: 'Invite' });
    await ordre(H, { op: 'voiture', id: AVANT[0] }); await ordre(G, { op: 'voiture', id: AVANT[1] });
    await ordre(H, { op: 'ecran', nom: 'salon' }); await ordre(G, { op: 'ecran', nom: 'salon' });
    await ordre(H, { op: 'open', host: true, name: 'Hote' });
    const code = (await attends(async () => { const e = await etat(H); return e.state === 'lobby' && e.code && e; }, 'l’hôte ouvre la table')).code;
    await ordre(G, { op: 'open', host: false, code, name: 'Invite' });
    await attends(async () => (await etat(G)).members.length === 2 && (await etat(H)).members.length === 2, 'l’invité entre');
    await ordre(H, { op: 'table', patch: { mode: 'race', aiCount: 0, laps: 1, trackId: 'redbullring', programme: {} } });
    // ce que fait le salon en ouvrant la table (Salon._ouvre) : la voiture des réglages part avec sa livrée
    await ordre(H, { op: 'mine', patch: { car: { modelId: AVANT[0], livree: 0 }, ready: true } });
    await ordre(G, { op: 'mine', patch: { car: { modelId: AVANT[1], livree: 0 }, ready: true } });
    await attends(async () => (await etat(H)).canStart, 'l’hôte peut donner le départ');
    await ordre(H, { op: 'auto', on: true }); await ordre(G, { op: 'auto', on: true });
    await ordre(H, { op: 'start' });
    await attends(async () => (await etat(H)).state === 'playing' && (await etat(G)).state === 'playing', 'la course 1 part');
    const c1 = await controle(AVANT);
    await new Promise((r) => setTimeout(r, 4000));
    await photo(H, '1-hote'); await photo(G, '1-invite');
    note(`1. course 1 (table ${code}), ${c1.texte} : ${verifie(c1.ok)}`);

    await attends(async () => /resultats/.test((await etat(H)).script) && /resultats/.test((await etat(G)).script), 'la course 1 finit', 400000);
    await ordre(H, { op: 'retourTable' }); await ordre(G, { op: 'retourTable' });
    await attends(async () => (await etat(H)).state === 'lobby' && (await etat(G)).state === 'lobby', 'tout le monde au salon');
    await new Promise((r) => setTimeout(r, 1500));
    await prend(H, APRES[0]); await prend(G, APRES[1]);
    await new Promise((r) => setTimeout(r, 1500));
    await photo(H, '2-hote-salon'); await photo(G, '2-invite-salon');
    await ordre(G, { op: 'mine', patch: { ready: true } });
    const vus = await attends(async () => {
      const mh = (await etat(H)).members, mg = (await etat(G)).members;
      const car = (m, moi) => ((m.find((x) => x.isMe === moi) || {}).car || {}).modelId;
      return car(mh, true) === APRES[0] && car(mh, false) === APRES[1] && car(mg, false) === APRES[0] && car(mg, true) === APRES[1];
    }, 'chacun voit les nouvelles voitures au salon', 20000).catch(() => false);
    const reglages = [(await etat(H)).voiture, (await etat(G)).voiture];
    note(`2. au salon : l’hôte prend ${reglages[0]}, l’invité ${reglages[1]} ; chacun voit les deux nouvelles voitures : ${verifie(vus && reglages[0] === APRES[0] && reglages[1] === APRES[1])}`);
    await attends(async () => (await etat(H)).canStart, 'l’hôte peut lancer la course 2', 30000);
    await ordre(H, { op: 'start' });
    await attends(async () => (await etat(H)).state === 'playing' && (await etat(G)).state === 'playing', 'la course 2 part');
    const c2 = await controle(APRES);
    await new Promise((r) => setTimeout(r, 4000));
    await photo(H, '3-hote'); await photo(G, '3-invite');
    note(`3. course 2, ${c2.texte} : ${verifie(c2.ok)}`);
    bilan.ok = ok;
  } catch (e) {
    note('ÉCHEC : ' + e.message);
    for (const [n, p] of Object.entries(ecrans)) await p.screenshot({ path: path.join(SORTIE, 'echec-' + n + '.png') }).catch(() => {});
  } finally {
    bilan.journal = journal;
    fs.writeFileSync(path.join(SORTIE, 'bilan.json'), JSON.stringify(bilan, null, 1));
    if (journal.length) console.log('journal :\n' + journal.slice(0, 20).join('\n'));
    console.log(bilan.ok ? 'CHANGEMENT DE VOITURE OK' : 'CHANGEMENT DE VOITURE : ÉCHEC');
    await nav.close(); srv.close();
    if (annuaire) annuaire.kill();
    process.exit(bilan.ok ? 0 : 1);
  }
})();
