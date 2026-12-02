'use strict';

(() => {
  const el = id => document.getElementById(id);
  const cle = 'grip.recette.freinages.v1';
  const ns = 'http://www.w3.org/2000/svg';
  let brouillons = {};
  try { brouillons = JSON.parse(localStorage.getItem(cle)) || {}; } catch (_) {}
  let def, piste, points, auto, reprises, zones;

  function duProfil(v) {
    const liste = [], n = v.length;
    for (let i = 0; i < n; i++) {
      if (v[(i + 1) % n] >= v[i] || v[i] < v[(i + n - 1) % n]) continue;
      let j = (i + 1) % n;
      while (v[(j + 1) % n] < v[j]) j = (j + 1) % n;
      if (v[i] - v[j] >= 1) liste.push({ debut: i * piste.ds, fin: j * piste.ds, vitesse: Math.round(v[j] * 3.6) });
    }
    return liste;
  }

  function charger() {
    def = TRACKS.find(t => t.id === el('circuit').value);
    piste = new Track(def, CATEGORIES[0].roadScale);
    auto = duProfil(speedProfile(piste, modelById('porsche991gt3r'), 'racing', .98));
    reprises = [...(brouillons[def.id] || def.freinagesIA || [])];
    const b = piste.bounds;
    const k = Math.min(960 / (b.maxX - b.minX), 460 / (b.maxY - b.minY));
    points = Array.from(piste.xs, (x, i) => [500 + (x - (b.minX + b.maxX) / 2) * k,
      250 + (piste.ys[i] - (b.minY + b.maxY) / 2) * k]);
    el('debut').max = el('fin').max = Math.ceil(piste.length) - 1;
    el('etat').textContent = '';
    actualiser();
  }

  function actualiser(selection) {
    zones = auto.map(z => reprises.find(r => Math.abs(r.origine - z.debut) < piste.ds / 2) || z);
    zones.push(...reprises.filter(r => !zones.includes(r)));
    if (!zones.length || selection && !zones.includes(selection)) zones.push(selection || nouvelle());
    el('zone').replaceChildren(...zones.map(z => new Option(
      (z.desactive ? 'Désactivée' : auto.includes(z) ? 'Auto' : reprises.includes(z) ? 'Retouchée' : 'Nouvelle') +
      ' · ' + Math.round(z.debut) + '–' + Math.round(z.fin) + ' m')));
    el('zone').selectedIndex = Math.max(0, zones.indexOf(selection));
    choisir();
  }

  function nouvelle() { return { debut: 0, fin: 50, vitesse: 80 }; }
  function choisie() { return zones[el('zone').selectedIndex]; }
  function choisir() {
    const z = choisie();
    for (const id of ['debut', 'fin', 'vitesse']) el(id).value = Math.round(z[id]);
    el('retirer').textContent = auto.includes(z) ? 'Désactiver' : z.origine != null ? 'Rétablir la zone auto' : 'Supprimer';
    dessiner();
  }

  function forme(nom, attrs) {
    const node = document.createElementNS(ns, nom);
    for (const [k,v] of Object.entries(attrs)) node.setAttribute(k, v);
    el('carte').append(node);
  }
  function dessiner() {
    el('carte').replaceChildren();
    forme('polyline', { points: [...points, points[0]].join(' '), stroke: '#697873', 'stroke-width': 5 });
    for (const z of zones) {
      const active = z === choisie();
      const a = piste.idx(active ? +el('debut').value : z.debut);
      const b = piste.idx(active ? +el('fin').value : z.fin);
      const arc = a <= b ? points.slice(a,b+1) : [...points.slice(a), ...points.slice(0,b+1)];
      forme('polyline', { points: arc.join(' '), stroke: z.desactive ? '#444' : active ? '#f65' : '#f5bc40', 'stroke-width': 6 });
      if (active) for (const [i, fill] of [[a,'#56e389'],[b,'#ff453d']]) forme('circle', { cx: points[i][0], cy: points[i][1], r: 6, fill });
    }
  }

  function garder(selection) {
    brouillons[def.id] = reprises;
    try {
      localStorage.setItem(cle, JSON.stringify(brouillons));
      el('etat').textContent = 'Brouillon enregistré pour ' + def.name + '.';
    } catch (_) { el('etat').textContent = 'Stockage indisponible. Téléchargez tracks.js pour conserver les retouches.'; }
    actualiser(selection);
  }

  el('carte').onclick = ev => {
    const p = new DOMPoint(ev.clientX,ev.clientY).matrixTransform(el('carte').getScreenCTM().inverse());
    let station = 0, meilleur = Infinity;
    points.forEach(([x,y], i) => {
      const d = (x-p.x)**2 + (y-p.y)**2;
      if (d < meilleur) { station = i; meilleur = d; }
    });
    const champ = el(document.querySelector('[name=borne]:checked').value);
    champ.value = Math.min(+champ.max, Math.round(station * piste.ds));
    dessiner();
  };
  el('edition').onsubmit = ev => {
    ev.preventDefault();
    const z = choisie(), r = { debut: +el('debut').value, fin: +el('fin').value, vitesse: +el('vitesse').value };
    if (r.debut === r.fin) { el('etat').textContent = 'Choisissez deux bornes différentes.'; return; }
    if (auto.includes(z) || z.origine != null) {
      r.origine = z.origine ?? z.debut;
      r.finOrigine = z.finOrigine ?? z.fin;
    }
    reprises = [...reprises.filter(v => v !== z), r];
    garder(r);
  };
  el('retirer').onclick = () => {
    const z = choisie();
    if (auto.includes(z)) {
      const r = { ...z, origine: z.debut, finOrigine: z.fin, desactive: true };
      reprises.push(r);
      garder(r);
    } else {
      reprises = reprises.filter(v => v !== z);
      garder(auto.find(a => Math.abs(a.debut - z.origine) < piste.ds / 2));
    }
  };
  function telecharger(nom, contenu, type) {
    const lien = document.createElement('a');
    const url = URL.createObjectURL(new Blob([contenu], { type }));
    lien.href = url;
    lien.download = nom;
    lien.click();
    setTimeout(() => URL.revokeObjectURL(url), 5000);
  }

  el('exporter-bloc').onclick = () => {
    const bloc = `// Circuit : ${def.id}
freinagesIA: ${litteral(reprises, '')},
`;
    telecharger(`freinages-${def.id}.txt`, bloc, 'text/plain;charset=utf-8');
  };

  el('exporter').onclick = async () => {
    try {
      const reponse = await fetch('js/tracks.js', { cache: 'no-store' });
      if (!reponse.ok) throw Error(reponse.status);
      let src = await reponse.text();
      for (const [id, liste] of Object.entries(brouillons)) src = poserValeurs(src, id, { freinagesIA: liste.length ? liste : null });
      telecharger('tracks.js', src, 'text/javascript');
    } catch (e) { el('etat').textContent = 'Export impossible · ' + e.message; }
  };
  el('ajouter').onclick = () => actualiser(nouvelle());
  el('debut').oninput = el('fin').oninput = dessiner;
  el('zone').onchange = choisir;
  el('circuit').onchange = charger;
  el('circuit').replaceChildren(...TRACKS.map(t => new Option(t.name,t.id)));
  charger();
})();
