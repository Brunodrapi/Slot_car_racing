// LE SPECTATEUR ET LE CHAMPIONNAT EN LIGNE, pour de vrai : trois pages de la version web de Godot (un
// ordinateur hôte, un iPhone invité, un ordinateur spectateur), un annuaire PeerJS local, un championnat d'un
// circuit — essais libres d'une minute, puis la course —, en pilote automatique.
//
//   1. le spectateur arrive pendant les essais : il entre dans la séance en cours, et la voit rouler, avec
//      l'horloge de la séance (son nom, le temps qui reste, le même que chez l'hôte) ;
//   2. la fin des essais : aucun point chez personne (l'invité se reclasse à chaque paquet de l'hôte : il
//      recevait les points d'une course) ;
//   3. l'hôte revient à la table : le spectateur le suit de lui-même, puis dans la course ; l'hôte, lui,
//      est prêt d'office (il n'a pas de bouton Prêt, Départ le vaut) ;
//   4. la course : des points, les mêmes chez l'hôte et l'invité, et le même classement du championnat sur
//      les trois écrans (les égalités départagées partout de la même façon).
//
//   PEER_BIN=<…>/node_modules/.bin/peerjs NODE_PATH=$(npm root -g) node godot/outils/essai-spectateur.cjs <recette> [sortie]
'use strict';
const http = require('http'), fs = require('fs'), path = require('path'), { spawn } = require('child_process');
const { chromium, devices } = require('playwright');
const RACINE = path.resolve(process.argv[2] || '.');
const SORTIE = path.resolve(process.argv[3] || '/tmp/grip-spectateur');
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
    const reglages = { hote: { viewport: { width: 1100, height: 700 }, locale: 'fr-FR' }, invite: { ...devices['iPhone 13'], locale: 'fr-FR' },
      spect: { viewport: { width: 1000, height: 640 }, locale: 'fr-FR' } };
    for (const nom of ['hote', 'invite', 'spect']) {
      const p = await (await nav.newContext(reglages[nom])).newPage();
      p.on('console', (m) => { if (/SCRIPT ERROR/.test(m.text())) journal.push(`${nom} ${m.text()}`); });
      await p.addInitScript((c) => { window.SLOT_RACER_RTC = c; window.GRIP_ESSAI = []; }, rtc);
      ecrans[nom] = p;
    }
    const H = ecrans.hote, G = ecrans.invite, S = ecrans.spect;
    const etat = (p) => p.evaluate(() => window.gripEtat || null);
    const ordre = (p, o) => p.evaluate((x) => window.GRIP_ESSAI.push(x), o);
    const photo = (p, n) => p.screenshot({ path: path.join(SORTIE, n + '.png') }).catch(() => {});
    await Promise.all([H, G, S].map(async (p) => { await p.goto(URL_JEU); await attends(async () => !!(await etat(p)), 'la page démarre', 120000); }));
    note('les trois pages Godot sont prêtes (hôte PC, invité iPhone, spectateur PC)');
    await ordre(H, { op: 'nom', nom: 'Hote' }); await ordre(G, { op: 'nom', nom: 'Invite' }); await ordre(S, { op: 'nom', nom: 'Spect' });
    for (const p of [H, G, S]) await ordre(p, { op: 'ecran', nom: 'salon' });
    await ordre(H, { op: 'open', host: true, name: 'Hote' });
    const code = (await attends(async () => { const e = await etat(H); return e.state === 'lobby' && e.code && e; }, 'l’hôte ouvre la table')).code;
    await ordre(G, { op: 'open', host: false, code, name: 'Invite' });
    await attends(async () => (await etat(G)).members.length === 2, 'l’invité entre');
    await ordre(H, { op: 'mine', patch: { car: { modelId: 'porsche991gt3r', livree: 0 }, ready: true } });
    await ordre(G, { op: 'mine', patch: { car: { modelId: 'porsche991gt3r', livree: 1 }, ready: true } });
    await ordre(H, { op: 'table', patch: { mode: 'race', aiCount: 1, laps: 1, trackId: 'redbullring', programme: { essais: 1, circuits: ['redbullring'] } } });
    await attends(async () => (await etat(H)).canStart, 'l’hôte peut donner le départ');
    for (const p of [H, G, S]) await ordre(p, { op: 'auto', on: true });
    await ordre(H, { op: 'start' });
    await attends(async () => (await etat(H)).state === 'playing' && (await etat(G)).state === 'playing', 'les essais libres partent');
    note(`table ${code} : championnat d'un circuit, essais libres d'une minute puis la course`);

    // 1. un spectateur arrive pendant les essais : il entre dans la séance en cours
    await attends(async () => ((await etat(H)).course || {}).time > 8, 'huit secondes d’essais', 90000);
    await ordre(S, { op: 'open', host: false, code, name: 'Spect', spectator: true });
    const dedans = await attends(async () => { const e = await etat(S); return e.state === 'playing' && e.course && e.course.spectateur && e; }, 'le spectateur entre dans la séance', 30000).catch(() => null);
    let bouge = false;
    if (dedans) {
      const a = ((await etat(S)).course.voitures || []).map((v) => v.s);
      await new Promise((r) => setTimeout(r, 3000));
      const b = ((await etat(S)).course.voitures || []).map((v) => v.s);
      bouge = a.some((x, i) => Math.abs(x - b[i]) > 5);
    }
    // son horloge : celle de la séance de l'hôte (le temps qui reste), pas un temps parti de son arrivée
    const [eh, es] = await Promise.all([etat(H), etat(S)]);
    const ecartT = Math.abs(((eh.course || {}).time || 0) - ((es.course || {}).time || 0));
    note(`   son horloge « ${es.horloge || '—'} » ; son temps ${(((es.course || {}).time) || 0).toFixed(1)} s, celui de l’hôte ${(((eh.course || {}).time) || 0).toFixed(1)} s : ${verifie('horloge', ecartT < 1.5 && /ESSAIS/.test(es.horloge || ''))}`);
    await photo(S, '1-spectateur-en-seance');
    note(`1. le spectateur arrive en pleine séance (essais) : il y entre : ${verifie('entre', !!dedans)} (${dedans ? dedans.course.phase : '—'}), les voitures bougent chez lui : ${verifie('bouge', bouge)}`);

    // 2. la fin des essais : aucun point, chez personne (l'invité se reclasse à chaque paquet de l'hôte)
    await attends(async () => /resultats/.test((await etat(H)).script), 'les essais finissent (l’hôte aux résultats)', 150000);
    await attends(async () => /resultats/.test((await etat(G)).script), 'l’invité aux résultats', 30000);
    await new Promise((r) => setTimeout(r, 4000));
    const pts = async (p) => (((await etat(p)).course || {}).results || []).map((x) => x.pts);
    const ph = await pts(H), pg = await pts(G);
    await photo(G, '2-invite-resultats-essais');
    note(`2. fin des essais : points chez l’hôte ${JSON.stringify(ph)}, chez l’invité ${JSON.stringify(pg)} : aucun : ${verifie('essais sans points', ph.length && pg.length && ph.concat(pg).every((x) => !x))}`);

    // 3. l'hôte repasse à la table : le spectateur le suit de lui-même ; puis la course, où il le suit encore
    await ordre(H, { op: 'suivante' });
    await attends(async () => (await etat(H)).state === 'lobby', 'l’hôte au salon');
    const suit = await attends(async () => { const e = await etat(S); return e.state === 'lobby' && /salon/.test(e.script) && e; }, 'le spectateur suit l’hôte à la table', 20000).catch(() => null);
    note(`3. l’hôte revient à la table : le spectateur le suit, sans rien toucher : ${verifie('suit', !!suit)}`);
    await photo(H, '3-hote-salon-pret');
    await ordre(G, { op: 'retourTable' });
    await attends(async () => (await etat(G)).state === 'lobby', 'l’invité revient au salon');
    await ordre(G, { op: 'mine', patch: { ready: true } });
    await attends(async () => (await etat(H)).canStart, 'l’hôte peut lancer la course', 20000);
    const hotePret = ((await etat(H)).members.find((m) => m.isMe) || {}).ready;
    note(`   l’hôte est prêt d’office au salon (pas de bouton Prêt pour lui) : ${verifie('hôte prêt', !!hotePret)}`);
    await ordre(H, { op: 'start' });
    const repart = await attends(async () => { const e = await etat(S); return e.state === 'playing' && e.course && e.course.phase === 'course' && e; }, 'le spectateur suit la course', 30000).catch(() => null);
    note(`   la course part : le spectateur y est : ${verifie('spectateur en course', !!repart)}`);

    // 4. la course : des points, et le même classement du championnat sur les trois écrans
    await attends(async () => /resultats/.test((await etat(H)).script), 'la course finit (l’hôte aux résultats)', 400000);
    await attends(async () => /resultats/.test((await etat(G)).script), 'l’invité aux résultats', 30000);
    await new Promise((r) => setTimeout(r, 4000));
    const rh = await pts(H), rg = await pts(G);
    note(`4. la course : points chez l’hôte ${JSON.stringify(rh)}, chez l’invité ${JSON.stringify(rg)} : les mêmes, et il y en a : ${verifie('points course', JSON.stringify(rh) === JSON.stringify(rg) && rh.some((x) => x > 0))}`);
    const ch = ((await etat(H)).champ || {}).classement, cg = ((await etat(G)).champ || {}).classement, cs = ((await etat(S)).champ || {}).classement;
    note(`   le classement du championnat : hôte ${JSON.stringify(ch)}, invité ${JSON.stringify(cg)}, spectateur ${JSON.stringify(cs)} : le même partout : ${verifie('même classement', JSON.stringify(ch) === JSON.stringify(cg) && (!cs || JSON.stringify(cs) === JSON.stringify(ch)))}`);
    await photo(H, '4-hote-resultats'); await photo(G, '4-invite-resultats'); await photo(S, '4-spectateur-resultats');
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
