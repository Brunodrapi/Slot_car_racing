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
#   - choisir son décor (decor : "foret", "montagne", "neige", ou celui d'un rallye, ForetVue.DECORS : "savane",
#     "maquis", "grece"…), sa largeur (demi), son lissage (lisse) et ce qui reste de route après l'arrivée (apres).
#
# L'ALTITUDE ET LES TREMPLINS (Bruno : « Pour monte Carlo il faudrait une gestion de l'altitude pour monter.
# De la même manière il faudrait aussi pouvoir sauter avec des tremplins comme en rally ») :
#   - altitudes : [[où, mètres], …] le profil de la route, droit d'une marque à l'autre puis lissé
#     (ALT_LISSE) ; écrit point par point (alt, en mètres) avec sa pente (pente, en m par m) ;
#   - tremplins : [[où, hauteur, montée, descente], …] une bosse posée sur le profil : la route monte de
#     `hauteur` mètres sur `montée` mètres, une lèvre franche, puis redescend sur `descente` mètres ; lancée,
#     la voiture décolle à la lèvre (Voiture._vol). Leurs abscisses (la lèvre) vont dans la fiche (tremplins).
# Les « où » sont des mètres du tracé à la tortue, ou de la route finale pour un croquis.
#
# LES RALLYES SUR DE VRAIES ROUTES (outils/rallyes.py ; Bruno : « tu peux me refaire les rally avec les
# différentes spéciales ») : `speciale.py <rallye>-<n°>` lit la route (outils/rallyes/routes/<id>.json : les
# points d'OpenStreetMap tous les 10 m, leur altitude) et la fiche du rallye (outils/rallyes/<rallye>.json :
# le décor, la surface, la largeur, les sauts…). La route y est la vraie : on ne fait que l'adoucir là où une
# épingle est plus serrée que K_MAX, la prolonger tout droit avant le départ (AVANT) et après l'arrivée.
# L'altitude est celle du terrain (lissée), les intermédiaires partagent la spéciale en parts égales, les
# sauts (sauts_km par km) vont sur les lignes droites (droites sur tout le vol), de préférence sur une
# crête ; à Monte-Carlo, le verglas (verglas : au-dessus de tant de mètres, des plaques de glace et de
# neige). Écrit en COMPACT
# (donnees/circuits/<id>.json et .binz) : un point tous les PAS_COMPACT mètres, en flottants 32 bits
# compressés, sans ce que Piste.charge recalcule (le cap, la courbure, les normales, la pente).
import json, math, os, sys, zlib
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, '..', 'donnees', 'circuits')
ID = sys.argv[1] if len(sys.argv) > 1 else 'croquis'

LISSE = 7.0          # le lissage du trait (écart type, m) : les tremblements de la main disparaissent
K_MAX = 1 / 13.0     # la courbure la plus forte (1/m) : une épingle de 13 m de rayon au centre de la route
K_MAX_REEL = 1 / 5.5 # … sur une vraie route, celle de ses épingles (5,5 m de rayon au centre au plus serré) :
                     # quelques lissages locaux seulement, sinon l'épingle se rétracte et disparaît
K_DUR_REEL = 1 / 4.6 # … et jamais plus serré que cela (un angle de carrefour d'OpenStreetMap, adouci de près)
K_POINTE = 1 / 3.5   # ce qui reste plus serré que cela après les lissages : deux branches qui se rejoignent
                     # en pointe (un demi-tour en V à un carrefour, le Mexique), pris plus tôt…
DEMI_TOUR = 6.5      # … d'une courbe de ce rayon (m)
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
VOL_MAX = 100        # un tremplin d'où l'on volerait plus loin que cela (m) n'est pas posé…
ECART_VOL = 1.5      # … ni là où les lignes s'écartent de plus que cela de leur direction pendant le vol (m)
V_MAX = 76.0         # la vitesse estimée le long de la ligne (m/s) : au plus celle-là (275 km/h)…
V_TRAVERS = 22.0     # … ce qu'un virage permet (m/s² en travers), en accélérant de 6 m/s², en freinant de 12
                     # (calé sur le pilote automatique : à 10 % près de ses vitesses aux tremplins)
VOL_REEL = 0.8       # le vol mesuré : au plus 0,8 fois le calcul (la lèvre arrondie, la hauteur tirée au sort)
GRAVITE = 9.81       # (Rallye.GRAVITE)
AVANT = 90.0         # une vraie route : la ligne droite avant le départ (m)
ALT_LISSE_REEL = 60.0  # … son altitude : le terrain sous la route, lissé sur tant de mètres (le modèle de
                       # terrain mêle le talus à la route : des pentes de 60 % sur une route qui en fait 8)…
PENTE_MAX = 0.13       # … une pente qui ne dépasse pas cela…
BOMBE_MAX = 0.003      # … et des bosses assez rondes (la courbure du profil, 1/m) pour qu'on ne décolle pas
                       # avant 200 km/h : on ne vole que sur les tremplins
PAS_COMPACT = 4      # le format compact : un point tous les tant de mètres
REEL = os.path.join(ICI, 'rallyes')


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


def lit_reel():
    """Une vraie route (outils/rallyes.py) : ses points en mètres (x vers l'est, y vers le sud : le haut de
    l'écran est le nord), la ligne droite d'avant le départ, et ce que dit la fiche du rallye."""
    r = json.load(open(os.path.join(REEL, 'routes', ID + '.json'), encoding='utf-8'))
    f = json.load(open(os.path.join(REEL, r['rallye'] + '.json'), encoding='utf-8'))
    P = np.array([[q[0], q[1]] for q in r['points']])
    la0, lo0 = P[0]
    xy = np.stack([(P[:, 1] - lo0) * 111320.0 * math.cos(math.radians(la0)), -(P[:, 0] - la0) * 110540.0], 1)
    t0 = xy[min(3, len(xy) - 1)] - xy[0]
    t0 /= np.hypot(*t0)
    avant = np.array([xy[0] - t0 * (AVANT - j) for j in range(int(AVANT))])
    pts = np.concatenate([avant, xy])
    cum = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
    au = lambda m: [float(np.interp(m, cum, pts[:, 0])), float(np.interp(m, cum, pts[:, 1]))]
    L = cum[-1]
    d = {k: v for k, v in f.items() if k not in ('speciales', 'id', 'nom', 'carte')}
    d['nom'] = next((s['nom'] for s in f['speciales'] if s['n'] == r['n']), r['nom'])
    d['rallye'] = r['rallye']
    d['lieu'] = f['nom'] + ' · ' + f.get('pays', '')
    d['source'] = r['source']
    d['depart_m'] = AVANT; d['arrivee_m'] = L
    km = (L - AVANT) / 1000
    parts = 4 if km > 6 else 3
    d['intermediaires'] = [au(AVANT + (L - AVANT) * k / parts) for k in range(1, parts)]
    d['depart'] = au(AVANT); d['arrivee'] = au(L)
    d['surfaces'] = [[au(0), f.get('surface', 'terre')]]
    # de quoi s'arrêter après l'arrivée : une vraie spéciale peut finir dans une ligne droite à 250 km/h (il
    # faut alors 165 m sur la terre, le Kenya tapait le tronc du bout) ; sur la neige, le verglas, on freine
    # moins (le STOP lui-même reste à Rallye.stop : on le dépasse un peu, lancé)
    if 'apres' not in d: d['apres'] = 480 if f.get('surface') in ('neige', 'glace') or 'verglas' in f else 330
    A = [q for q in r['altitudes'] if q[1] is not None]
    d['altitudes'] = [[0.0, A[0][1]]] + [[AVANT + s * (L - AVANT) / r['longueur'], h] for s, h in A]
    d['_au'] = au
    d['_brut'] = (pts, cum)
    d['_reel'] = True
    d['_longueur'] = L
    return d, 1.0, pts


def lit():
    """Le tracé (en mètres) et ses marques (départ, arrivée, intermédiaires, surfaces), en points du tracé."""
    if not os.path.exists(os.path.join(ICI, 'speciales', ID + '.json')) and os.path.exists(os.path.join(REEL, 'routes', ID + '.json')):
        return lit_reel()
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


def lisiere_vite(xs, ys, nx, ny):
    """Comme lisiere, sans marcher le long de la normale : la cellule de Voronoï du point i s'arrête, le long
    de sa normale n, au premier point j lointain (|j - i| > 6) dont elle croise la médiatrice, à
    t = |d|² / (2 n·d) (d = Pj - Pi, n·d > 0). Par blocs de points, avec les seuls voisins à portée."""
    N = len(xs)
    P = np.stack([xs, ys], 1)
    G = {'L': np.full(N, FORET_MAX), 'R': np.full(N, FORET_MAX)}
    B = 256
    for i0 in range(0, N, B):
        i1 = min(N, i0 + B)
        lo = P[i0:i1].min(0) - 2 * FORET_MAX - 2; hi = P[i0:i1].max(0) + 2 * FORET_MAX + 2
        J = np.nonzero((P[:, 0] > lo[0]) & (P[:, 0] < hi[0]) & (P[:, 1] > lo[1]) & (P[:, 1] < hi[1]))[0]
        ii = np.arange(i0, i1)
        dx = P[J, 0][None, :] - P[ii, 0][:, None]
        dy = P[J, 1][None, :] - P[ii, 1][:, None]
        loin = np.abs(J[None, :] - ii[:, None]) > 6
        d2 = dx * dx + dy * dy
        for cote, nom in [(1.0, 'L'), (-1.0, 'R')]:
            nd = cote * (nx[ii][:, None] * dx + ny[ii][:, None] * dy)
            ok = loin & (nd > 1e-6)
            tt = np.where(ok, d2 / (2 * np.where(ok, nd, 1.0)), np.inf)
            G[nom][ii] = np.minimum(FORET_MAX, tt.min(1) + COUTURE)
    return G


def profil(brut, pente_max):
    """Le profil d'une vraie route, d'après le terrain sous elle : lissé (ALT_LISSE_REEL), sa pente bornée
    (pente_max, d'un bout à l'autre puis en revenant), adouci, puis ses bosses arrondies (BOMBE_MAX)."""
    a = gauss(brut, ALT_LISSE_REEL)
    for _ in range(3):
        for i in range(1, len(a)): a[i] = min(max(a[i], a[i - 1] - pente_max), a[i - 1] + pente_max)
        for i in range(len(a) - 2, -1, -1): a[i] = min(max(a[i], a[i + 1] - pente_max), a[i + 1] + pente_max)
        a = gauss(a, 12.0)
    for _ in range(60):
        c = np.gradient(np.gradient(a))
        trop = c < -BOMBE_MAX
        if not trop.any(): break
        poids = np.clip(gauss(trop.astype(float), 10) * 3, 0, 1)
        a = a * (1 - poids) + gauss(a, 10.0) * poids
    return a


def vitesses(k):
    """La vitesse qu'on peut tenir le long d'une ligne de courbure k (m/s, un point par mètre) : bornée par
    V_MAX, par les virages (V_TRAVERS en travers), par l'accélération et le freinage."""
    v = np.minimum(V_MAX, np.sqrt(V_TRAVERS / np.maximum(np.abs(k), 1e-6)))
    for i in range(1, len(v)): v[i] = min(v[i], math.sqrt(v[i - 1] ** 2 + 2 * 6.0))
    for i in range(len(v) - 2, -1, -1): v[i] = min(v[i], math.sqrt(v[i + 1] ** 2 + 2 * 12.0))
    return v


def vol(alt, i, v):
    """Jusqu'où l'on vole d'un tremplin (le plus haut) posé en i, à v m/s : la lèvre ajoute sa pente à celle
    de la route, puis la route redescend (la bosse, puis le terrain : après une crête, on vole loin)."""
    h, montee, descente = 1.35, TREMPLIN[1], TREMPLIN[2]
    x = np.arange(0, 300)
    if i < 6 or i + len(x) >= len(alt): return 999.0
    pente = (alt[i] - alt[i - 5]) / 5 + h / (0.85 * montee)
    route = alt[i:i + len(x)] - alt[i] + h * np.clip(1 - x / (0.85 * descente), 0, 1)
    voiture = h + pente * x - GRAVITE * x * x / (2 * v * v)
    sous = np.nonzero((x > 2) & (voiture <= route))[0]
    return VOL_REEL * float(x[sous[0]]) if len(sous) else 999.0


def sauts(N, k, alt, i0, i1, nombre, graine, voies, kLigne):
    """Où poser `nombre` tremplins : sur une ligne droite (pas de virage à 60 m de part et d'autre), d'où
    l'on ne vole pas plus de VOL_MAX m à la vitesse qu'on peut y avoir (`vitesses`, le long de la ligne de
    courbure `kLigne` ; `vol` : sur une crête suivie d'une descente, à 270 km/h, on volerait 130 m), et où
    les voies (`voies` : les lignes de la piste, x et y) filent droit pendant tout le vol (à moins de
    ECART_VOL m de leur direction au tremplin : en l'air la voiture file tout droit, et retomber à côté de
    sa ligne, c'est décrocher — même sur une route droite, une ligne qui passe d'un bord à l'autre) ; de
    préférence sur une crête, à 350 m au moins l'un de l'autre."""
    if nombre <= 0: return []
    ak = np.abs(k)
    droit = np.array([ak[max(0, i - 60):i + 60].max() for i in range(N)])
    v = vitesses(kLigne)
    ecart = np.full(N, 99.0)
    for i in range(max(1, i0), min(i1, N - VOL_MAX - 12)):
        if droit[i] >= 1 / 90.0: continue
        L = vol(alt, i, v[i])
        if L > VOL_MAX: continue
        L = int(L) + 10
        e = 0.0
        for px, py in voies:
            tx, ty = px[i + 1] - px[i - 1], py[i + 1] - py[i - 1]
            n = math.hypot(tx, ty)
            e = max(e, float(np.abs((px[i + 1:i + 1 + L] - px[i]) * ty - (py[i + 1:i + 1 + L] - py[i]) * tx).max()) / n)
        ecart[i] = e
    crete = -np.gradient(np.gradient(gauss(alt, 25.0)))
    h = np.random.default_rng(graine)
    note = np.where((droit < 1 / 90.0) & (ecart < ECART_VOL), 1.0, -1e9) + crete * 4000 + h.uniform(0, 0.4, N)
    note[:i0 + 200] = -1e9; note[i1 - 150:] = -1e9
    pris = []
    for i in np.argsort(-note):
        if note[i] < 0 or len(pris) >= nombre: break
        if all(abs(i - j) >= 350 for j in pris): pris.append(int(i))
    return sorted(pris)


def verglas(sol, alt, seuil, graine):
    """Monte-Carlo : au-dessus de `seuil` mètres, des plaques de glace et de neige entre l'asphalte sec, de
    plus en plus à mesure qu'on monte (un quart de la route au seuil, jusqu'à 60 % 300 m plus haut ; un
    peu plus de glace que de neige)."""
    h = np.random.default_rng(graine)
    i = 0
    N = len(sol)
    voulu = fait = 0.0     # (ce qui devrait glisser jusqu'ici, ce qui glisse : le hasard ne s'en écarte pas trop)
    while i < N:
        l = int(h.uniform(90, 320))
        a = alt[min(N - 1, i + l // 2)]
        if a > seuil:
            glisse = min(0.6, 0.25 + 0.35 * (a - seuil) / 300.0)
            voulu += glisse * l
            t = h.random()
            if fait - voulu > 250: t = 1.0
            elif voulu - fait > 250: t = h.random() * glisse
            if t < glisse * 0.55: sol[i:i + l] = SOLS['glace']
            elif t < glisse: sol[i:i + l] = SOLS['neige']
            if t < glisse: fait += l
        i += l
    return sol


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


CHAMPS_COMPACT = ['xs', 'ys', 'hwL', 'hwR', 'ligne_racing', 'ligne_jaune', 'ligne_bleu', 'foret_E_L', 'foret_G_L', 'foret_E_R', 'foret_G_R', 'sol', 'alt']


def compacte(d, N, xs, ys, hwL, hwR, lignes, foret, sol, alt, hw, iDep, iArr, inters, tremplins):
    """Le format compact (Piste.charge, _litCompact) : un point tous les PAS_COMPACT mètres de chaque champ
    de CHAMPS_COMPACT, l'un après l'autre, en flottants 32 bits, le tout compressé (deflate)."""
    q = (N - 1) // PAS_COMPACT
    M = q * PAS_COMPACT + 1
    v = {'xs': xs, 'ys': ys, 'hwL': hwL, 'hwR': hwR, 'sol': sol, 'alt': alt}
    for n in ['racing', 'jaune', 'bleu']: v['ligne_' + n] = lignes[n]
    for c in ['E_L', 'G_L', 'E_R', 'G_R']: v['foret_' + c] = foret[c]
    blob = b''.join(np.asarray(v[c][:M:PAS_COMPACT], '<f4').tobytes() for c in CHAMPS_COMPACT)
    meta = {
        'id': ID, 'nom': d['nom'], 'pays': d.get('pays', ''), 'drapeau': '', 'theme': 'forest', 'tours': 1, 'asphalte': False,
        'compact': {'pas': PAS_COMPACT, 'n': M, 'points': q + 1, 'champs': CHAMPS_COMPACT, 'demi': round(float(hw.mean()), 4)},
        'bornes': {'minX': float(xs.min()), 'minY': float(ys.min()), 'maxX': float(xs.max()), 'maxY': float(ys.max())},
        'ouverte': True, 'depart': float(iDep), 'arrivee': float(iArr), 'intermediaires': [float(i) for i in inters],
        'decor': d.get('decor', 'foret'), 'lieu': d.get('lieu', ''), 'tremplins': sorted(tremplins),
        'rallye': d.get('rallye', ''), 'source': d.get('source', ''),
    }
    os.makedirs(SORTIE, exist_ok=True)
    open(os.path.join(SORTIE, ID + '.binz'), 'wb').write(zlib.compress(blob, 9))
    open(os.path.join(SORTIE, ID + '.json'), 'w', encoding='utf-8').write(json.dumps(meta, ensure_ascii=False) + '\n')


def main():
    global DEMI, APRES
    d, e, brut = lit()
    DEMI = float(d.get('demi', DEMI))
    APRES = float(d.get('apres', APRES))
    reel = bool(d.get('_reel'))
    graine = zlib.crc32(ID.encode())
    # le trait, au mètre, lissé ; puis la courbure bornée par des lissages locaux
    p, _ = reechantillonne(brut, 1.0)
    p = gauss(p, float(d.get('lisse', 2.0 if reel else LISSE)))
    for _ in range(6 if reel else 40):
        p, _ = reechantillonne(p, 1.0)
        th, k = cap_courbure(p)
        trop = np.abs(k) > (K_MAX_REEL if reel else K_MAX)
        if not trop.any(): break
        poids = np.clip(gauss(trop.astype(float), 6) * 3, 0, 1)[:, None]
        p = p * (1 - poids) + gauss(p, 4) * poids
    # (une vraie route : ce qui reste trop serré, un angle de carrefour, adouci de près, sans toucher au reste)
    for _ in range(25 if reel else 0):
        p, _ = reechantillonne(p, 1.0)
        th, k = cap_courbure(p)
        trop = np.abs(k) > K_DUR_REEL
        if not trop.any(): break
        poids = np.clip(gauss(trop.astype(float), 3) * 3, 0, 1)[:, None]
        p = p * (1 - poids) + gauss(p, 2.5) * poids
    # (une vraie route : un demi-tour en V à un carrefour, ses deux branches qui se rejoignent en pointe — le
    # Mexique —, où aucun lissage ne loge une épingle : on le prend plus tôt, là où les deux branches sont à
    # 2 × DEMI_TOUR m l'une de l'autre, d'une courbe qui part et arrive dans leur axe)
    for _ in range(4 if reel else 0):
        p, _ = reechantillonne(p, 1.0)
        th, k = cap_courbure(p)
        c = int(np.argmax(np.abs(k)))
        if abs(k[c]) <= K_POINTE: break
        i = j = c
        for dd in range(3, 300):
            i, j = max(1, c - dd), min(len(p) - 2, c + dd)
            if math.hypot(*(p[j] - p[i])) >= 2 * DEMI_TOUR: break
        D = math.hypot(*(p[j] - p[i]))
        t = np.linspace(0, 1, 400)[:, None]
        m0 = np.array([math.cos(th[i]), math.sin(th[i])]) * 1.6 * D
        m1 = np.array([math.cos(th[j]), math.sin(th[j])]) * 1.6 * D
        courbe = ((2 * t ** 3 - 3 * t ** 2 + 1) * p[i] + (t ** 3 - 2 * t ** 2 + t) * m0
                  + (-2 * t ** 3 + 3 * t ** 2) * p[j] + (t ** 3 - t ** 2) * m1)
        p = np.concatenate([p[:i], courbe, p[j + 1:]])
        print(f'  demi-tour en V à {c} m : pris {j - i} m plus tôt, d\'une courbe de {D:.0f} m de large')
    proche = lambda m: int(np.argmin(np.hypot(p[:, 0] - m[0] * e, p[:, 1] - m[1] * e)))
    iDep, iArr = proche(d['depart']), proche(d['arrivee'])
    inters = sorted(proche(m) for m in d['intermediaires'])
    # après l'arrivée : la route continue dans l'axe, en douceur, sur APRES mètres
    p = p[:iArr + 40]
    th, _ = cap_courbure(p)
    t0 = th[-1]
    rallonge = [p[-1] + np.array([math.cos(t0), math.sin(t0)]) * (j + 1) for j in range(int(APRES))]
    p = np.concatenate([p, np.array(rallonge)])
    p = gauss(p, 1.5 if reel else 3)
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
    if reel:
        # une vraie route : chaque marque cherchée près de là où elle doit être (pas sur l'autre bras d'une épingle)
        rap = iArr / d['arrivee_m']
        def ou(m):
            c = int(m * rap); a0 = max(0, c - 90); a1 = min(N, c + 91)
            q = d['_au'](m)
            return a0 + int(np.argmin(np.hypot(xs[a0:a1] - q[0], ys[a0:a1] - q[1])))
    alt = np.zeros(N)
    if reel:
        # chaque point de la route finale retrouve sa place sur la route d'origine en avançant (jamais sur
        # l'autre bras d'une épingle) ; l'altitude y est lue, puis lissée (ALT_LISSE_REEL : les modèles de
        # terrain ont des marches de quelques mètres, une route n'a pas de cassure)
        brut, cumb = d['_brut']
        s1 = np.arange(0, cumb[-1], 1.0)
        bx, by = np.interp(s1, cumb, brut[:, 0]), np.interp(s1, cumb, brut[:, 1])
        sb = np.zeros(N)
        j = 0
        for i in range(N):
            a1 = min(len(s1), j + 40)
            if j >= len(s1) - 1:
                sb[i] = s1[-1] + (i - iPrec); continue
            jj = j + int(np.argmin((bx[j:a1] - xs[i]) ** 2 + (by[j:a1] - ys[i]) ** 2))
            j = jj; iPrec = i
            sb[i] = s1[jj]
        m_ = np.array([q[0] for q in d['altitudes']]); h_ = np.array([float(q[1]) for q in d['altitudes']])
        alt = profil(np.interp(sb, m_, h_), float(d.get('pente_max', PENTE_MAX)))
    elif d.get('altitudes'):
        marques = sorted((ou(m), float(a)) for m, a in d['altitudes'])
        alt = gauss(np.interp(np.arange(N), [q[0] for q in marques], [q[1] for q in marques]), float(d.get('alt_lisse', ALT_LISSE)))
    if d.get('verglas'): sol = verglas(sol, alt, float(d['verglas']), graine)
    # la route : un peu plus large par endroits
    hw = DEMI + DEMI_VAR * bruit(N, 120, 3)
    hwL = hw + 0.15 * bruit(N, 60, 4)
    hwR = hw - 0.15 * bruit(N, 60, 4)
    # les lignes (avant les sauts : un tremplin va où elles filent droit)
    lo = -np.maximum(0.2, hwR - MARGE)
    hi = np.maximum(0.2, hwL - MARGE)
    racing = bride(min_courbure(xs, ys, nx, ny, lo, hi), 0.3)
    jaune = bride(racing + 0.5 * (hi - racing), 0.3)
    bleu = bride(racing - 0.5 * (racing - lo), 0.3)
    lignes = {'racing': racing, 'jaune': jaune, 'bleu': bleu}
    lineK = {n: courbure_ligne(xs, ys, nx, ny, a) for n, a in lignes.items()}
    if d.get('sauts_km'):
        nb = int(round(float(d['sauts_km']) * (iArr - iDep) / 1000))
        h = np.random.default_rng(graine + 1)
        voies = [(xs + nx * a, ys + ny * a) for a in lignes.values()]
        d['tremplins'] = list(d.get('tremplins', [])) + [[i, round(float(h.uniform(0.8, 1.35)), 2)] for i in sauts(N, k, alt, iDep, iArr, nb, graine, voies, lineK['racing'])]
        ou_t = lambda m: int(m)
    else: ou_t = ou
    tremplins = []
    for t in d.get('tremplins', []):
        h, montee, descente = (list(t[1:]) + list(TREMPLIN)[len(t) - 1:])[:3]
        i0 = ou_t(t[0])
        alt = alt + bosse(N, i0, float(h), float(montee), float(descente))
        tremplins.append(float(i0))
    pente = np.gradient(alt)
    # la forêt : sa lisière, à une distance du bord qui varie, plus loin dans quelques clairières
    G = lisiere_vite(xs, ys, nx, ny) if reel else lisiere(xs, ys, nx, ny, None)
    foret = {}
    lis = d.get('lisiere', LISIERE)
    for c, (hwc, g0) in {'L': (hwL, 11), 'R': (hwR, 12)}.items():
        f = lis[0] + (lis[1] - lis[0]) * (0.5 + 0.5 * bruit(N, 90, g0))
        clair = np.clip(bruit(N, 260, g0 + 10) * 3 - float(d.get('clairieres', 1.6)), 0, 1)
        E = hwc + f + clair * (float(d.get('clairiere', CLAIRIERE)) - f)
        if d.get('foret') is False: E = np.full(N, FORET_MAX + 10.0)
        foret['E_' + c] = E
        foret['G_' + c] = G[c]
    if reel:
        compacte(d, N, xs, ys, hwL, hwR, lignes, foret, sol, alt, hw, iDep, iArr, inters, tremplins)
        ak = np.abs(k)
        print(f'{ID} : {d["nom"]}, spéciale de {(iArr - iDep) / 1000:.2f} km, rayon mini {1 / ak.max():.1f} m, {np.sum(ak > 0.05)} m sous 20 m de rayon ; '
              f'altitude {alt[iDep]:.0f} → {alt[iArr]:.0f} m (de {alt[iDep:iArr].min():.0f} à {alt[iDep:iArr].max():.0f}) ; '
              f'sauts {[int(q) for q in tremplins]} ; surfaces ' + ', '.join(f'{nom} {np.sum(sol[iDep:iArr] == c):.0f} m' for nom, c in SOLS.items() if np.any(sol[iDep:iArr] == c)))
        return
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
