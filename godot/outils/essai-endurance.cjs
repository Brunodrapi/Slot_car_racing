// L'ENDURANCE : une longue partie en ligne, et la mémoire qu'elle prend. Deux pages de la version web de
// Godot (un ordinateur hôte, un iPhone invité), un annuaire PeerJS local, un championnat sur plusieurs
// circuits avec l'IA, en pilote automatique, manche après manche. Toutes les 20 s, pour chaque page : le
// tas du moteur (la mémoire WebAssembly), les tampons JavaScript, la mémoire que Godot compte (statique,
// textures, vidéo, objets, nœuds orphelins) ; et la mémoire des processus de Chromium. Ce qui monte sans
// redescendre est une fuite : un téléphone finit par recharger la page.
//
//   PEER_BIN=<…>/node_modules/.bin/peerjs NODE_PATH=$(npm root -g) node godot/outils/essai-endurance.cjs <recette> [sortie] [minutes]
'use strict';
const http = require('http'), fs = require('fs'), path = require('path'), { spawn, execSync } = require('child_process');
const { chromium, devices } = require('playwright');
const RACINE = path.resolve(process.argv[2] || '.');
const SORTIE = path.resolve(process.argv[3] || '/tmp/grip-endurance');
const MINUTES = Number(process.argv[4] || 15);
fs.mkdirSync(SORTIE, { recursive: true });
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.json': 'application/json', '.webp': 'image/webp' };
const Mo = (n) => Math.round(n / 1048576);
const attends = async (fn, quoi, ms = 60000) => {
  const fin = Date.now() + ms;
  for (;;) {
    const v = await fn().catch(() => null);
    if (v) return v;
    if (Date.now() > fin) throw new Error('délai dépassé : ' + quoi);
    await new Promise((r) => setTimeout(r, 300));
  }
};
// la mémoire résidente des processus de Chromium (rendu, GPU), en Mo
function processus() {
  try {
    return execSync('ps -eo rss,args', { encoding: 'utf8' }).split('\n')
      .filter((l) => /chrom/i.test(l) && /--type=(renderer|gpu-process)/.test(l))
      .map((l) => { const rss = parseInt(l.trim().split(/\s+/)[0], 10); return { type: /gpu-process/.test(l) ? 'gpu' : 'rendu', mo: Math.round(rss / 1024) }; })
      .sort((a, b) => b.mo - a.mo);
  } catch (e) { return []; }
}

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
  const releves = [];
  const journal = [];
  try {
    const pages = {}, cdp = {};
    for (const nom of ['hote', 'invite']) {
      const reglage = nom === 'hote' ? { viewport: { width: 1100, height: 700 }, locale: 'fr-FR' } : { ...devices['iPhone 13'], locale: 'fr-FR' };
      const ctx = await nav.newContext(reglage);
      const p = await ctx.newPage();
      p.on('console', (m) => { if (/SCRIPT ERROR/.test(m.text())) journal.push(`${nom} ${m.text()}`); });
      await p.addInitScript((c) => { window.SLOT_RACER_RTC = c; window.GRIP_ESSAI = []; }, rtc);
      pages[nom] = p;
      cdp[nom] = await ctx.newCDPSession(p);
    }
    const H = pages.hote, G = pages.invite;
    const etat = (p) => p.evaluate(() => window.gripEtat || null);
    const ordre = (p, o) => p.evaluate((x) => window.GRIP_ESSAI.push(x), o);
    await Promise.all([H, G].map(async (p) => { await p.goto(URL_JEU); await attends(async () => !!(await etat(p)), 'la page démarre', 120000); }));
    const t0 = Date.now();
    const releve = async (quoi) => {
      const r = { s: Math.round((Date.now() - t0) / 1000), quoi, processus: processus() };
      for (const [nom, p] of Object.entries(pages)) {
        const e = await etat(p).catch(() => null) || {};
        const tas = await p.evaluate(() => (engine.rtenv.HEAP8 || {}).length || 0).catch(() => 0);
        // après un passage du ramasse-miettes : ce que la page garde vraiment
        await cdp[nom].send('HeapProfiler.collectGarbage').catch(() => {});
        const js = await cdp[nom].send('Runtime.getHeapUsage').catch(() => ({}));
        const m = e.memoire || {};
        r[nom] = { ecran: e.script, tas: Mo(tas), tampons: Mo(js.backingStorageSize || 0), js: Mo(js.usedSize || 0), statique: Mo(m.statique || 0),
          textures: Mo(m.textures || 0), video: Mo(m.video || 0), objets: m.objets, noeuds: m.noeuds, orphelins: m.orphelins, ips: m.ips };
      }
      releves.push(r);
      const f = (x) => `${x.ecran || '?'} tas ${x.tas} · tampons ${x.tampons} · js ${x.js} · statique ${x.statique} · textures ${x.textures} · vidéo ${x.video} · objets ${x.objets} · orphelins ${x.orphelins} · ${x.ips} i/s`;
      console.log(`${String(r.s).padStart(4)} s ${quoi.padEnd(10)} hôte : ${f(r.hote)}\n${''.padEnd(17)} invité : ${f(r.invite)}\n${''.padEnd(17)} processus : ${r.processus.map((x) => x.type + ' ' + x.mo).join(', ')}`);
    };
    const minuteur = setInterval(() => releve('').catch(() => {}), 20000);

    await ordre(H, { op: 'nom', nom: 'Hote' }); await ordre(G, { op: 'nom', nom: 'Invite' });
    await ordre(H, { op: 'ecran', nom: 'salon' }); await ordre(G, { op: 'ecran', nom: 'salon' });
    await releve('salon');
    await ordre(H, { op: 'open', host: true, name: 'Hote' });
    const code = (await attends(async () => { const e = await etat(H); return e.state === 'lobby' && e.code && e; }, 'l’hôte ouvre la table')).code;
    await ordre(G, { op: 'open', host: false, code, name: 'Invite' });
    await attends(async () => (await etat(G)).members.length === 2, 'l’invité entre');
    await ordre(H, { op: 'mine', patch: { car: { modelId: 'porsche991gt3r', livree: 0 }, ready: true } });
    await ordre(G, { op: 'mine', patch: { car: { modelId: 'porsche991gt3r', livree: 1 }, ready: true } });
    const circuits = ['redbullring', 'zandvoort', 'monaco', 'redbullring', 'zandvoort', 'monaco', 'redbullring', 'zandvoort'];
    await ordre(H, { op: 'table', patch: { mode: 'race', aiCount: 6, laps: 1, trackId: circuits[0], degats: true, programme: { circuits } } });
    await ordre(H, { op: 'auto', on: true }); await ordre(G, { op: 'auto', on: true });
    let manche = 0;
    while (Date.now() - t0 < MINUTES * 60000 && manche < circuits.length) {
      await attends(async () => (await etat(H)).canStart, 'l’hôte peut donner le départ', 60000);
      await ordre(H, { op: 'start' });
      await attends(async () => (await etat(H)).state === 'playing' && (await etat(G)).state === 'playing', 'la manche part');
      manche++;
      await releve('manche ' + manche);
      await attends(async () => /resultats/.test((await etat(H)).script), 'la manche finit', 900000);
      await releve('arrivée');
      await new Promise((r) => setTimeout(r, 4000));
      await ordre(H, { op: 'suivante' });
      await attends(async () => (await etat(H)).state === 'lobby', 'retour au salon');
      if (!/salon/.test((await etat(G)).script)) await ordre(G, { op: 'retourTable' });
      await attends(async () => (await etat(G)).state === 'lobby', 'l’invité au salon');
      await ordre(H, { op: 'mine', patch: { ready: true } }); await ordre(G, { op: 'mine', patch: { ready: true } });
      await releve('salon');
    }
    clearInterval(minuteur);
    await releve('fin');
  } catch (e) {
    console.log('ARRÊT : ' + e.message);
  } finally {
    fs.writeFileSync(path.join(SORTIE, 'releves.json'), JSON.stringify({ releves, journal }, null, 1));
    if (journal.length) console.log('journal :\n' + journal.slice(0, 10).join('\n'));
    await nav.close(); srv.close();
    if (annuaire) annuaire.kill();
    process.exit(0);
  }
})();
