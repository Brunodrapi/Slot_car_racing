// LA TABLE QUI REVIENT, pour de vrai : deux pages de la version web de Godot (un hôte, un invité) dans
// Chromium, un annuaire PeerJS local, un championnat de deux manches en duel, et des pages qui rechargent.
//
//   1. l'invité recharge en pleine course : il revient à la table (même identité, même voiture) et
//      attend la suivante ; la course finit sans lui ; l'hôte passe à la manche 2, et peut la lancer ;
//   2. l'hôte recharge au salon : il rouvre la même table avec son championnat ; l'invité, qui ne le
//      voyait plus, revient seul ; la manche 2 part.
//
//   (cd <dossier> && npm install peer@1.0.2)                 # l'annuaire PeerJS, une fois
//   PEER_BIN=<dossier>/node_modules/.bin/peerjs NODE_PATH=$(npm root -g) node godot/outils/essai-reprise.cjs <recette> [sortie]
//
// <recette> : la racine du dépôt (la page est essais/godot/index.html, publiée par publie-web.sh).
'use strict';
const http = require('http'), fs = require('fs'), path = require('path'), { spawn } = require('child_process');
const { chromium, devices } = require('playwright');
const RACINE = path.resolve(process.argv[2] || '.');
const SORTIE = path.resolve(process.argv[3] || '/tmp/grip-reprise');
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
  try {
    for (const nom of ['hote', 'invite']) {
      // l'hôte sur un ordinateur, l'invité sur un iPhone (les deux salons)
      const reglage = nom === 'hote' ? { viewport: { width: 1100, height: 700 }, locale: 'fr-FR' } : { ...devices['iPhone 13'], locale: 'fr-FR' };
      const p = await (await nav.newContext(reglage)).newPage();
      p.on('pageerror', (e) => journal.push(`${nom} ERREUR ${e.message}`));
      p.on('console', (m) => { if (/SCRIPT ERROR|USER SCRIPT ERROR/.test(m.text())) journal.push(`${nom} ${m.text()}`); });
      await p.addInitScript((c) => { window.SLOT_RACER_RTC = c; window.GRIP_ESSAI = []; }, rtc);
      ecrans[nom] = p;
    }
    const H = ecrans.hote, G = ecrans.invite;
    const etat = (p) => p.evaluate(() => window.gripEtat || null);
    const ordre = (p, o) => p.evaluate((x) => window.GRIP_ESSAI.push(x), o);
    const demarre = async (p) => { await p.goto(URL_JEU); await attends(async () => !!(await etat(p)), 'la page démarre', 120000); };
    const photo = (p, n) => p.screenshot({ path: path.join(SORTIE, n + '.png') }).catch(() => {});
    await Promise.all([demarre(H), demarre(G)]);
    note('les deux pages Godot sont prêtes');

    // la table, et un championnat de deux manches en duel
    await ordre(H, { op: 'nom', nom: 'Hote' }); await ordre(G, { op: 'nom', nom: 'Invite' });
    await ordre(H, { op: 'ecran', nom: 'salon' }); await ordre(G, { op: 'ecran', nom: 'salon' });
    await ordre(H, { op: 'open', host: true, name: 'Hote' });
    const code = (await attends(async () => { const e = await etat(H); return e.state === 'lobby' && e.code && e; }, 'l’hôte ouvre la table')).code;
    await ordre(G, { op: 'open', host: false, code, name: 'Invite' });
    await attends(async () => (await etat(G)).members.length === 2, 'l’invité entre');
    await ordre(G, { op: 'mine', patch: { car: { modelId: 'porsche991gt3r', livree: 1 }, ready: true } });
    await ordre(H, { op: 'mine', patch: { car: { modelId: 'porsche991gt3r', livree: 0 }, ready: true } });
    await ordre(H, { op: 'table', patch: { mode: 'race', aiCount: 0, laps: 1, trackId: 'redbullring', programme: { circuits: ['redbullring', 'redbullring'] } } });
    await attends(async () => (await etat(H)).canStart, 'l’hôte peut donner le départ');
    const pidG = (await etat(G)).pid;
    note(`table ${code} : l’hôte et l’invité (identité ${pidG}), championnat de deux manches`);
    await ordre(H, { op: 'auto', on: true }); await ordre(G, { op: 'auto', on: true });
    await ordre(H, { op: 'start' });
    await attends(async () => (await etat(H)).state === 'playing' && (await etat(G)).state === 'playing', 'la manche 1 part');
    note('manche 1 : partie');

    // 1. l'invité recharge en pleine course
    await attends(async () => ((await etat(H)).course || {}).time > 8, 'huit secondes de course', 90000);
    await G.reload();
    await attends(async () => !!(await etat(G)), 'l’invité redémarre', 120000);
    const g1 = await attends(async () => { const e = await etat(G); return e.state === 'lobby' && e.members.length === 2 && e.avis === 'courseEnCours' && e; }, 'l’invité revient à la table', 120000);
    await photo(G, '1-invite-revenu');
    note(`1. l’invité a rechargé en pleine course : il revient à la table ${g1.code}, même identité : ${g1.pid === pidG ? 'oui' : 'NON (' + g1.pid + ')'} ; il attend la suivante (« ${g1.avis} »), écran ${g1.script}`);
    const vuParH = (await etat(H)).members.find((m) => !m.isMe);
    note(`   l’hôte, toujours en course, le voit revenu : ${vuParH && vuParH.pid === pidG ? 'oui' : 'NON'}`);
    await attends(async () => /resultats/.test((await etat(H)).script), 'la manche 1 finit (l’hôte aux résultats)', 300000);
    note('   la manche 1 finit sans lui');
    await ordre(H, { op: 'suivante' });
    const h2 = await attends(async () => { const e = await etat(H); return e.state === 'lobby' && e.settings.championnat && e; }, 'l’hôte passe à la manche 2');
    // au salon, chacun repasse « pas prêt » (Net.backToLobby) : les deux se remettent prêts
    await ordre(H, { op: 'mine', patch: { ready: true } });
    await ordre(G, { op: 'mine', patch: { ready: true } });
    const h2b = await attends(async () => { const e = await etat(H); return e.canStart && e; }, 'l’hôte peut lancer la manche 2', 30000).catch(() => null);
    note(`   l’hôte au salon, manche ${h2.settings.championnat.index + 1}/${h2.settings.championnat.manches.length} ; il peut la lancer avec l’invité revenu : ${h2b ? 'oui' : 'NON'}`);
    if (!h2b) {
      const e = await etat(H);
      note('   grille du championnat : ' + JSON.stringify(e.settings.championnat.pilotes) + ' · à la table : ' + JSON.stringify(e.members.map((m) => [m.pid, m.car, m.ready, m.protocol])));
      throw new Error('la grille du championnat ne reconnaît pas l’invité revenu');
    }

    // 2. l'hôte recharge au salon
    const avant = (await etat(H)).settings.championnat;
    await H.reload();
    const g2 = await attends(async () => { const e = await etat(G); return e.reprise && e.reprise.code && e; }, 'l’invité voit l’hôte parti', 60000);
    await photo(G, '2-invite-attend');
    note(`2. l’hôte a rechargé : l’invité l’attend (« ${g2.reprise.motif} », essai ${g2.reprise.essais})`);
    await attends(async () => !!(await etat(H)), 'l’hôte redémarre', 120000);
    const h3 = await attends(async () => { const e = await etat(H); return e.state === 'lobby' && e.members.length === 2 && e; }, 'l’hôte rouvre et l’invité revient', 180000);
    const g3 = await etat(G);
    await photo(H, '3-hote-revenu');
    const meme = JSON.stringify(h3.settings.championnat) === JSON.stringify(avant);
    note(`   l’hôte rouvre la table ${h3.code} (${h3.code === code ? 'même code' : 'AUTRE CODE'}) ; championnat repris à l’identique : ${meme ? 'oui' : 'NON'} (manche ${h3.settings.championnat.index + 1})`);
    note(`   l’invité est revenu seul : ${g3.state === 'lobby' && !g3.reprise.code ? 'oui' : 'NON'}, même identité : ${g3.pid === pidG ? 'oui' : 'NON'}`);
    await ordre(G, { op: 'mine', patch: { ready: true } });
    await attends(async () => (await etat(H)).canStart, 'l’hôte peut lancer la manche 2', 30000);
    await ordre(H, { op: 'start' });
    await attends(async () => (await etat(H)).state === 'playing' && (await etat(G)).state === 'playing', 'la manche 2 part');
    await new Promise((r) => setTimeout(r, 6000));
    await photo(G, '4-manche-2');
    note('   la manche 2 part, les deux pilotes en piste');
    bilan.ok = meme && g1.pid === pidG && g3.pid === pidG;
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
