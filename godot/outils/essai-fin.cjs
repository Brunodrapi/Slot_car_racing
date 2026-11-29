// LA FIN DE COURSE EN LIGNE, pour de vrai : deux pages de la version web de Godot (un ordinateur hôte, un
// iPhone invité), un annuaire PeerJS local, un championnat de deux manches avec l'IA, en pilote automatique.
//
//   1. l'invité prend un choc : ses bosses se voient chez l'hôte ;
//   2. le premier passe la ligne : trente secondes au damier pour les autres, chez les deux ; les deux
//      humains arrivés sont classés ;
//   3. l'hôte repasse au salon pendant que l'invité regarde encore ses résultats : il ne peut pas lancer
//      (l'invité n'est plus « prêt ») ; l'invité revient, se dit prêt, et la manche 2 part avec lui ;
//   4. manche 2 : la vie de l'invité tombe à zéro en pleine course : il abandonne, l'hôte le voit en épave,
//      et il est classé DNF chez les deux ;
//   5. le championnat fini : le podium en cartes, chez l'hôte (ordinateur) et chez l'invité (iPhone).
//
//   PEER_BIN=<…>/node_modules/.bin/peerjs NODE_PATH=$(npm root -g) node godot/outils/essai-fin.cjs <recette> [sortie]
'use strict';
const http = require('http'), fs = require('fs'), path = require('path'), { spawn } = require('child_process');
const { chromium, devices } = require('playwright');
const RACINE = path.resolve(process.argv[2] || '.');
const SORTIE = path.resolve(process.argv[3] || '/tmp/grip-fin');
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
  const verifie = (quoi, vrai) => { if (!vrai) ok = false; return vrai ? 'oui' : 'NON'; };
  try {
    for (const nom of ['hote', 'invite']) {
      const reglage = nom === 'hote' ? { viewport: { width: 1100, height: 700 }, locale: 'fr-FR' } : { ...devices['iPhone 13'], locale: 'fr-FR' };
      const p = await (await nav.newContext(reglage)).newPage();
      p.on('console', (m) => { if (/SCRIPT ERROR/.test(m.text())) journal.push(`${nom} ${m.text()}`); });
      await p.addInitScript((c) => { window.SLOT_RACER_RTC = c; window.GRIP_ESSAI = []; }, rtc);
      ecrans[nom] = p;
    }
    const H = ecrans.hote, G = ecrans.invite;
    const etat = (p) => p.evaluate(() => window.gripEtat || null);
    const ordre = (p, o) => p.evaluate((x) => window.GRIP_ESSAI.push(x), o);
    const photo = (p, n) => p.screenshot({ path: path.join(SORTIE, n + '.png') }).catch(() => {});
    await Promise.all([H, G].map(async (p) => { await p.goto(URL_JEU); await attends(async () => !!(await etat(p)), 'la page démarre', 120000); }));
    note('les deux pages Godot sont prêtes');
    await ordre(H, { op: 'nom', nom: 'Hote' }); await ordre(G, { op: 'nom', nom: 'Invite' });
    await ordre(H, { op: 'ecran', nom: 'salon' }); await ordre(G, { op: 'ecran', nom: 'salon' });
    await ordre(H, { op: 'open', host: true, name: 'Hote' });
    const code = (await attends(async () => { const e = await etat(H); return e.state === 'lobby' && e.code && e; }, 'l’hôte ouvre la table')).code;
    await ordre(G, { op: 'open', host: false, code, name: 'Invite' });
    await attends(async () => (await etat(G)).members.length === 2, 'l’invité entre');
    await ordre(H, { op: 'mine', patch: { car: { modelId: 'porsche991gt3r', livree: 0 }, ready: true } });
    await ordre(G, { op: 'mine', patch: { car: { modelId: 'porsche991gt3r', livree: 1 }, ready: true } });
    await ordre(H, { op: 'table', patch: { mode: 'race', aiCount: 2, laps: 1, trackId: 'redbullring', degats: true, programme: { circuits: ['redbullring', 'redbullring'] } } });
    await attends(async () => (await etat(H)).canStart, 'l’hôte peut donner le départ');
    await ordre(H, { op: 'auto', on: true }); await ordre(G, { op: 'auto', on: true });
    await ordre(H, { op: 'start' });
    await attends(async () => (await etat(H)).state === 'playing' && (await etat(G)).state === 'playing', 'la manche 1 part');
    note(`table ${code} : manche 1 partie (deux pilotes, deux IA, dégâts)`);

    // 1. un choc, puis la vie à zéro
    await attends(async () => ((await etat(G)).course || {}).time > 8, 'huit secondes de course', 90000);
    await ordre(G, { op: 'choc', nx: 1, ny: 0, force: 6 });
    const vuChoc = await attends(async () => { const v = ((await etat(H)).course || {}).voitures || []; const c = v.find((x) => x.human === 1); return c && c.enf > 0 && c; }, 'l’hôte voit les bosses de l’invité', 15000).catch(() => null);
    note(`1. l’invité prend un choc : ses bosses se voient chez l’hôte : ${verifie('bosses', !!vuChoc)}${vuChoc ? ' (enfoncement ' + vuChoc.enf + ')' : ''}`);

    // 2. l'arrivée : le premier passe la ligne, trente secondes au damier pour les autres, chez les deux
    const reste = await attends(async () => { const c = (await etat(H)).course || {}; return c.reste > 0 && c; }, 'le premier passe la ligne', 400000);
    const resteG = await attends(async () => { const c = (await etat(G)).course || {}; return c.reste > 0 && c; }, 'l’invité voit le damier', 15000).catch(() => null);
    await photo(H, '2-hote-damier'); await photo(G, '2-invite-damier');
    note(`2. le premier passe la ligne : compte à rebours de l’arrivée ${reste.reste} s chez l’hôte : ${verifie('damier', reste.reste <= 30)}, ${resteG ? resteG.reste + ' s' : '—'} chez l’invité : ${verifie('damier invité', !!resteG && resteG.reste <= 30)}`);
    await attends(async () => /resultats/.test((await etat(H)).script), 'la manche 1 finit (l’hôte aux résultats)', 120000);
    const r1 = ((await etat(H)).course || {}).results || [];
    const deux = ['Hote', 'Invite'].map((n) => r1.find((x) => x.nom === n));
    note(`   la manche 1 finie : les deux humains arrivés et classés : ${verifie('classés', deux.every((x) => x && !x.ab))} (${deux.map((x) => x ? x.pos + 'e' : '?').join(', ')})`);

    // 3. l'hôte au salon, l'invité encore aux résultats
    await ordre(H, { op: 'suivante' });
    await attends(async () => (await etat(H)).state === 'lobby', 'l’hôte au salon');
    await ordre(H, { op: 'mine', patch: { ready: true } });
    await new Promise((r) => setTimeout(r, 4000));
    const bloque = !(await etat(H)).canStart;
    const vuG = (await etat(H)).members.find((m) => !m.isMe);
    note(`3. l’invité regarde encore ses résultats : l’hôte ne peut pas lancer : ${verifie('bloqué', bloque)} (l’invité ${vuG && vuG.ready ? 'prêt' : 'pas prêt'})`);
    await ordre(G, { op: 'retourTable' });
    await attends(async () => (await etat(G)).state === 'lobby', 'l’invité revient au salon');
    await ordre(G, { op: 'mine', patch: { ready: true } });
    await attends(async () => (await etat(H)).canStart, 'l’hôte peut lancer la manche 2', 20000);
    await ordre(H, { op: 'start' });
    const part = await attends(async () => (await etat(H)).state === 'playing' && (await etat(G)).state === 'playing', 'la manche 2 part avec l’invité', 30000).catch(() => false);
    note(`   l’invité revient, se dit prêt : la manche 2 part avec lui : ${verifie('manche 2', !!part)}`);

    // 4. manche 2 : la vie de l'invité tombe à zéro en pleine course : il abandonne, l'hôte le voit en épave
    await attends(async () => ((await etat(G)).course || {}).time > 8, 'huit secondes de la manche 2', 90000);
    await ordre(G, { op: 'abandon' });
    const vuAb = await attends(async () => { const v = ((await etat(H)).course || {}).voitures || []; const c = v.find((x) => x.human === 1); return c && c.ab && c; }, 'l’hôte voit l’abandon de l’invité', 15000).catch(() => null);
    await new Promise((r) => setTimeout(r, 1500));
    await photo(G, '4-invite-abandon'); await photo(H, '4-hote-voit-epave');
    note(`4. manche 2 : la vie de l’invité tombe à zéro : il abandonne, et l’hôte le voit en épave : ${verifie('abandon', !!vuAb)}`);
    await attends(async () => /resultats/.test((await etat(H)).script), 'la manche 2 finit (l’hôte aux résultats)', 400000);
    const rh = ((await etat(H)).course || {}).results || [];
    const rg = await attends(async () => { const r = ((await etat(G)).course || {}).results || []; return r.length && r; }, 'l’invité reçoit le classement', 30000);
    const dnfH = rh.find((x) => x.nom === 'Invite'), dnfG = rg.find((x) => x.nom === 'Invite');
    note(`   la course finie : l’invité classé DNF chez l’hôte : ${verifie('dnf hote', dnfH && dnfH.ab)} (${dnfH ? dnfH.pos + 'e' : '?'}), chez lui : ${verifie('dnf invite', dnfG && dnfG.ab)}`);
    await new Promise((r) => setTimeout(r, 2500));
    await photo(H, '5-hote-resultats'); await photo(G, '5-invite-resultats');

    // 5. le championnat de la table est fini : son podium en cartes, chez les deux
    await ordre(H, { op: 'ecran', nom: 'resultats', opts: { podium: true } }); await ordre(G, { op: 'ecran', nom: 'resultats', opts: { podium: true } });
    await new Promise((r) => setTimeout(r, 2500));
    await photo(H, '6-hote-podium'); await photo(G, '6-invite-podium');
    note('5. le championnat fini : le podium en cartes, photographié chez les deux');
    bilan.ok = ok;
  } catch (e) {
    note('ÉCHEC : ' + e.message);
    for (const [n, p] of Object.entries(ecrans)) await p.screenshot({ path: path.join(SORTIE, 'echec-' + n + '.png') }).catch(() => {});
  } finally {
    bilan.journal = journal;
    fs.writeFileSync(path.join(SORTIE, 'bilan.json'), JSON.stringify(bilan, null, 1));
    if (journal.length) console.log('journal :\n' + journal.slice(0, 20).join('\n'));
    await nav.close(); srv.close();
    if (annuaire) annuaire.kill();
    process.exit(bilan.ok ? 0 : 1);
  }
})();
