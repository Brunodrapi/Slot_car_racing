#!/usr/bin/env python3
# GRIP RALLYE : LES RALLYES, SUR DE VRAIES ROUTES (Bruno : « tu peux me refaire les rally avec les
# différentes spéciales » ; il a donné, rallye par rallye, des cartes Google My Maps qui situent les
# spéciales sur les vraies routes).
#
#   python3 godot/outils/rallyes.py importe <rallye> <carte>   # la carte (l'identifiant « mid » de My Maps)
#   python3 godot/outils/rallyes.py route <rallye> [n°…]        # le tracé exact et l'altitude de chaque spéciale
#   python3 godot/outils/rallyes.py index                       # la liste des rallyes du jeu (donnees/rallyes.json)
#
# La carte ne sert qu'à SITUER les spéciales : où elles partent, où elles arrivent, quelles routes elles
# prennent. Le tracé lui-même vient d'OpenStreetMap (© les contributeurs d'OpenStreetMap, licence ODbL) :
# on y cherche le chemin, de route en route, qui colle au trait de la carte (un plus court chemin dont
# chaque tronçon coûte d'autant plus qu'il s'éloigne du trait). L'altitude vient des modèles de terrain
# libres d'OpenTopoData (EU-DEM 25 m en Europe, SRTM 30 m ailleurs), la surface des étiquettes
# d'OpenStreetMap (surface, tracktype) quand le rallye ne l'impose pas.
#
# index écrit godot/donnees/rallyes.json, que lit l'écran de choix (ChoixSpeciale) : les rallyes dans leur
# ordre, leurs noms, leur phrase, et pour chaque spéciale déjà fabriquée (speciale.py) son nom, sa longueur,
# son sommet, ses sauts et l'aperçu de son tracé (simplifié, avec ses surfaces, ses intermédiaires et ses
# sauts) : l'écran n'a pas à charger les spéciales.
# importe écrit godot/outils/rallyes/<rallye>.json (la fiche : le nom, la carte, les spéciales retenues) ;
# route écrit godot/outils/rallyes/routes/<rallye>-<n°>.json (les points d'OpenStreetMap : latitude, longitude,
# surface ; l'altitude tous les ALT_PAS mètres), que speciale.py transforme en spéciale jouable.
# Une carte range chaque grande spéciale avec ses deux morceaux (« A / B » : A dans un sens, B dans
# l'autre) ; on garde les morceaux (ceux qui ne sont pas faits de deux autres), dans leur premier sens.
import heapq, json, math, os, sys, time, urllib.parse, urllib.request, zlib
import xml.etree.ElementTree as ET
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
FICHES = os.path.join(ICI, 'rallyes')
ROUTES = os.path.join(FICHES, 'routes')
CIRCUITS = os.path.normpath(os.path.join(ICI, '..', 'donnees', 'circuits'))
INDEX = os.path.normpath(os.path.join(ICI, '..', 'donnees', 'rallyes.json'))
# les premières spéciales du jeu (outils/speciales : le croquis de Bruno, l'ancienne Monte-Carlo, la neige),
# gardées dans un groupe à elles, à la fin
PREMIERES = ['croquis', 'montecarlo', 'neige']
CACHE = os.path.join(os.environ.get('TMPDIR', '/tmp'), 'grip-rallyes')
AGENT = {'User-Agent': 'grip-rally-tool/1.0'}
OVERPASS = ['https://maps.mail.ru/osm/tools/overpass/api/interpreter', 'https://overpass.kumi.systems/api/interpreter', 'https://overpass-api.de/api/interpreter']
TOPO = 'https://api.opentopodata.org/v1/'
ALT_PAS = 30.0        # l'altitude, tous les tant de mètres
GUIDE = 14.0          # un tronçon à tant de mètres du trait de la carte coûte deux fois sa longueur
ECART_MAX = 45.0      # au-delà (m), le chemin trouvé s'écarte trop du trait : on le signale
TRAIT_OSM = 35.0      # le trait de la carte coûte autant qu'une route à tant de mètres de lui
CARTE_COUT = 1 + (TRAIT_OSM / GUIDE) ** 2
PONT = 25.0           # on passe du trait à une route (et retour) à moins de tant de mètres
MEME_ENDROIT = 60.0   # … qui tombe à moins de tant de mètres de là, le long du trait
RACCOURCI = 60.0      # ce que coûte en plus un tronçon de route qui coupe une boucle du trait…
SAUT_COUT = 3.0       # … et au moins tant par mètre de trait sauté (plus qu'une route qui le suit, moins que
                      # le trait seul : on coupe un gribouillis du dessin, pas des lacets qu'OSM connaît)
PLI_MAX = 30.0        # un aller-retour dessiné : ses deux brins à moins de tant de mètres (la même route)
COURT = 13.0          # les spéciales retenues : pas plus longues que cela (km)…
LONG = 17.0           # … ou que cela, s'il en reste moins de quatre
KML = '{http://www.opengis.net/kml/2.2}'
SANS = 'footway|path|cycleway|steps|pedestrian|bridleway|construction|proposed|platform|corridor|elevator|raceway|bus_stop|via_ferrata'
GOUDRON = {'asphalt', 'paved', 'concrete', 'concrete:plates', 'concrete:lanes', 'chipseal', 'paving_stones', 'sett', 'cobblestone', 'metal', 'wood'}
PISTE = {'unpaved', 'gravel', 'fine_gravel', 'compacted', 'dirt', 'ground', 'earth', 'sand', 'grass', 'mud', 'pebblestone', 'rock', 'gravel;ground', 'clay', 'shells'}


def telecharge(url, data=None, essais=4):
    """`url` (ou, pour une liste, chacun de ses miroirs à tour de rôle), en réessayant de plus en plus tard."""
    urls = url if isinstance(url, list) else [url]
    for k in range(essais):
        try:
            req = urllib.request.Request(urls[k % len(urls)], data=data, headers=AGENT)
            with urllib.request.urlopen(req, timeout=150) as r: return r.read()
        except Exception as e:
            if k == essais - 1: raise
            print(f'    (nouvel essai : {e})'); time.sleep(5 * 2 ** k)


def metres(lat0, lon0):
    """Une projection locale (équirectangulaire) : (lat, lon) → (x vers l'est, y vers le nord), en mètres."""
    kx = 111320.0 * math.cos(math.radians(lat0))
    return lambda la, lo: (np.asarray(lo) - lon0) * kx, lambda la, lo: (np.asarray(la) - lat0) * 110540.0


def lit_carte(mid):
    os.makedirs(CACHE, exist_ok=True)
    f = os.path.join(CACHE, mid + '.kml')
    if not os.path.exists(f):
        open(f, 'wb').write(telecharge(f'https://www.google.com/maps/d/kml?mid={mid}&forcekml=1'))
    r = ET.parse(f).getroot()
    lignes = []
    for pm in r.iter(KML + 'Placemark'):
        c = pm.find(f'.//{KML}LineString/{KML}coordinates')
        if c is None: continue
        pts = [tuple(map(float, x.split(',')[:2]))[::-1] for x in c.text.split()]
        nom = ' '.join(pm.find(KML + 'name').text.split())
        lignes.append({'nom': nom, 'pts': pts, 'km': longueur(pts) / 1000})
    return lignes


def longueur(pts):
    return sum(distance(a, b) for a, b in zip(pts, pts[1:]))


def distance(a, b):
    k = math.cos(math.radians((a[0] + b[0]) / 2))
    return math.hypot((b[1] - a[1]) * k * 111320.0, (b[0] - a[0]) * 110540.0)


def importe(rallye, mid):
    lignes = lit_carte(mid)
    pres = lambda a, b, d=400: distance(a, b) < d
    def composee(L):
        for A in lignes:
            if A is L or A['km'] >= L['km'] or not pres(A['pts'][0], L['pts'][0], 250): continue
            for B in lignes:
                if B is L or B is A or B['km'] >= L['km']: continue
                if pres(B['pts'][-1], L['pts'][-1], 250) and pres(A['pts'][-1], B['pts'][0]) and abs(A['km'] + B['km'] - L['km']) < 0.12 * L['km']:
                    return True
        return False
    morceaux = [L for L in lignes if not composee(L)]
    # pas de trop longues : jusqu'à COURT km (jusqu'à LONG s'il en reste moins de quatre), six au plus (les
    # plus longues en moins), dans l'ordre de la carte
    garde = [L for L in morceaux if L['km'] <= COURT]
    if len(garde) < 4: garde = [L for L in morceaux if L['km'] <= LONG]
    while len(garde) > 6: garde.remove(max(garde, key=lambda L: L['km']))
    morceaux = garde
    f = os.path.join(FICHES, rallye + '.json')
    fiche = json.load(open(f, encoding='utf-8')) if os.path.exists(f) else {'id': rallye, 'nom': rallye}
    fiche['carte'] = mid
    fiche['speciales'] = [{'n': i + 1, 'nom': L['nom'].split(' / ')[0].strip(), 'ligne': L['nom'], 'km': round(L['km'], 2)} for i, L in enumerate(morceaux)]
    os.makedirs(FICHES, exist_ok=True)
    open(f, 'w', encoding='utf-8').write(json.dumps(fiche, ensure_ascii=False, indent=1) + '\n')
    print(f'{rallye} : {len(lignes)} tracés sur la carte, {len(morceaux)} spéciales')
    for s in fiche['speciales']: print(f"  {s['n']}. {s['nom']} ({s['km']} km)")


def osm(sud, ouest, nord, est):
    os.makedirs(CACHE, exist_ok=True)
    cle = os.path.join(CACHE, f'osm-{sud:.4f}-{ouest:.4f}-{nord:.4f}-{est:.4f}.json')
    if os.path.exists(cle): return json.load(open(cle))
    q = f'[out:json][timeout:90];way["highway"]["highway"!~"^({SANS})$"]({sud},{ouest},{nord},{est});(._;>;);out;'
    for k in range(3):
        # (un miroir surchargé répond parfois une page vide ou une erreur en HTML : on redemande)
        try:
            d = json.loads(telecharge(OVERPASS, urllib.parse.urlencode({'data': q}).encode(), essais=7))
            break
        except ValueError as e:
            if k == 2: raise
            print(f'    (réponse illisible, nouvel essai : {e})'); time.sleep(30)
    json.dump(d, open(cle, 'w'))
    return d


def sol_de(tags, defaut):
    s = tags.get('surface', '')
    if s in GOUDRON: return 'asphalte'
    if s in PISTE: return 'terre'
    if tags.get('highway') == 'track':
        return 'asphalte' if tags.get('tracktype') == 'grade1' else 'terre'
    return defaut


def altitudes(pts):
    """L'altitude de chaque point, par paquets de 100 (une requête par seconde, comme le demande le service ;
    gardées en cache, le service n'en donne que mille paquets par jour)."""
    lat = np.mean([p[0] for p in pts]); lon = np.mean([p[1] for p in pts])
    jeux = (['eudem25m'] if 34 < lat < 72 and -32 < lon < 45 else []) + ['srtm30m', 'aster30m']
    os.makedirs(CACHE, exist_ok=True)
    fc = os.path.join(CACHE, 'altitudes.json')
    cache = json.load(open(fc)) if os.path.exists(fc) else {}
    cle = lambda p: f'{p[0]:.5f},{p[1]:.5f}'
    out = [cache.get(cle(p)) for p in pts]
    for jeu in jeux:
        manque = [i for i, a in enumerate(out) if a is None]
        if not manque: break
        for k in range(0, len(manque), 100):
            paquet = manque[k:k + 100]
            loc = '|'.join(f'{pts[i][0]:.6f},{pts[i][1]:.6f}' for i in paquet)
            r = json.loads(telecharge(TOPO + jeu + '?locations=' + loc))
            for i, res in zip(paquet, r['results']):
                out[i] = res['elevation']
                if out[i] is not None: cache[cle(pts[i])] = out[i]
            json.dump(cache, open(fc, 'w'))
            time.sleep(1.1)
    return out, jeux


def lisse_trait(D):
    """Le trait de la carte (un point tous les 5 m), adouci (une gaussienne de 8 m : les angles du dessin à la
    main deviennent des courbes), un point tous les 10 m."""
    k = np.exp(-0.5 * (np.arange(-5, 6) * 5.0 / 8.0) ** 2); k /= k.sum()
    E = np.concatenate([np.repeat(D[:1], 5, 0), D, np.repeat(D[-1:], 5, 0)])
    L = np.stack([np.convolve(E[:, 0], k, 'valid'), np.convolve(E[:, 1], k, 'valid')], 1)
    L[0], L[-1] = D[0], D[-1]
    return L[::2] if (len(L) - 1) % 2 == 0 else np.concatenate([L[::2], L[-1:]])


def route(rallye, quels):
    fiche = json.load(open(os.path.join(FICHES, rallye + '.json'), encoding='utf-8'))
    lignes = {L['nom']: L for L in lit_carte(fiche['carte'])}
    os.makedirs(ROUTES, exist_ok=True)
    for sp in fiche['speciales']:
        if quels and sp['n'] not in quels: continue
        # sans numéros, seulement celles qui n'ont pas encore leur tracé
        if not quels and os.path.exists(os.path.join(ROUTES, f"{rallye}-{sp['n']}.json")): continue
        try: route_une(rallye, fiche, sp, lignes[sp['ligne']]['pts'])
        except Exception as e: print(f"ÉCHEC {rallye}-{sp['n']} {sp['nom']} : {e}")


def route_une(rallye, fiche, sp, trait):
    la0, lo0 = trait[0]
    fx, fy = metres(la0, lo0)
    T = np.array([[float(fx(a, b)), float(fy(a, b))] for a, b in trait])
    # le trait, tous les 5 m, rangé par cases de 50 m : la distance d'un point au trait, vite
    seg = np.hypot(*np.diff(T, axis=0).T)
    cum = np.concatenate([[0], np.cumsum(seg)])
    s5 = np.arange(0, cum[-1], 5.0)
    D = np.stack([np.interp(s5, cum, T[:, 0]), np.interp(s5, cum, T[:, 1])], 1)
    cases = {}
    for i, (x, y) in enumerate(D): cases.setdefault((int(x // 50), int(y // 50)), []).append(i)
    def ou_trait(x, y):
        """La distance au trait (75 m au plus) et le point du trait le plus proche (son rang, tous les 5 m)."""
        cx, cy = int(x // 50), int(y // 50)
        best, ib = 1e9, -1
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for i in cases.get((cx + dx, cy + dy), ()):
                    q = (D[i, 0] - x) ** 2 + (D[i, 1] - y) ** 2
                    if q < best: best, ib = q, i
        return (math.sqrt(best), ib) if best < 1e9 else (75.0, -1)
    au_trait = lambda x, y: ou_trait(x, y)[0]
    plis = {}
    def replie(ra, rb):
        """Le trait entre ses points ra et rb est-il un aller-retour (replié en deux : l'aller et le retour à
        moins du tiers de la profondeur l'un de l'autre, et à moins de PLI_MAX m : la même route deux fois), et
        non une boucle ? (Deux routes à 100 ou 200 m l'une de l'autre qui se rejoignent par une épingle, c'est
        une boucle de lacets que la spéciale fait vraiment : en Croatie, en Corse.)"""
        i, j = min(ra, rb), max(ra, rb)
        if (i, j) not in plis:
            seg = D[i:j + 1]
            n = len(seg)
            t = np.arange(n // 2)
            pli = float(np.median(np.hypot(*(seg[t] - seg[n - 1 - t]).T))) if len(t) else 0.0
            fond = float(np.max(np.hypot(*(seg - (seg[0] + seg[-1]) / 2).T)))
            plis[(i, j)] = pli < min(0.35 * fond, PLI_MAX)
        return plis[(i, j)]
    las = [p[0] for p in trait]; los = [p[1] for p in trait]
    marge = 0.006
    d = osm(round(min(las) - marge, 4), round(min(los) - marge / math.cos(math.radians(la0)), 4), round(max(las) + marge, 4), round(max(los) + marge / math.cos(math.radians(la0)), 4))
    noeuds = {e['id']: (e['lat'], e['lon']) for e in d['elements'] if e['type'] == 'node'}
    xy = {k: (float(fx(*v)), float(fy(*v))) for k, v in noeuds.items()}
    defaut = fiche.get('surface', 'terre')
    voisins = {}
    def relie(a, b, cout, sol):
        voisins.setdefault(a, []).append((b, cout, sol))
        voisins.setdefault(b, []).append((a, cout, sol))
    for w in d['elements']:
        if w['type'] != 'way': continue
        sol = sol_de(w.get('tags', {}), defaut)
        for a, b in zip(w['nodes'], w['nodes'][1:]):
            if a not in xy or b not in xy: continue
            (xa, ya), (xb, yb) = xy[a], xy[b]
            l = math.hypot(xb - xa, yb - ya)
            (ea, ra), (eb, rb) = ou_trait(xa, ya), ou_trait(xb, yb)
            e = max(ea, au_trait((xa + xb) / 2, (ya + yb) / 2), eb)
            cout = l * (1 + (e / GUIDE) ** 2)
            # (un tronçon qui saute bien plus loin le long du trait que sa propre longueur coupe une boucle
            # du trait — le goulot d'un tour, le pied d'une série de lacets : on n'y passe pas)
            # (sauf si ce bout de trait est replié sur lui-même : un aller-retour dessiné sur la carte, qu'une
            # spéciale ne fait pas) ; un tronçon court qui saute loin coûte selon ce qu'il saute (là où les deux
            # bras d'une épingle passent à 20 m l'un de l'autre, une simple bretelle couperait deux kilomètres)
            saut = abs(rb - ra) * 5.0
            if ra >= 0 and rb >= 0 and saut > 2 * l + MEME_ENDROIT and not replie(ra, rb): cout = max(cout * RACCOURCI, l + SAUT_COUT * saut)
            relie(a, b, cout, sol)
    # là où OpenStreetMap n'a pas la route (les pistes d'un ranch au Kenya, une piste forestière au Portugal),
    # le trait de la carte lui-même, adouci (il est dessiné à la main, en segments) : un mètre de trait coûte
    # autant qu'un mètre de route à TRAIT_OSM m du trait, on ne le prend donc que faute de mieux. On y monte
    # depuis les nœuds de route à moins de PONT m.
    L = lisse_trait(D)
    for i in range(len(L)):
        xy[('t', i)] = (float(L[i, 0]), float(L[i, 1]))
        if i: relie(('t', i - 1), ('t', i), float(np.hypot(*(L[i] - L[i - 1]))) * CARTE_COUT, 'carte')
    grille = {}
    for k, (x, y) in xy.items():
        if not isinstance(k, tuple) and k in voisins: grille.setdefault((int(x // PONT), int(y // PONT)), []).append(k)
    # (seulement vers une route qui tombe au même endroit du trait : pas vers l'autre branche d'une épingle,
    # ce qui sauterait toute l'épingle)
    rang = {}
    for i in range(len(L)):
        x, y = L[i]
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for k in grille.get((int(x // PONT) + dx, int(y // PONT) + dy), ()):
                    dd = math.hypot(xy[k][0] - x, xy[k][1] - y)
                    if dd >= PONT: continue
                    if k not in rang: rang[k] = ou_trait(*xy[k])[1]
                    if rang[k] >= 0 and abs(rang[k] - 2 * i) * 5.0 <= MEME_ENDROIT: relie(('t', i), k, dd * CARTE_COUT, 'carte')
    n0, n1 = ('t', 0), ('t', len(L) - 1)
    dist = {n0: 0.0}; prec = {}; tas = [(0.0, 0, n0)]
    ordre = 0
    while tas:
        c, _, u = heapq.heappop(tas)
        if u == n1: break
        if c > dist.get(u, 1e18): continue
        for v, w, sol in voisins.get(u, ()):
            if c + w < dist.get(v, 1e18):
                ordre += 1
                dist[v] = c + w; prec[v] = (u, sol); heapq.heappush(tas, (c + w, ordre, v))
    chemin, sols = [n1], []
    while chemin[-1] != n0:
        u, sol = prec[chemin[-1]]
        chemin.append(u); sols.append(sol)
    chemin.reverse(); sols.reverse()
    # (les bouts du trait : jusqu'à la première route, s'il y en a une tout près)
    while len(chemin) > 2 and isinstance(chemin[0], tuple) and not isinstance(chemin[1], tuple) and math.hypot(xy[chemin[0]][0] - xy[chemin[1]][0], xy[chemin[0]][1] - xy[chemin[1]][1]) < PONT:
        chemin.pop(0); sols.pop(0)
    while len(chemin) > 2 and isinstance(chemin[-1], tuple) and not isinstance(chemin[-2], tuple) and math.hypot(xy[chemin[-1]][0] - xy[chemin[-2]][0], xy[chemin[-1]][1] - xy[chemin[-2]][1]) < PONT:
        chemin.pop(); sols.pop()
    P = np.array([xy[k] for k in chemin])
    carte_m = sum(math.hypot(xy[b][0] - xy[a][0], xy[b][1] - xy[a][1]) for a, b, sl in zip(chemin, chemin[1:], sols) if sl == 'carte')
    sols = [defaut if sl == 'carte' else sl for sl in sols]
    # les points d'OpenStreetMap tels quels (le dessin exact des épingles), sans doublons ; la surface du
    # tronçon qui part de chacun
    garde = [0] + [i for i in range(1, len(P)) if math.hypot(*(P[i] - P[i - 1])) > 0.3]
    P = P[garde]
    S = [sols[min(i, len(sols) - 1)] for i in garde]
    segP = np.hypot(*np.diff(P, axis=0).T)
    cumP = np.concatenate([[0], np.cumsum(segP)])
    X, Y = P[:, 0], P[:, 1]
    lat = la0 + Y / 110540.0
    lon = lo0 + X / (111320.0 * math.cos(math.radians(la0)))
    ecart = max(au_trait(x, y) for x, y in zip(X, Y))
    s5P = np.arange(0, cumP[-1], 5.0)
    X5, Y5 = np.interp(s5P, cumP, X), np.interp(s5P, cumP, Y)
    couvre = max(float(np.min(np.hypot(X5 - x, Y5 - y))) for x, y in D[::20])
    # l'altitude tous les ALT_PAS mètres le long de la route (les modèles de terrain n'ont pas plus fin)
    sA = np.arange(0, cumP[-1], ALT_PAS)
    if cumP[-1] - sA[-1] > 1: sA = np.append(sA, cumP[-1])
    laA = la0 + np.interp(sA, cumP, Y) / 110540.0
    loA = lo0 + np.interp(sA, cumP, X) / (111320.0 * math.cos(math.radians(la0)))
    alt, jeux = altitudes(list(zip(laA, loA)))
    out = {
        'rallye': rallye, 'n': sp['n'], 'nom': sp['nom'],
        'source': 'tracé : © les contributeurs d\'OpenStreetMap (ODbL), situé d\'après la carte ' + fiche['carte']
                  + (f' (dont {carte_m / 1000:.1f} km d\'après le trait de la carte, la route manquant à OpenStreetMap)' if carte_m > 50 else '')
                  + ' ; altitude : OpenTopoData (' + '/'.join(jeux) + ')',
        'longueur': round(float(cumP[-1]), 1),
        'carte_m': round(carte_m),
        'points': [[round(float(a), 6), round(float(b), 6), s] for a, b, s in zip(lat, lon, S)],
        'altitudes': [[round(float(s), 1), None if h is None else round(float(h), 1)] for s, h in zip(sA, alt)],
    }
    nom = f"{rallye}-{sp['n']}"
    open(os.path.join(ROUTES, nom + '.json'), 'w', encoding='utf-8').write(json.dumps(out, ensure_ascii=False, separators=(',', ':')) + '\n')
    hs = [h for h in alt if h is not None]
    parts = {}
    for s, l in zip(S, segP): parts[s] = round(parts.get(s, 0) + float(l))
    print(f"{nom} {sp['nom']} : {cumP[-1] / 1000:.2f} km (carte {sp['km']} km), écart au trait {ecart:.0f} m, trait couvert à {couvre:.0f} m près"
          + (f', {carte_m / 1000:.1f} km d\'après le trait (absent d\'OSM)' if carte_m > 50 else '')
          + (' ← À VÉRIFIER' if ecart > ECART_MAX or couvre > ECART_MAX else '')
          + f", altitude {min(hs):.0f}–{max(hs):.0f} m, {parts}")


def simplifie(P, tol):
    """Douglas-Peucker : les indices des points de P (n×2) à garder pour rester à moins de tol du tracé."""
    garde = np.zeros(len(P), bool); garde[0] = garde[-1] = True
    pile = [(0, len(P) - 1)]
    while pile:
        a, b = pile.pop()
        if b - a < 2: continue
        u = P[b] - P[a]; l = np.hypot(*u)
        Q = P[a + 1:b] - P[a]
        dd = np.abs(Q[:, 0] * u[1] - Q[:, 1] * u[0]) / l if l > 1e-9 else np.hypot(Q[:, 0], Q[:, 1])
        j = int(np.argmax(dd))
        if dd[j] > tol:
            garde[a + 1 + j] = True
            pile += [(a, a + 1 + j), (a + 1 + j, b)]
    return np.nonzero(garde)[0]


def lit_circuit(id):
    """Les champs d'une spéciale fabriquée (le format compact, ou l'ancien) : xs, ys, sol, alt au mètre près
    (un point tous les `pas` mètres), et sa fiche."""
    m = json.load(open(os.path.join(CIRCUITS, id + '.json'), encoding='utf-8'))
    if 'compact' in m:
        c = m['compact']
        b = np.frombuffer(zlib.decompress(open(os.path.join(CIRCUITS, id + '.binz'), 'rb').read()), '<f4')
        q = c['points']
        v = {ch: b[i * q:(i + 1) * q].astype(float) for i, ch in enumerate(c['champs'])}
        return m, v, float(c['pas'])
    b = np.frombuffer(open(os.path.join(CIRCUITS, id + '.bin'), 'rb').read(), '<f8')
    v = {}
    for ch in ('xs', 'ys', 'sol', 'alt'):
        if ch in m['index']:
            o, n = m['index'][ch]; v[ch] = b[o:o + n].astype(float)
    o, n = m['index']['scalaires']
    return m, v, float(b[o + 1])


def apercu(id):
    """L'aperçu d'une spéciale pour l'écran de choix : son tracé du départ à l'arrivée, simplifié (en mètres
    entiers depuis le coin de son cadre), la surface de chaque tronçon, où tombent ses intermédiaires et
    ses sauts, sa longueur, son sommet et ce qu'elle grimpe."""
    m, v, pas = lit_circuit(id)
    i0, i1 = int(m['depart'] / pas), int(math.ceil(m['arrivee'] / pas))
    P = np.stack([v['xs'][i0:i1 + 1], v['ys'][i0:i1 + 1]], 1)
    taille = max(np.ptp(P[:, 0]), np.ptp(P[:, 1]))
    k = simplifie(P, max(2.0, taille / 500))
    sol = v['sol'][i0:i1 + 1] if 'sol' in v else np.zeros(len(P))
    # (la surface d'un tronçon : celle qu'il a le plus souvent)
    sols = ''
    for a, b in zip(k, list(k[1:]) + [k[-1] + 1]):
        sols += str(int(np.bincount(np.round(sol[a:max(b, a + 1)]).astype(int), minlength=4).argmax()))
    o = P[k].min(0)
    pos = lambda s: int(np.argmin(np.abs(k - (s / pas - i0))))
    trems = [t[0] if isinstance(t, list) else t for t in m.get('tremplins', [])]
    out = {'id': id, 'nom': m['nom'], 'km': round((m['arrivee'] - m['depart']) / 1000, 2),
           'trace': [int(round(x)) for q in (P[k] - o) for x in q], 'sols': sols,
           'inters': [pos(s) for s in m.get('intermediaires', [])], 'sauts': [pos(s) for s in trems],
           'decor': m.get('decor', 'foret')}
    # (les surfaces de la route, chacune une fois, dans l'ordre où on les rencontre, dès 30 m d'affilée)
    surf, c, n = [], -1, 0
    for x in np.round(sol).astype(int):
        n = n + 1 if x == c else 1
        c = x
        if n * pas >= 30 and x not in surf: surf.append(int(x))
    out['surfaces'] = surf
    if 'alt' in v:
        a = v['alt'][i0:i1 + 1]
        out['sommet'] = int(round(a.max())); out['denivele'] = int(round(a.max() - a.min()))
    return out, o


def index():
    rallyes = []
    for f in sorted(os.listdir(FICHES)):
        if not f.endswith('.json'): continue
        fiche = json.load(open(os.path.join(FICHES, f), encoding='utf-8'))
        r = {k: fiche[k] for k in ('id', 'nom', 'nom_en', 'pays', 'pays_en', 'lieu', 'lieu_en', 'decor', 'surface') if k in fiche}
        r['speciales'] = []
        la0 = lo0 = None
        for sp in fiche['speciales']:
            id = f"{fiche['id']}-{sp['n']}"
            if not os.path.exists(os.path.join(CIRCUITS, id + '.json')): continue
            a, o = apercu(id)
            a['nom'] = sp['nom']
            # où tombe la spéciale dans le rallye (le premier point de sa route, en mètres depuis celui de la
            # première ; x vers l'est, y vers le sud) : de quoi les dessiner toutes sur la carte du rallye
            p0 = json.load(open(os.path.join(ROUTES, id + '.json'), encoding='utf-8'))['points'][0]
            if la0 is None: la0, lo0 = p0[0], p0[1]
            a['o'] = [int(round((p0[1] - lo0) * 111320.0 * math.cos(math.radians(la0)) + o[0])), int(round(-(p0[0] - la0) * 110540.0 + o[1]))]
            r['speciales'].append(a)
        if r['speciales']: rallyes.append((fiche.get('ordre', 99), r))
    rallyes = [r for _, r in sorted(rallyes, key=lambda q: q[0])]
    prem = {'id': 'premieres', 'decor': 'foret', 'surface': 'terre', 'speciales': []}
    for id in PREMIERES:
        if os.path.exists(os.path.join(CIRCUITS, id + '.json')):
            a, _ = apercu(id)
            prem['speciales'].append(a)
    if prem['speciales']: rallyes.append(prem)
    open(INDEX, 'w', encoding='utf-8').write(json.dumps({'rallyes': rallyes}, ensure_ascii=False, separators=(',', ':')) + '\n')
    n = sum(len(r['speciales']) for r in rallyes)
    print(f"{INDEX} : {len(rallyes)} rallyes, {n} spéciales, {os.path.getsize(INDEX) // 1024} Ko")


if __name__ == '__main__':
    if len(sys.argv) >= 2 and sys.argv[1] == 'index': index(); raise SystemExit
    if len(sys.argv) < 3: raise SystemExit(__doc__ or 'rallyes.py importe <rallye> <carte> | route <rallye> [n°…] | index')
    if sys.argv[1] == 'importe': importe(sys.argv[2], sys.argv[3])
    elif sys.argv[1] == 'route': route(sys.argv[2], [int(x) for x in sys.argv[3:]])
