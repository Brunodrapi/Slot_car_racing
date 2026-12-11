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
	for cote in [1.0, -1.0]:
		var sc := h.random() * PAS_MAX
		while sc < T.length - 2:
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
			var gap := BORD_MIN + travers + pow(h.random(), 1.6) * PROFOND
			var P := T.pos2(sc, cote * (edge + gap))
			var pas := PAS_MIN + h.random() * (PAS_MAX - PAS_MIN)
			if o._place(T, route, P[0], P[1], rr, demi, an, travers):
				o.sorte.append(so); o.x.append(P[0]); o.y.append(P[1]); o.r.append(rr)
				o.ax.append(cos(an) * demi); o.ay.append(sin(an) * demi)
				o.taille.append(vu); o.angle.append(an); o.graine.append(int(h.random() * 1e6)); o.s.append(sc)
				var id := o.x.size() - 1
				var cle := Vector2i(floori(P[0] / CASE), floori(P[1] / CASE))
				if not o.grille.has(cle): o.grille[cle] = PackedInt32Array()
				o.grille[cle].append(id)
			sc += pas
	return o


## La place est-elle libre : hors de toute portion de route, loin des protections et des autres objets ?
func _place(T: Piste, route: Dictionary, px: float, py: float, rr: float, demi: float, an: float, travers: float) -> bool:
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
		if d < rr + r[id] + demi + Piste.hypot(ax[id], ay[id]) + ECART: return false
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
