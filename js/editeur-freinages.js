'use strict';

(() => {
  const el = id => document.getElementById(id);
  const cle = 'grip.recette.freinages.v1';
  const carte = el('cv'), ctx = carte.getContext('2d');
  const mobile = matchMedia('(max-width: 860px)');
  const vue = { x: 0, y: 0, zoom: 1, minimum: 1 };
  const doigts = new Map();
  const pasSimulation = 1 / 120;
  let geste, pince, placement, route, axe, essai;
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
    fermerEssai();
    def = TRACKS.find(t => t.id === el('circuit').value);
    piste = new Track(def, CATEGORIES[0].roadScale);
    auto = duProfil(speedProfile(piste, modelById('porsche991gt3r'), 'racing', .98));
    reprises = [...(brouillons[def.id] || def.freinagesIA || [])];
    points = Array.from(piste.xs, (x, i) => [x, piste.ys[i]]);
    route = new Path2D();
    for (const cote of [1, -1]) {
      const largeurs = cote === 1 ? piste.hwL : piste.hwR;
      points.forEach(([x, y], i) => {
        const largeur = largeurs[i] * cote;
        const gx = x + piste.nx[i] * largeur, gy = y + piste.ny[i] * largeur;
        if (i === 0) route.moveTo(gx, gy);
        else route.lineTo(gx, gy);
      });
      route.closePath();
    }
    axe = trace(0, points.length);
    modePlacement(null);
    cadrer();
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
    fermerEssai();
    const z = choisie();
    for (const id of ['debut', 'fin', 'vitesse']) el(id).value = Math.round(z[id]);
    el('retirer').textContent = auto.includes(z) ? 'Désactiver' : z.origine != null ? 'Rétablir la zone auto' : 'Supprimer';
    dessiner();
  }

  function hauteurVisible() {
    return mobile.matches ? el('panel').getBoundingClientRect().top - carte.getBoundingClientRect().top
      : carte.clientHeight;
  }

  function cadrer() {
    const { minX, maxX, minY, maxY } = piste.bounds;
    const h = Math.max(1, hauteurVisible());
    vue.minimum = Math.min(carte.clientWidth / (maxX - minX), h / (maxY - minY)) * .88;
    vue.zoom = vue.minimum;
    vue.x = carte.clientWidth / 2 - (minX + maxX) / 2 * vue.zoom;
    vue.y = h / 2 - (minY + maxY) / 2 * vue.zoom;
  }

  function tiroir(replie) {
    const panel = el('panel');
    const avant = hauteurVisible();
    if (!panel.classList.toggle('replie', replie)) panel.scrollTop = 0;
    el('poign').textContent = replie ? 'Réglages du freinage' : 'Masquer les réglages';
    el('poign').setAttribute('aria-expanded', String(!replie));
    vue.y += (hauteurVisible() - avant) / 2;
    dessiner();
  }

  function redimensionner() {
    const dpr = devicePixelRatio;
    carte.width = Math.round(carte.clientWidth * dpr);
    carte.height = Math.round(carte.clientHeight * dpr);
    cadrer();
    dessiner();
  }

  function trace(a, b) {
    const chemin = new Path2D();
    const [x, y] = points[a];
    chemin.moveTo(x, y);
    const fin = b < a ? b + points.length : b;
    for (let i = a + 1; i <= fin; i++) chemin.lineTo(...points[i % points.length]);
    return chemin;
  }

  function bornes(z) {
    return ['debut', 'fin'].map(id => piste.idx(z === choisie() ? +el(id).value : z[id]));
  }

  function dessiner() {
    const dpr = devicePixelRatio;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, carte.width, carte.height);
    ctx.setTransform(dpr * vue.zoom, 0, 0, dpr * vue.zoom, dpr * vue.x, dpr * vue.y);
    ctx.lineJoin = ctx.lineCap = 'round';
    ctx.fillStyle = '#39413a';
    ctx.fill(route, 'evenodd');
    ctx.strokeStyle = '#777f78';
    ctx.lineWidth = 1 / vue.zoom;
    ctx.stroke(route);
    ctx.strokeStyle = '#84958c';
    ctx.lineWidth = 2 / vue.zoom;
    ctx.stroke(axe);
    const active = choisie();
    for (const z of [...zones.filter(z => z !== active), active]) {
      const [a, b] = bornes(z);
      ctx.strokeStyle = z.desactive ? '#888' : z === active ? '#ff9759' : '#f5bc40';
      ctx.lineWidth = (z === active ? 6 : 4) / vue.zoom;
      ctx.stroke(trace(a, b));
    }
    bornes(active).forEach((i, j) => {
      ctx.beginPath();
      ctx.arc(...points[i], 7 / vue.zoom, 0, 2 * Math.PI);
      ctx.fillStyle = j === 0 ? '#56e389' : '#ff534d';
      ctx.fill();
      ctx.strokeStyle = '#101512';
      ctx.lineWidth = 2 / vue.zoom;
      ctx.stroke();
    });
    if (essai) dessinerEssai();
  }

  function dessinerEssai() {
    ctx.beginPath();
    essai.trace.forEach(([x, y], i) => i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y));
    ctx.strokeStyle = '#66daff';
    ctx.lineWidth = 2 / vue.zoom;
    ctx.stroke();
    const c = essai.car;
    ctx.save();
    ctx.translate(c.x, c.y);
    ctx.rotate(c.th);
    const l = Math.max(c.cls.length, 15 / vue.zoom);
    const w = Math.max(c.cls.width, 8 / vue.zoom);
    ctx.fillStyle = c.braking ? '#ff534d' : '#66daff';
    ctx.fillRect(-l / 2, -w / 2, l, w);
    ctx.fillStyle = '#172328';
    ctx.fillRect(l / 6, -w / 2, l / 8, w);
    ctx.restore();
  }

  function reprendreChamps() {
    const z = choisie();
    const r = { debut: +el('debut').value, fin: +el('fin').value, vitesse: +el('vitesse').value };
    if (auto.includes(z) || z.origine != null) {
      r.origine = z.origine ?? z.debut;
      r.finOrigine = z.finOrigine ?? z.fin;
    }
    return r;
  }

  function limiteEssai(s, liste) {
    // Mêmes bornes et unités que ZonesFreinage.prepare dans Godot.
    const station = piste.idx(s) * piste.ds;
    const contient = (a, b) => piste.wrap(station - a) < piste.wrap(b - a);
    let limite = -1;
    for (const z of liste) {
      if (limite < 0 && z.origine != null && contient(z.origine, z.finOrigine)) limite = Infinity;
      if (!z.desactive && contient(z.debut, z.fin)) {
        const vitesse = z.vitesse / 3.6;
        limite = limite < 0 ? vitesse : Math.min(limite, vitesse);
      }
    }
    return limite;
  }

  function fermerEssai() {
    if (essai) cancelAnimationFrame(essai.image);
    essai = null;
    el('essai-hud').hidden = true;
  }

  function demarrerEssai() {
    if (!el('edition').reportValidity()) return;
    const z = reprendreChamps();
    if (z.debut === z.fin) {
      el('etat').textContent = 'Choisissez deux bornes différentes.';
      return;
    }
    fermerEssai();
    modePlacement(null);
    const choisieAvant = choisie();
    const zonesEssai = reprises.filter(r => r !== choisieAvant);
    const modifie = ['debut', 'fin', 'vitesse'].some(id => z[id] !== Math.round(choisieAvant[id]));
    if (modifie || !auto.includes(choisieAvant)) {
      zonesEssai.push(modifie ? z : choisieAvant);
    }
    const model = modelById(el('essai-voiture').value);
    const car = new Car(piste, model, {});
    car.aiDriven = true;
    const longueur = piste.wrap(z.fin - z.debut);
    // Laisser de la place à l'approche et à la relance, y compris si la zone traverse la ligne.
    const avant = Math.min(180, piste.length * .15);
    const apres = Math.min(60, piste.length * .05);
    const depart = piste.wrap(z.debut - avant);
    const profil = speedProfile(piste, model, 'racing', .93);
    car.place(depart, piste.lineLat('racing', depart), profil[piste.idx(depart)]);
    essai = {
      car, avant, longueur, fin: avant + longueur + apres,
      options: { ...DIFFICULTY.hard, freinageManuel: s => limiteEssai(s, zonesEssai) },
      distance: 0, temps: 0, reste: 0, trace: [[car.x, car.y]], echantillon: 0,
    };
    el('essai-hud').hidden = false;
    el('essai-rejouer').hidden = true;
    el('essai-fermer').textContent = 'Arrêter';
    tiroir(true);
    vue.zoom = Math.max(vue.minimum, Math.min(carte.clientWidth, hauteurVisible()) / 125);
    suivreEssai();
    el('essai-info').textContent = 'Approche du virage';
    el('essai-bilan').textContent = '';
    essai.image = requestAnimationFrame(avancerEssai);
  }

  function suivreEssai() {
    vue.x = carte.clientWidth / 2 - essai.car.x * vue.zoom;
    vue.y = hauteurVisible() / 2 - essai.car.y * vue.zoom;
    dessiner();
  }

  function avancerEssai(t) {
    const s = essai, c = s.car;
    s.reste += Math.min(.1, (t - (s.precedent ?? t)) / 1000);
    s.precedent = t;
    while (s.reste >= pasSimulation) {
      const avant = c.s;
      c.steer([], pasSimulation, true);
      const gaz = aiThrottle(c, [], pasSimulation, s.options);
      s.temps += pasSimulation;
      c.update(pasSimulation, gaz, s.temps);
      s.distance += piste.diff(avant, c.s);
      s.reste -= pasSimulation;
      if (s.distance >= s.avant && s.distance < s.avant + s.longueur) {
        const kmh = Math.round(Math.max(0, c.v) * 3.6);
        s.entree ??= kmh;
        s.minimum = Math.min(s.minimum ?? kmh, kmh);
      }
      if (s.temps - s.echantillon >= .06) {
        s.trace.push([c.x, c.y]);
        s.echantillon = s.temps;
      }
    }
    const vitesse = Math.round(Math.max(0, c.v) * 3.6) + ' km/h';
    const incident = c.barrierHits ? 'Choc' : c.state === 'grass' && !c.runoffAsphalt ? 'Sortie de piste' : '';
    if (incident || s.distance >= s.fin || s.temps >= 90) {
      el('essai-info').textContent = (incident || (s.distance >= s.fin ? 'Essai terminé' : 'Temps écoulé')) + ' · ' + vitesse;
      if (s.entree != null) el('essai-bilan').textContent = `Entrée ${s.entree} · Minimum ${s.minimum} km/h`;
      el('essai-rejouer').hidden = false;
      el('essai-fermer').textContent = 'Fermer';
    } else {
      const phase = s.distance < s.avant ? 'Approche' : s.distance < s.avant + s.longueur ? 'Dans la zone' : 'Relance';
      el('essai-info').textContent = phase + ' · ' + vitesse + (c.braking ? ' · Freinage' : '');
      s.image = requestAnimationFrame(avancerEssai);
    }
    suivreEssai();
  }

  function modePlacement(id) {
    placement = id;
    for (const borne of ['debut', 'fin']) {
      el('placer-' + borne).setAttribute('aria-pressed', String(id === borne));
    }
    carte.style.cursor = id ? 'crosshair' : 'grab';
  }

  function position(ev) {
    const r = carte.getBoundingClientRect();
    return { x: ev.clientX - r.left, y: ev.clientY - r.top };
  }

  function surCarte(i) {
    return { x: points[i][0] * vue.zoom + vue.x, y: points[i][1] * vue.zoom + vue.y };
  }

  function distance(a, b) { return Math.hypot(a.x - b.x, a.y - b.y); }

  function station(p) {
    const x = (p.x - vue.x) / vue.zoom, y = (p.y - vue.y) / vue.zoom;
    let i = 0, proche = Infinity;
    points.forEach(([px, py], j) => {
      const d = (x - px) ** 2 + (y - py) ** 2;
      if (d < proche) { i = j; proche = d; }
    });
    return i;
  }

  function deplacer(id, i) {
    const champ = el(id);
    champ.value = Math.min(+champ.max, Math.round(i * piste.ds));
    dessiner();
  }

  function zoomer(avant, apres, facteur) {
    const zoom = Math.max(vue.minimum * .5, Math.min(vue.minimum * 80, vue.zoom * facteur));
    vue.x = apres.x - (avant.x - vue.x) * zoom / vue.zoom;
    vue.y = apres.y - (avant.y - vue.y) * zoom / vue.zoom;
    vue.zoom = zoom;
    dessiner();
  }

  function milieuPince() {
    const [a, b] = doigts.values();
    return { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2, ecart: Math.max(1, distance(a, b)) };
  }

  carte.addEventListener('pointerdown', ev => {
    if (ev.button !== 0 || essai) return;
    carte.setPointerCapture(ev.pointerId);
    const p = position(ev);
    doigts.set(ev.pointerId, p);
    if (doigts.size > 1) {
      geste = null;
      pince = milieuPince();
      return;
    }
    const [a, b] = bornes(choisie()).map(i => distance(surCarte(i), p));
    const rayon = ev.pointerType === 'touch' ? 23 : 12;
    const borne = !placement && Math.min(a, b) <= rayon ? (a <= b ? 'debut' : 'fin') : null;
    geste = { origine: p, precedent: p, borne, rayon, bouge: false };
  });

  carte.addEventListener('pointermove', ev => {
    if (!doigts.has(ev.pointerId)) return;
    const p = position(ev);
    doigts.set(ev.pointerId, p);
    if (doigts.size > 1) {
      const apres = milieuPince();
      zoomer(pince, apres, apres.ecart / pince.ecart);
      pince = apres;
    } else if (geste) {
      geste.bouge ||= distance(p, geste.origine) > 5;
      if (!geste.bouge) return;
      if (geste.borne) deplacer(geste.borne, station(p));
      else {
        vue.x += p.x - geste.precedent.x;
        vue.y += p.y - geste.precedent.y;
        dessiner();
      }
      geste.precedent = p;
    }
  });

  function relacher(ev) {
    doigts.delete(ev.pointerId);
    pince = doigts.size > 1 ? milieuPince() : null;
    if (ev.type === 'pointerup' && geste && !geste.bouge) {
      const p = position(ev);
      const i = station(p);
      if (placement) {
        deplacer(placement, i);
        modePlacement(null);
        tiroir(false);
        el('etat').textContent = 'Borne placée. Enregistrez la zone pour conserver le réglage.';
      } else if (distance(surCarte(i), p) <= geste.rayon) {
        const k = zones.findIndex(z => {
          const [a, b] = bornes(z);
          return a <= b ? i >= a && i <= b : i >= a || i <= b;
        });
        if (geste.borne || k >= 0) {
          if (!geste.borne && el('zone').selectedIndex !== k) {
            el('zone').selectedIndex = k;
            choisir();
          }
          tiroir(false);
        }
      }
    }
    geste = null;
  }

  carte.addEventListener('pointerup', relacher);
  carte.addEventListener('pointercancel', relacher);
  carte.addEventListener('wheel', ev => {
    ev.preventDefault();
    if (essai) return;
    const p = position(ev);
    zoomer(p, p, Math.exp(-ev.deltaY * .0015));
  }, { passive: false });

  function garder(selection) {
    brouillons[def.id] = reprises;
    try {
      localStorage.setItem(cle, JSON.stringify(brouillons));
      el('etat').textContent = 'Brouillon enregistré pour ' + def.name + '.';
    } catch (_) { el('etat').textContent = 'Stockage indisponible. Téléchargez tracks.js pour conserver les retouches.'; }
    actualiser(selection);
  }

  el('edition').onsubmit = ev => {
    ev.preventDefault();
    const z = choisie(), r = reprendreChamps();
    if (r.debut === r.fin) { el('etat').textContent = 'Choisissez deux bornes différentes.'; return; }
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
  el('essai-voiture').replaceChildren(...MODELS.map(m => new Option(m.name, m.id)));
  el('essai-voiture').value = 'porsche991gt3r';
  el('essayer').onclick = el('essai-rejouer').onclick = demarrerEssai;
  el('essai-fermer').onclick = () => { fermerEssai(); tiroir(false); };
  el('poign').onclick = () => { modePlacement(null); tiroir(!el('panel').classList.contains('replie')); };
  el('cadrer').onclick = () => { cadrer(); dessiner(); };
  for (const id of ['debut', 'fin']) {
    el('placer-' + id).onclick = () => {
      modePlacement(placement === id ? null : id);
      if (placement) {
        tiroir(true);
        const message = id === 'debut' ? 'Touchez le début sur la piste' : 'Touchez la fin sur la piste';
        el('poign').textContent = message;
        el('etat').textContent = message;
      }
    };
  }
  window.addEventListener('resize', redimensionner);
  el('ajouter').onclick = () => actualiser(nouvelle());
  el('edition').oninput = () => { fermerEssai(); dessiner(); };
  el('zone').onchange = choisir;
  el('circuit').onchange = charger;
  el('circuit').replaceChildren(...TRACKS.map(t => new Option(t.name,t.id)));
  charger();
  redimensionner();
})();
