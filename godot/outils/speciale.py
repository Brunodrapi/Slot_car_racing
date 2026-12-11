#!/usr/bin/env python3
# GRIP RALLYE : UNE SPÉCIALE POINT À POINT, D'APRÈS UN TRACÉ DESSINÉ.
#
#   python3 godot/outils/speciale.py [croquis]
#
# Lit godot/outils/speciales/<id>.json (le trait d'un croquis, en pixels, avec son échelle, le départ,
# l'arrivée et les intermédiaires) et écrit godot/donnees/circuits/<id>.json/.bin, dans le format des
# circuits (tools/godot-exporte.js), que Piste.charge lit tel quel. Ce que la spéciale a en plus :
#   - « ouverte » : la route ne se referme pas. Le dernier point ne mène pas au premier ; la voiture part
#     du départ et s'arrête après l'arrivée, sans tour ;
#   - depart, arrivee, intermediaires : leurs abscisses, en mètres ;
#   - foret_E_L/R, foret_G_L/R : la lisière de la forêt, de chaque côté (E, du centre de la route) et
#     jusqu'où elle s'étend (G, là où commence le terrain d'un autre bout de la route) ; E >= G : pas de
#     forêt (une clairière, l'intérieur d'une épingle).
#
# Le trait est lissé (un croquis tremble), sa courbure bornée, puis la route est posée dessus : sa
# largeur varie un peu, la trajectoire idéale est celle de courbure minimale (comme js/track.js,
# _minCurvature), les deux autres lignes s'en écartent d'une part de la place.
#
# PLUSIEURS SPÉCIALES, PLUSIEURS ENVIRONNEMENTS (Bruno : « Il faut maintenant créer plusieurs spéciales avec
# plusieurs environnement notamment monte Carlo avec la spécial qui finie [sur] la glace avec moins
# d'adhérence. Pareil des spéciales dans la neige très glissantes ») : le fichier d'une spéciale peut aussi
#   - tracer la route « à la tortue » (tortue) plutôt qu'au croquis : ["D", longueur] une ligne droite,
#     ["V", rayon, degrés] un virage (positif : à droite à l'écran), en mètres ; le départ, l'arrivée, les
#     intermédiaires et les surfaces se donnent alors en mètres depuis le début du tracé (*_m) ;
#   - changer de surface en route (surfaces : [[où, "asphalte" | "terre" | "neige" | "glace"], …]) : la
#     surface de chaque point est écrite (sol : 0 terre, 1 asphalte, 2 neige, 3 glace), l'adhérence qui va
#     avec est celle de Rallye.ADHERENCES ;
#   - choisir son décor (decor : "foret", "montagne", "neige"), sa largeur (demi), son lissage (lisse) et ce
#     qui reste de route après l'arrivée (apres).
#
# L'ALTITUDE ET LES TREMPLINS (Bruno : « Pour monte Carlo il faudrait une gestion de l'altitude pour monter.
# De la même manière il faudrait aussi pouvoir sauter avec des tremplins comme en rally ») :
#   - altitudes : [[où, mètres], …] le profil de la route, droit d'une marque à l'autre puis lissé
#     (ALT_LISSE) ; écrit point par point (alt, en mètres) avec sa pente (pente, en m par m) ;
#   - tremplins : [[où, hauteur, montée, descente], …] une bosse posée sur le profil : la route monte de
#     `hauteur` mètres sur `montée` mètres, une lèvre franche, puis redescend sur `descente` mètres ; lancée,
#     la voiture décolle à la lèvre (Voiture._vol). Leurs abscisses (la lèvre) vont dans la fiche (tremplins).
# Les « où » sont des mètres du tracé à la tortue, ou de la route finale pour un croquis.
import json, math, os, sys
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, '..', 'donnees', 'circuits')
ID = sys.argv[1] if len(sys.argv) > 1 else 'croquis'

LISSE = 7.0          # le lissage du trait (écart type, m) : les tremblements de la main disparaissent
K_MAX = 1 / 13.0     # la courbure la plus forte (1/m) : une épingle de 13 m de rayon au centre de la route
DEMI = 4.1           # la demi-largeur moyenne de la route (m) : une route forestière de 8 m
DEMI_VAR = 0.35      # … qui varie d'autant
MARGE = 1.7          # la trajectoire idéale reste à tant du bord (comme js/track.js)
APRES = 160.0        # la route continue après l'arrivée : de quoi s'arrêter
LISIERE = (7.0, 15.0)  # la forêt commence entre tant et tant de mètres du bord de la route
CLAIRIERE = 26.0     # … plus loin dans les clairières
FORET_MAX = 110.0    # et s'étend au plus jusqu'à tant du centre de la route
COUTURE = 1.5        # chaque pan de forêt déborde d'autant sur son voisin : pas de fente d'herbe entre eux
ALT_LISSE = 15.0     # le profil, lissé sur tant de mètres (écart type) : pas de cassure entre deux pentes
TREMPLIN = (1.2, 16.0, 14.0)  # un tremplin par défaut : sa hauteur, sa montée, sa descente (m)


SOLS = {'terre': 0, 'asphalte': 1, 'neige': 2, 'glace': 3}


def tortue(ops, pas=0.5):
    """Le tracé à la tortue : ["D", l] tout droit, ["V", rayon, degrés] un virage (positif : à droite à
    l'écran, y vers le bas). Rend les points et la distance parcourue jusqu'à chacun."""
    x, y, th = 0.0, 0.0, 0.0
    pts, cum = [(x, y)], [0.0]
    for op in ops:
        if op[0] == 'D':
            l, dth = float(op[1]), 0.0
        else:
            a = math.radians(float(op[2]))
            l, dth = float(op[1]) * abs(a), a
        n = max(1, int(math.ceil(l / pas)))
        for _ in range(n):
            th += dth / n / 2
            x += math.cos(th) * l / n; y += math.sin(th) * l / n
            th += dth / n / 2
            pts.append((x, y)); cum.append(cum[-1] + l / n)
    return np.array(pts), np.array(cum)


def lit():
    """Le tracé (en mètres) et ses marques (départ, arrivée, intermédiaires, surfaces), en points du tracé."""
    d = json.load(open(os.path.join(ICI, 'speciales', ID + '.json'), encoding='utf-8'))
    if 'tortue' in d:
        pts, cum = tortue(d['tortue'])
        au = lambda m: [float(np.interp(m, cum, pts[:, 0])), float(np.interp(m, cum, pts[:, 1]))]
        d['depart'] = au(d['depart_m']); d['arrivee'] = au(d['arrivee_m'])
        d['intermediaires'] = [au(m) for m in d.get('intermediaires_m', [])]
        d['surfaces'] = [[au(m), sol] for m, sol in d.get('surfaces', [])]
        d['_au'] = au
        return d, 1.0, pts
    e = float(d['echelle'])
    pts = np.array(d['trace'], float) * e
    return d, e, pts


def reechantillonne(pts, pas):
    seg = np.hypot(*np.diff(pts, axis=0).T)
    cum = np.concatenate([[0], np.cumsum(seg)])
    s = np.arange(0, cum[-1], pas)
    return np.stack([np.interp(s, cum, pts[:, 0]), np.interp(s, cum, pts[:, 1])], 1), cum[-1]


def gauss(a, sigma):
    """Lissage gaussien d'un tableau ouvert : prolongé aux deux bouts dans la direction du bout."""
    if sigma <= 0: return a.copy()
    r = int(4 * sigma)
    k = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2)
    k /= k.sum()
    deb = a[0] + (a[0] - a[min(4, len(a) - 1)]) / 4 * np.arange(r, 0, -1)[:, None] if a.ndim == 2 else a[0] + (a[0] - a[min(4, len(a) - 1)]) / 4 * np.arange(r, 0, -1)
    fin = a[-1] + (a[-1] - a[-5]) / 4 * np.arange(1, r + 1)[:, None] if a.ndim == 2 else a[-1] + (a[-1] - a[-5]) / 4 * np.arange(1, r + 1)
    b = np.concatenate([deb, a, fin])
    if a.ndim == 2:
        return np.stack([np.convolve(b[:, j], k, 'valid') for j in range(a.shape[1])], 1)
    return np.convolve(b, k, 'valid')


def cap_courbure(p):
    d = np.gradient(p, axis=0)
    th = np.unwrap(np.arctan2(d[:, 1], d[:, 0]))
    return th, np.gradient(th)


def lisse_ouvert(a, w):
    """Moyenne glissante (js/track.js, Track.smooth) sur un tableau ouvert : la fenêtre se resserre aux bouts."""
    if w <= 0: return a.copy()
    c = np.concatenate([[0], np.cumsum(a)])
    n = len(a)
    i = np.arange(n)
    lo = np.maximum(0, i - w); hi = np.minimum(n, i + w + 1)
    return (c[hi] - c[lo]) / (hi - lo)


def min_courbure(xs, ys, nx, ny, lo, hi, passes=120):
    """js/track.js, _minCurvature, sur une route ouverte : les bouts tiennent leurs voisins."""
    N = len(xs)
    a = (lo + hi) / 2
    at = lambda i: np.clip(i, 0, N - 1)
    idx = np.arange(N)
    for h in [64, 32, 16, 8, 4, 2, 1]:
        if h * 4 >= N: continue
        p, q = at(idx - h), at(idx + h)
        for _ in range(passes):
            px, py = xs + nx * a, ys + ny * a
            dx = px[p] - 2 * px + px[q]
            dy = py[p] - 2 * py + py[q]
            g = (nx * (dx[p] - 2 * dx + dx[q]) + ny * (dy[p] - 2 * dy + dy[q])) / 6
            a = np.clip(a - 0.5 * g, lo, hi)
    return a


def bride(a, lim):
    """js/track.js, _limitLines : la ligne ne traverse pas la route plus vite que `lim` m par m."""
    a = a.copy()
    for _ in range(2):
        for i in range(1, len(a)): a[i] = min(max(a[i], a[i - 1] - lim), a[i - 1] + lim)
        for i in range(len(a) - 2, -1, -1): a[i] = min(max(a[i], a[i + 1] - lim), a[i + 1] + lim)
    return lisse_ouvert(a, 4)


def courbure_ligne(xs, ys, nx, ny, lat):
    """js/track.js, _lineCurvatures : le cercle par trois points de la ligne."""
    px, py = xs + nx * lat, ys + ny * lat
    N = len(xs)
    out = np.zeros(N)
    for i in range(1, N - 1):
        ax, ay = px[i] - px[i - 1], py[i] - py[i - 1]
        bx, by = px[i + 1] - px[i], py[i + 1] - py[i]
        la, lb = math.hypot(ax, ay), math.hypot(bx, by)
        if la < 1e-4 or lb < 1e-4: continue
        d = math.atan2(by, bx) - math.atan2(ay, ax)
        d = (d + math.pi) % (2 * math.pi) - math.pi
        out[i] = 2 * d / (la + lb)
    out[0], out[-1] = out[1], out[-2]
    return lisse_ouvert(out, 2)


def bruit(n, echelle, graine):
    """Un bruit lisse de -1 à 1 le long de la route, qui change sur `echelle` mètres."""
    h = np.random.default_rng(graine)
    m = n // int(echelle) + 3
    v = h.uniform(-1, 1, m)
    s = np.arange(n) / echelle
    i = np.floor(s).astype(int)
    t = s - i
    t = t * t * (3 - 2 * t)
    return v[i] * (1 - t) + v[i + 1] * t


def lisiere(xs, ys, nx, ny, E):
    """Pour chaque point et chaque côté, jusqu'où la forêt s'étend : on avance le long de la normale tant
    que le point le plus proche de la route reste ce point-là (la cellule de Voronoï du point). Au-delà,
    c'est le terrain d'un autre bout de la route, ou l'autre bras d'une épingle. Les deux pans voisins se
    recouvrent de COUTURE mètres (la lisière de l'autre est bien plus loin)."""
    N = len(xs)
    sous = np.arange(0, N, 2)
    cx, cy = xs[sous], ys[sous]
    G = {}
    for cote, nom in [(1.0, 'L'), (-1.0, 'R')]:
        g = np.full(N, FORET_MAX)
        actif = np.ones(N, bool)
        for t in np.arange(1.0, FORET_MAX + 1e-9, 1.0):
            ii = np.nonzero(actif)[0]
            if not len(ii): break
            rx = xs[ii] + nx[ii] * cote * t
            ry = ys[ii] + ny[ii] * cote * t
            for c0 in range(0, len(ii), 800):
                bloc = slice(c0, c0 + 800)
                d2 = (rx[bloc, None] - cx[None, :]) ** 2 + (ry[bloc, None] - cy[None, :]) ** 2
                j = sous[np.argmin(d2, 1)]
                sort = np.abs(j - ii[bloc]) > 6
                g[ii[bloc][sort]] = min(FORET_MAX, t + COUTURE)
                actif[ii[bloc][sort]] = False
        G[nom] = g
    return G


def bosse(N, i0, h, montee, descente):
    """Un tremplin dont la lèvre est au point i0 : la pente monte en douceur jusqu'à sa valeur, la tient
    jusqu'à la lèvre, bascule d'un coup, descend et se raplanit ; la hauteur est exactement h."""
    pas = 0.05
    x = np.arange(-montee - 2, descente + 2, pas)
    p = np.zeros(len(x))
    u = (x + montee) / montee
    m = (u >= 0) & (x < 0)
    p[m] = np.minimum(1, u[m] / 0.3)
    v = x / descente
    m2 = (x >= 0) & (v < 1)
    p[m2] = -np.minimum(1, (1 - v[m2]) / 0.3)
    haut = np.cumsum(np.where(p > 0, p, 0)) * pas
    bas = np.cumsum(np.where(p < 0, p, 0)) * pas
    z = haut / haut[-1] * h + bas / -bas[-1] * h
    z = gauss(z, 1.0 / pas)                     # la lèvre arrondie sur un mètre : elle reste franche
    return np.interp(np.arange(N) - i0, x, z, left=0.0, right=0.0)


def main():
    global DEMI, APRES
    d, e, brut = lit()
    DEMI = float(d.get('demi', DEMI))
    APRES = float(d.get('apres', APRES))
    # le trait, au mètre, lissé ; puis la courbure bornée par des lissages locaux
    p, _ = reechantillonne(brut, 1.0)
    p = gauss(p, float(d.get('lisse', LISSE)))
    for _ in range(40):
        p, _ = reechantillonne(p, 1.0)
        th, k = cap_courbure(p)
        trop = np.abs(k) > K_MAX
        if not trop.any(): break
        poids = np.clip(gauss(trop.astype(float), 6) * 3, 0, 1)[:, None]
        p = p * (1 - poids) + gauss(p, 4) * poids
    # le départ, l'arrivée et les intermédiaires : le point du trait le plus proche de chaque marque
    proche = lambda m: int(np.argmin(np.hypot(p[:, 0] - m[0] * e, p[:, 1] - m[1] * e)))
    iDep, iArr = proche(d['depart']), proche(d['arrivee'])
    inters = sorted(proche(m) for m in d['intermediaires'])
    # après l'arrivée : la route continue dans l'axe, en douceur, sur APRES mètres
    p = p[:iArr + 40]
    th, _ = cap_courbure(p)
    t0 = th[-1]
    rallonge = [p[-1] + np.array([math.cos(t0), math.sin(t0)]) * (j + 1) for j in range(int(APRES))]
    p = np.concatenate([p, np.array(rallonge)])
    p = gauss(p, 3)
    p, longueur = reechantillonne(p, 1.0)
    N = len(p)
    xs, ys = p[:, 0].copy(), p[:, 1].copy()
    th, _ = cap_courbure(p)
    k = lisse_ouvert(np.gradient(th), 2)
    th = (th + math.pi) % (2 * math.pi) - math.pi
    nx, ny = np.sin(th), -np.cos(th)
    proche = lambda m: int(np.argmin(np.hypot(xs - m[0] * e, ys - m[1] * e)))
    iDep, iArr = proche(d['depart']), proche(d['arrivee'])
    inters = sorted(proche(m) for m in d['intermediaires'])
    # la surface de chaque point : celle de la dernière marque passée (de la terre sans marque)
    sol = np.zeros(N)
    for m, nom in sorted(((proche(m), nom) for m, nom in d.get('surfaces', [])), key=lambda q: q[0]):
        sol[m:] = SOLS[nom]
    # l'altitude : le profil, droit d'une marque à l'autre, lissé ; puis les tremplins posés dessus
    ou = (lambda m: proche(d['_au'](m))) if '_au' in d else (lambda m: int(round(m)))
    alt = np.zeros(N)
    if d.get('altitudes'):
        marques = sorted((ou(m), float(a)) for m, a in d['altitudes'])
        alt = gauss(np.interp(np.arange(N), [q[0] for q in marques], [q[1] for q in marques]), float(d.get('alt_lisse', ALT_LISSE)))
    tremplins = []
    for t in d.get('tremplins', []):
        h, montee, descente = (list(t[1:]) + list(TREMPLIN)[len(t) - 1:])[:3]
        i0 = ou(t[0])
        alt = alt + bosse(N, i0, float(h), float(montee), float(descente))
        tremplins.append(float(i0))
    pente = np.gradient(alt)
    # la route : un peu plus large par endroits
    hw = DEMI + DEMI_VAR * bruit(N, 120, 3)
    hwL = hw + 0.15 * bruit(N, 60, 4)
    hwR = hw - 0.15 * bruit(N, 60, 4)
    # les lignes
    lo = -np.maximum(0.2, hwR - MARGE)
    hi = np.maximum(0.2, hwL - MARGE)
    racing = bride(min_courbure(xs, ys, nx, ny, lo, hi), 0.3)
    jaune = bride(racing + 0.5 * (hi - racing), 0.3)
    bleu = bride(racing - 0.5 * (racing - lo), 0.3)
    lignes = {'racing': racing, 'jaune': jaune, 'bleu': bleu}
    lineK = {n: courbure_ligne(xs, ys, nx, ny, a) for n, a in lignes.items()}
    # la forêt : sa lisière, à une distance du bord qui varie, plus loin dans quelques clairières
    G = lisiere(xs, ys, nx, ny, None)
    foret = {}
    for c, (hwc, g0) in {'L': (hwL, 11), 'R': (hwR, 12)}.items():
        f = LISIERE[0] + (LISIERE[1] - LISIERE[0]) * (0.5 + 0.5 * bruit(N, 90, g0))
        clair = np.clip(bruit(N, 260, g0 + 10) * 3 - 1.6, 0, 1)
        E = hwc + f + clair * (CLAIRIERE - f)
        foret['E_' + c] = E
        foret['G_' + c] = G[c]
    # les données, dans le format de tools/godot-exporte.js
    morceaux, index, pos = [], {}, 0
    def pose(nom, v):
        nonlocal pos
        a = np.asarray(v, '<f8')
        index[nom] = [pos, len(a)]
        morceaux.append(a.tobytes())
        pos += len(a)
    for nom, v in [('xs', xs), ('ys', ys), ('th', th), ('nx', nx), ('ny', ny), ('k', k), ('hwL', hwL), ('hwR', hwR), ('kerb', np.zeros(N))]:
        pose(nom, v)
    for nom in ['racing', 'jaune', 'bleu']:
        pose('ligne_' + nom, lignes[nom]); pose('lineK_' + nom, lineK[nom])
    for c in ['L', 'R']:
        pose('asphaltW_' + c, np.zeros(N)); pose('bacW_' + c, np.zeros(N))
    pose('plaques', []); pose('barrieres', []); pose('croisements', [])
    pose('scalaires', [N, 1.0, float(N), float(hw.mean()), 16.0, float(2 * hw.mean())])
    pose('stands', [])
    for c in ['L', 'R']:
        pose('foret_E_' + c, foret['E_' + c]); pose('foret_G_' + c, foret['G_' + c])
    pose('sol', sol)
    pose('alt', alt); pose('pente', pente)
    BF = ['ax', 'ay', 'bx', 'by', 'tx', 'ty', 'nx', 'ny', 'len', 'half', 's', 'side', 'level']
    meta = {
        'id': ID, 'nom': d['nom'], 'pays': '', 'drapeau': '', 'theme': 'forest', 'tours': 1, 'asphalte': False,
        'plaques': 0, 'barriere': {'champs': BF + ['pneus']},
        'bornes': {'minX': float(xs.min()), 'minY': float(ys.min()), 'maxX': float(xs.max()), 'maxY': float(ys.max())},
        'index': index, 'projecteurs': [], 'tunnels': [],
        'ouverte': True, 'depart': float(iDep), 'arrivee': float(iArr), 'intermediaires': [float(i) for i in inters],
        'decor': d.get('decor', 'foret'), 'lieu': d.get('lieu', ''), 'tremplins': sorted(tremplins),
    }
    os.makedirs(SORTIE, exist_ok=True)
    open(os.path.join(SORTIE, ID + '.bin'), 'wb').write(b''.join(morceaux))
    open(os.path.join(SORTIE, ID + '.json'), 'w', encoding='utf-8').write(json.dumps(meta, ensure_ascii=False) + '\n')
    ak = np.abs(k)
    print(f'{ID} : {N} points, départ à {iDep} m, arrivée à {iArr} m (spéciale de {iArr - iDep} m), intermédiaires {inters}')
    print(f'  courbure max {ak.max():.3f} (rayon {1 / ak.max():.1f} m), {np.sum(ak > 0.05)} m sous 20 m de rayon')
    noms = {v: k for k, v in SOLS.items()}
    print('  surfaces : ' + ', '.join(f'{noms[int(c)]} {np.sum(sol[iDep:iArr] == c):.0f} m' for c in sorted(set(sol[iDep:iArr]))))
    if d.get('altitudes') or tremplins:
        a = alt[iDep:iArr]
        print(f'  altitude : {alt[iDep]:.0f} m au départ, {alt[iArr]:.0f} m à l\'arrivée, de {a.min():.0f} à {a.max():.0f} m ; pente de {pente[iDep:iArr].min() * 100:.1f} à {pente[iDep:iArr].max() * 100:.1f} %' + (f' ; tremplins à {[int(q) for q in tremplins]}' if tremplins else ''))
    print(f'  forêt : présente sur {np.mean(foret["G_L"] > foret["E_L"] + 2) * 100:.0f} % à gauche, {np.mean(foret["G_R"] > foret["E_R"] + 2) * 100:.0f} % à droite')


if __name__ == '__main__':
    main()
