## GRIP RALLYE : ce qui borde la spéciale (Bruno : « Il faut qu'il y ait des objets sur les bords de route,
## arbre, tronc, rocher etc, et il doit y avoir de la collision avec. (Et donc ajouter les dégâts) ») —
## des arbres, des sapins, des troncs couchés, des rochers, des souches, posés dans l'herbe entre la route et
## les protections, là où une voiture qui sort de la route peut aller. On les percute comme une protection
## (Voiture._objetContact) : le choc, les bosses, le moteur calé, l'abandon au-delà de 100 km/h.
## Tirés d'une graine : toujours les mêmes pour une spéciale, les records restent comparables.
class_name ObjetsRallye
extends RefCounted

enum { ARBRE, SAPIN, ROCHER, TRONC, SOUCHE }
const CASE := 8.0                 # la grille qui range les objets (m) : on ne regarde que les cases voisines
const PAS_MIN := 3.5              # d'un objet au suivant, le long d'un bord (m)…
const PAS_MAX := 10.0
const BORD_MIN := 1.3             # … pas plus près du bord de la route (m, du bord de l'objet)…
const PROFOND := 8.0              # … ni beaucoup plus loin (ce qu'on ajoute au plus, plutôt près de la route)…
const PROTECTION := 1.0           # … ni plus près d'une protection
const ECART := 1.6                # entre deux objets
# LA SPÉCIALE (Piste.ouverte) : la forêt commence à sa lisière (Piste.foret) ; les objets du bord restent en deçà,
# et la lisière elle-même est une rangée d'arbres serrés, qu'une voiture ne traverse pas
const LISIERE_PAS := [2.3, 3.1]   # d'un arbre de la lisière au suivant (m)
const LISIERE_ECART := 0.7        # entre deux arbres de la lisière (au lieu d'ECART)
const BOUT := 6.0                 # aux deux bouts de la route, une barrière de troncs et de rochers

var sorte := PackedInt32Array()
var x := PackedFloat64Array()     # le centre (le milieu d'un tronc)
var y := PackedFloat64Array()
var r := PackedFloat64Array()     # le rayon de ce qu'on percute
var ax := PackedFloat64Array()    # un tronc couché : la demi-longueur, en x et y (0 sinon)
var ay := PackedFloat64Array()
var taille := PackedFloat64Array()  # ce qui se voit : la cime d'un arbre, le rocher
var angle := PackedFloat64Array()
var graine := PackedInt32Array()  # chacun dessiné à sa façon
var s := PackedFloat64Array()     # où il est le long de la spéciale
var grille := {}                  # Vector2i → PackedInt32Array


## Les objets de la spéciale, posés une fois pour toutes sur la piste.
static func de(T: Piste) -> ObjetsRallye:
	if T.objets == null: T.objets = ObjetsRallye.pose(T)
	return T.objets


static func pose(T: Piste, g: int = 11) -> ObjetsRallye:
	var o := ObjetsRallye.new()
	var h := Hasard.new(g)
	# la route, rangée par cases : un objet ne se pose jamais dessus, même près d'une autre portion
	var route := {}
	for j in range(0, T.n, 2):
		var k := Vector2i(floori(T.xs[j] / 12.0), floori(T.ys[j] / 12.0))
		if not route.has(k): route[k] = PackedInt32Array()
		route[k].append(j)
	# la spéciale : la lisière d'abord (les arbres serrés de la forêt), puis la barrière des deux bouts
	if T.ouverte:
		for cote in [1.0, -1.0]:
			var sc := h.random() * LISIERE_PAS[1]
			while sc < T.length - 1:
				var i := T.idx(sc)
				var E := o._lisiere(T, i, cote)
				if E > 0:
					var sapin := h.random() < 0.45
					var rr := (0.5 + 0.15 * h.random()) if sapin else (0.55 + 0.2 * h.random())
					var vu := (1.6 + 0.8 * h.random()) if sapin else (1.9 + 1.0 * h.random())
					var P := T.pos2(sc, cote * (E + rr + 0.4 + 1.4 * h.random()))
					o._ajoute(T, route, SAPIN if sapin else ARBRE, P, rr, vu, 0.0, h.random() * TAU, sc, h, LISIERE_ECART)
				sc += LISIERE_PAS[0] + h.random() * (LISIERE_PAS[1] - LISIERE_PAS[0])
		for bout in [2.0, T.length - 3.0]:
			var i := T.idx(bout)
			var cap := T.headingAt(bout)
			var large := T.hwL[i] + T.hwR[i] + 4.0
			# un grand tronc en travers, et des rochers de part et d'autre
			var P := T.pos2(bout, (T.hwL[i] - T.hwR[i]) / 2)
			o._ajoute(T, {}, TRONC, P, 0.45, 0.45, large / 2, cap + PI / 2, bout, h, 0.0)
			for cote in [1.0, -1.0]:
				var Q := T.pos2(bout, cote * (large / 2 + 1.2))
				o._ajoute(T, {}, ROCHER, Q, 1.1, 1.3, 0.0, h.random() * TAU, bout, h, 0.0)
	var fin := T.length - (BOUT + 2 if T.ouverte else 2.0)
	for cote in [1.0, -1.0]:
		var sc := h.random() * PAS_MAX + (BOUT if T.ouverte else 0.0)
		while sc < fin:
			var i := T.idx(sc)
			var edge: float = (T.hwL[i] if cote > 0 else T.hwR[i]) + T.kerb[i]
			var t := h.random()
			var so := ARBRE if t < 0.30 else (SAPIN if t < 0.52 else (ROCHER if t < 0.74 else (TRONC if t < 0.9 else SOUCHE)))
			var rr := 0.0
			var vu := 0.0
			var demi := 0.0
			var an := h.random() * TAU
			match so:
				ARBRE: rr = 0.55 + 0.2 * h.random(); vu = 1.7 + 0.9 * h.random()
				SAPIN: rr = 0.5 + 0.15 * h.random(); vu = 1.4 + 0.7 * h.random()
				ROCHER: vu = 0.75 + 0.75 * h.random(); rr = vu * 0.85
				TRONC: demi = 1.1 + 0.9 * h.random(); rr = 0.32 + 0.12 * h.random(); vu = rr; an = T.headingAt(sc) + (h.random() - 0.5) * 0.9
				SOUCHE: rr = 0.4 + 0.16 * h.random(); vu = rr
			# ce qu'il prend en travers de la route (un tronc, selon son angle)
			var travers := rr + demi * absf(sin(an - T.headingAt(sc)))
			# la spéciale : en deçà de la lisière, là où la forêt commence
			var profond := PROFOND
			var E := o._lisiere(T, i, cote)
			if E > 0: profond = clampf(E - edge - BORD_MIN - travers - 1.0, 0.0, PROFOND)
			var gap := BORD_MIN + travers + pow(h.random(), 1.6) * profond
			var P := T.pos2(sc, cote * (edge + gap))
			var pas := PAS_MIN + h.random() * (PAS_MAX - PAS_MIN)
			o._ajoute(T, route, so, P, rr, vu, demi, an, sc, h, ECART, travers)
			sc += pas
	return o


## Où commence la forêt d'une spéciale (Piste.foret), du centre de la route, à ce point et de ce côté ;
## 0 : pas de forêt là (une clairière, l'intérieur d'une épingle), ou pas une spéciale.
func _lisiere(T: Piste, i: int, cote: float) -> float:
	var c := "L" if cote > 0 else "R"
	if not T.foret.has("E_" + c): return 0.0
	var E: float = T.foret["E_" + c][i]
	return E if T.foret["G_" + c][i] > E + 2.0 else 0.0


## Pose un objet si la place est libre (_place ; sans `route`, partout).
func _ajoute(T: Piste, route: Dictionary, so: int, P: PackedFloat64Array, rr: float, vu: float, demi: float, an: float, sc: float, h: Hasard, ecart: float, travers := -1.0) -> void:
	if travers < 0: travers = rr + demi
	if not route.is_empty() and not _place(T, route, P[0], P[1], rr, demi, an, travers, ecart): return
	sorte.append(so); x.append(P[0]); y.append(P[1]); r.append(rr)
	ax.append(cos(an) * demi); ay.append(sin(an) * demi)
	taille.append(vu); angle.append(an); graine.append(int(h.random() * 1e6)); s.append(sc)
	var id := x.size() - 1
	var cle := Vector2i(floori(P[0] / CASE), floori(P[1] / CASE))
	if not grille.has(cle): grille[cle] = PackedInt32Array()
	grille[cle].append(id)


## La place est-elle libre : hors de toute portion de route, loin des protections et des autres objets ?
func _place(T: Piste, route: Dictionary, px: float, py: float, rr: float, demi: float, an: float, travers: float, ecart := ECART) -> bool:
	var k0 := Vector2i(floori(px / 12.0), floori(py / 12.0))
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			for j in route.get(k0 + Vector2i(dx, dy), PackedInt32Array()):
				var ex := px - T.xs[j]
				var ey := py - T.ys[j]
				var le := absf(ex * cos(T.th[j]) + ey * sin(T.th[j]))
				var la := ex * T.nx[j] + ey * T.ny[j]
				if le < 1.2 and la < T.hwL[j] + T.kerb[j] + travers + BORD_MIN - 0.2 and la > -(T.hwR[j] + T.kerb[j] + travers + BORD_MIN - 0.2):
					return false
	var portee := rr + demi + PROTECTION
	for b in T.barrierCandidates(px, py, px, py, portee):
		var vx := T.b_bx[b] - T.b_ax[b]
		var vy := T.b_by[b] - T.b_ay[b]
		var u := clampf(((px - T.b_ax[b]) * vx + (py - T.b_ay[b]) * vy) / maxf(1e-9, vx * vx + vy * vy), 0, 1)
		var qx := T.b_ax[b] + vx * u - px
		var qy := T.b_ay[b] + vy * u - py
		if qx * qx + qy * qy < portee * portee: return false
	for id in voisins(px, py):
		var d := Piste.hypot(px - x[id], py - y[id])
		if d < rr + r[id] + demi + Piste.hypot(ax[id], ay[id]) + ecart: return false
	return true


func voisins(px: float, py: float) -> PackedInt32Array:
	var res := PackedInt32Array()
	var cx := floori(px / CASE)
	var cy := floori(py / CASE)
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var l: PackedInt32Array = grille.get(Vector2i(cx + dx, cy + dy), PackedInt32Array())
			if l.size(): res.append_array(l)
	return res


## La voiture touche-t-elle un objet ? La voiture : trois disques le long de son axe, comme contre les
## protections (Piste.barrierHit). Rend [nx, ny, enfoncement, objet] (la normale, de l'objet vers la voiture)
## pour le plus enfoncé, ou rien.
func contact(cx: float, cy: float, cth: float, longueur: float, largeur: float) -> PackedFloat64Array:
	var cand := voisins(cx, cy)
	if cand.is_empty(): return PackedFloat64Array()
	var rr := largeur / 2
	var arm := maxf(0, longueur / 2 - rr)
	var cs := cos(cth)
	var sn := sin(cth)
	var best := PackedFloat64Array()
	var pire := 0.0
	for id in cand:
		var portee := arm + rr + r[id] + absf(ax[id]) + absf(ay[id])
		if absf(cx - x[id]) > portee or absf(cy - y[id]) > portee: continue
		for d: float in [-arm, 0.0, arm]:
			var px := cx + cs * d
			var py := cy + sn * d
			var qx := x[id]
			var qy := y[id]
			if ax[id] != 0.0 or ay[id] != 0.0:
				var l2 := 4 * (ax[id] * ax[id] + ay[id] * ay[id])
				var u := clampf(((px - x[id] + ax[id]) * 2 * ax[id] + (py - y[id] + ay[id]) * 2 * ay[id]) / l2, 0, 1)
				qx = x[id] - ax[id] + 2 * ax[id] * u
				qy = y[id] - ay[id] + 2 * ay[id] * u
			var ex := px - qx
			var ey := py - qy
			var dist := Piste.hypot(ex, ey)
			var p := rr + r[id] - dist
			if p > pire:
				pire = p
				if dist < 1e-6:
					ex = cx - x[id]; ey = cy - y[id]; dist = maxf(1e-6, Piste.hypot(ex, ey))
				best = PackedFloat64Array([ex / dist, ey / dist, p, id])
	return best


## Le bois ne fait pas d'étincelles (Voiture._marque) ; la pierre, si.
func matiere(id: int) -> String:
	return "rail" if sorte[id] == ROCHER else "bois"
