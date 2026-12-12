## GRIP RALLYE : les objets du bord de la spéciale (ObjetsRallye), vus d'en haut. Au sol, sous les voitures :
## les rochers, les troncs couchés, les souches, l'ombre des arbres ; par-dessus tout (comme la couche du dessus
## du décor), la cime des arbres et des sapins. Par paquets voisins : ceux hors de l'écran ne coûtent rien.
## Chaque paquet est un seul dessin (Lot : ses disques, polygones et traits en triangles, une seule liste) :
## dessinés forme par forme, les 3300 objets de la spéciale envoyaient 1400 dessins par image à la carte
## graphique, et la course ramait au téléphone (Bruno : « Ça lag pas mal »).
## Et petit à petit (Bruno : « Pour les objets tu ne peux pas les afficher petit à petit ? ») : au chargement,
## seulement les paquets autour du départ ; puis, en roulant, ceux qui approchent de l'écran (PORTEE), au plus
## PAR_IMAGE par image, les plus proches d'abord ; ceux restés loin derrière (OUBLI) sont défaits.
class_name ObjetsVue
extends Node2D

const PAQUET := 20
const OMBRE := Color(0.05, 0.08, 0.03, 0.28)
const OMBRE_DECALE := Vector2(0.35, 0.55)        # la lumière vient d'en haut à gauche (en longueurs de l'objet)
const FEUILLU := [Color("#2b542a"), Color("#3b6f33"), Color("#578f42"), Color("#6fa64f")]
const SAPIN := [Color("#1c3f26"), Color("#285634"), Color("#3c7140")]
const PIERRE := [Color("#64615a"), Color("#8b8880"), Color("#b2aea4")]
const BOIS := [Color("#5a3d25"), Color("#7a5634"), Color("#caa676"), Color("#9a774e")]
# la neige posée sur les objets (le décor « neige », un peu en montagne), les congères, les murets, les bornes
const NEIGE := [Color("#dfe7ee"), Color("#f2f6f9"), Color("#ffffff")]
const OMBRE_NEIGE := Color(0.30, 0.38, 0.55, 0.30)
const MUR := [Color("#6f6b63"), Color("#8f8b82"), Color("#aca79c")]
const BORNE_ROUGE := Color("#c8281f")
# les buissons, les cactus (et les agaves, les raquettes), les palmes ; le reste à la couleur du pays (ForetVue.DECORS)
const BUISSON := [Color("#3a5a2c"), Color("#4f7238"), Color("#6a8c4c")]
const CACTUS := [Color("#3c5a3a"), Color("#56784c"), Color("#7d9c6a"), Color("#8aa3a0"), Color("#e0a040")]
const PALME := [Color("#2f5a24"), Color("#4a8030"), Color("#6fa840"), Color("#5a4a30")]

const PORTEE := 120.0                             # un paquet à moins de tant (m) de l'écran est dessiné…
const OUBLI := 260.0                              # … et défait une fois à plus de tant
const PAR_IMAGE := 2                              # au plus tant de paquets dessinés par image

var O: ObjetsRallye
var sommets := 0                                  # combien de sommets dessinés en ce moment (les essais le lisent)
var faits := 0                                    # combien de paquets dessinés en ce moment
var manques := 0                                  # combien d'images ont montré un paquet pas encore dessiné (les essais)
var _paquets: Array[Dictionary] = []              # debut, fin, zone (Rect2) ; noeuds (sol, cime) une fois dessiné
var _cimes: Node2D
var decor := ""                                   # Piste.decor : la neige se pose sur ce qui est dehors
var enneige := false                              # (la montagne, la neige)
var feuillu: Array = FEUILLU                      # les couleurs du pays (ForetVue.DECORS)
var pierre: Array = PIERRE
var buisson: Array = BUISSON
var forme := ""                                   # des feuillus : « acacia », « olivier », ronds sinon


## Des formes pleines, en triangles, dans une seule liste : un seul dessin pour tout le paquet.
class Lot:
	var v := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func disque(o: Vector2, r: float, col: Color, n: int) -> void:
		var b := v.size()
		v.append(o); c.append(col)
		for k in n:
			var a := k * TAU / n
			v.append(o + Vector2(cos(a), sin(a)) * r); c.append(col)
		for k in n:
			i.append(b); i.append(b + 1 + k); i.append(b + 1 + (k + 1) % n)

	## Un polygone vu depuis son centre (une étoile, un rocher, un quadrilatère convexe).
	func polygone(pts: PackedVector2Array, col: Color) -> void:
		var o := Vector2.ZERO
		for q in pts: o += q
		o /= pts.size()
		var b := v.size()
		v.append(o); c.append(col)
		for q in pts:
			v.append(q); c.append(col)
		var n := pts.size()
		for k in n:
			i.append(b); i.append(b + 1 + k); i.append(b + 1 + (k + 1) % n)

	func barre(a: Vector2, z: Vector2, col: Color, w: float) -> void:
		var d := (z - a).normalized().orthogonal() * w / 2
		var b := v.size()
		v.append_array([a - d, z - d, z + d, a + d])
		for k in 4: c.append(col)
		i.append_array([b, b + 1, b + 2, b, b + 2, b + 3])

	func ligne(pts: PackedVector2Array, col: Color, w: float) -> void:
		for k in pts.size() - 1: barre(pts[k], pts[k + 1], col, w)

	func cercle(o: Vector2, r: float, col: Color, w: float, n: int) -> void:
		var b := v.size()
		for k in n + 1:
			var a := k * TAU / n
			var u := Vector2(cos(a), sin(a))
			v.append(o + u * (r - w / 2)); v.append(o + u * (r + w / 2)); c.append(col); c.append(col)
		for k in n:
			var q := b + 2 * k
			i.append_array([q, q + 1, q + 3, q, q + 3, q + 2])

	## Le maillage du paquet : ses sommets partent à la carte graphique, la liste ne reste pas en mémoire.
	func maillage() -> ArrayMesh:
		if i.is_empty(): return null
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


func _init(piste: Piste) -> void:
	O = ObjetsRallye.de(piste)
	decor = piste.decor
	enneige = decor == "montagne" or decor == "neige"
	var d: Dictionary = ForetVue.DECORS.get(decor, {})
	var couleurs := func(cle: String, defaut: Array) -> Array:
		return Array(d[cle]).map(func(c): return Color(c)) if d.has(cle) else defaut
	feuillu = couleurs.call("feuillu", FEUILLU)
	pierre = couleurs.call("pierre", PIERRE)
	buisson = couleurs.call("buisson", BUISSON)
	forme = d.get("forme", "")
	light_mask = 1 | Decor.LUMIERE_SOL
	_cimes = Node2D.new()
	_cimes.z_index = 4
	_cimes.light_mask = 0
	add_child(_cimes)
	for debut in range(0, O.x.size(), PAQUET):
		var fin := mini(debut + PAQUET, O.x.size())
		var zone := Rect2(O.x[debut], O.y[debut], 0, 0)
		for k in range(debut, fin):
			var e: float = O.taille[k] * 1.6 + O.r[k] + absf(O.ax[k]) + absf(O.ay[k])
			zone = zone.merge(Rect2(O.x[k] - e, O.y[k] - e, 2 * e, 2 * e))
		_paquets.append({ debut = debut, fin = fin, zone = zone })
	# au départ, la première image est déjà complète
	var s0 := piste.depart if piste.ouverte else 0.0
	var P := piste.pos(s0, 0.0)
	var autour := Rect2(P, Vector2.ZERO).grow(PORTEE + 60)
	for q in _paquets:
		if q.zone.intersects(autour): _fais(q)


func _process(_dt: float) -> void:
	# une borne vient de tomber (ou de se relever) : son paquet, s'il est dessiné, est refait
	if not O.aRedessiner.is_empty():
		var refaits := {}
		for id in O.aRedessiner:
			var q: Dictionary = _paquets[id / PAQUET]
			if q.has("sol") and not refaits.has(id / PAQUET):
				refaits[id / PAQUET] = true
				_defais(q); _fais(q)
		O.aRedessiner.clear()
	var vue := _vue()
	if vue.size == Vector2.ZERO: return
	var proche := vue.grow(PORTEE)
	var loin := vue.grow(OUBLI)
	var centre := vue.get_center()
	var attente: Array[Dictionary] = []
	for q in _paquets:
		if q.has("sol"):
			if not q.zone.intersects(loin): _defais(q)
		elif q.zone.intersects(proche):
			attente.append(q)
	if attente.is_empty(): return
	attente.sort_custom(func(a, b): return a.zone.get_center().distance_squared_to(centre) < b.zone.get_center().distance_squared_to(centre))
	for k in mini(PAR_IMAGE, attente.size()): _fais(attente[k])
	for k in range(PAR_IMAGE, attente.size()):
		if attente[k].zone.intersects(vue):
			manques += 1
			break


## Ce que montre l'écran, en mètres du monde (la caméra tourne : le rectangle qui l'englobe).
func _vue() -> Rect2:
	if not is_inside_tree(): return Rect2()
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var taille := get_viewport().get_visible_rect().size
	var r := Rect2(inv * Vector2.ZERO, Vector2.ZERO)
	for coin in [Vector2(taille.x, 0), taille, Vector2(0, taille.y)]: r = r.expand(inv * coin)
	return r


func _fais(q: Dictionary) -> void:
	var bas := Lot.new()
	var dessus := Lot.new()
	for k in range(q.debut, q.fin):
		_sol(bas, k)
		_cime(dessus, k)
	q.sommets = bas.v.size() + dessus.v.size()
	sommets += q.sommets
	faits += 1
	var mBas := bas.maillage()
	var mHaut := dessus.maillage()
	var sol := Node2D.new()
	sol.light_mask = light_mask
	if mBas: sol.draw.connect(func(): sol.draw_mesh(mBas, null))
	add_child(sol)
	var haut := Node2D.new()
	haut.light_mask = 0
	if mHaut: haut.draw.connect(func(): haut.draw_mesh(mHaut, null))
	_cimes.add_child(haut)
	q.sol = sol; q.haut = haut


func _defais(q: Dictionary) -> void:
	q.sol.queue_free(); q.haut.queue_free()
	q.erase("sol"); q.erase("haut")
	sommets -= int(q.sommets)
	faits -= 1


func _sol(c: Lot, i: int) -> void:
	var p := Vector2(O.x[i], O.y[i])
	var t: float = O.taille[i]
	var h := RandomNumberGenerator.new()
	h.seed = O.graine[i]
	match O.sorte[i]:
		ObjetsRallye.ARBRE, ObjetsRallye.SAPIN, ObjetsRallye.PALMIER:
			c.disque(p + OMBRE_DECALE * t, t * (1.05 if forme == "acacia" else 0.95), OMBRE, 12)
		ObjetsRallye.CACTUS:
			c.disque(p + OMBRE_DECALE * t * 0.8, t * 0.75, OMBRE, 10)
		ObjetsRallye.BUISSON:
			# un buisson : des boules serrées, la plus claire en haut à gauche
			c.disque(p + OMBRE_DECALE * t * 0.5, t, OMBRE, 12)
			var n := 4 + h.randi() % 3
			for k in n:
				var a := k * TAU / n + O.angle[i]
				c.disque(p + Vector2(cos(a), sin(a)) * t * 0.42, t * (0.5 + 0.12 * h.randf()), buisson[0], 10)
			c.disque(p, t * 0.6, buisson[0], 12)
			for k in 3:
				var a := O.angle[i] + k * 2.1
				c.disque(p - Vector2(0.18, 0.22) * t + Vector2(cos(a), sin(a)) * t * 0.25, t * 0.3, buisson[1], 8)
			c.disque(p - Vector2(0.3, 0.34) * t, t * 0.15, buisson[2], 6)
		ObjetsRallye.ROCHER:
			var pts := PackedVector2Array()
			for k in 8:
				var a := k * TAU / 8 + O.angle[i] + (h.randf() - 0.5) * 0.5
				pts.append(p + Vector2(cos(a), sin(a)) * t * (0.78 + 0.22 * h.randf()))
			var ombre := PackedVector2Array()
			for q in pts: ombre.append(q + OMBRE_DECALE * t * 0.5)
			c.polygone(ombre, OMBRE)
			c.polygone(pts, pierre[1])
			# la face éclairée, vers la lumière
			var face := PackedVector2Array()
			for q in pts: face.append(p + (q - p) * 0.55 - Vector2(0.22, 0.28) * t)
			c.polygone(face, pierre[2] if decor != "neige" else NEIGE[1])
			var tour := pts.duplicate()
			tour.append(pts[0])
			c.ligne(tour, pierre[0], 0.07)
		ObjetsRallye.TRONC:
			var u := Vector2(O.ax[i], O.ay[i])
			var d := u.normalized()
			var nrm := Vector2(-d.y, d.x)
			var rr: float = O.r[i]
			var corps := PackedVector2Array([p - u - nrm * rr, p + u - nrm * rr, p + u + nrm * rr, p - u + nrm * rr])
			var ombre := PackedVector2Array()
			for q in corps: ombre.append(q + OMBRE_DECALE * rr * 1.4)
			c.polygone(ombre, OMBRE)
			c.polygone(corps, BOIS[0])
			# le dessus du tronc, plus clair
			var cs := -0.35 if nrm.y > 0 else 0.35
			c.barre(p - u * 0.97 + nrm * rr * cs, p + u * 0.97 + nrm * rr * cs, BOIS[1] if decor != "neige" else NEIGE[1], rr * 0.55)
			# l'écorce
			for k in 4:
				var a := (h.randf() * 1.6 - 0.8)
				var q := p + u * a
				c.barre(q - nrm * rr * 0.8, q + nrm * rr * 0.5 + d * 0.15, BOIS[0].darkened(0.25), 0.05)
			# les deux bouts sciés
			for bout in [p - u, p + u]:
				c.disque(bout, rr, BOIS[0], 12)
				c.disque(bout, rr * 0.82, BOIS[2], 12)
				c.cercle(bout, rr * 0.5, BOIS[3], 0.04, 12)
				c.cercle(bout, rr * 0.22, BOIS[3], 0.04, 8)
		ObjetsRallye.SOUCHE:
			c.disque(p + OMBRE_DECALE * t * 0.6, t, OMBRE, 12)
			c.disque(p, t, BOIS[0], 12)
			c.disque(p, t * 0.8, BOIS[2] if decor != "neige" else NEIGE[1], 12)
			if decor != "neige":
				c.cercle(p, t * 0.52, BOIS[3], 0.04, 14)
				c.cercle(p, t * 0.25, BOIS[3], 0.04, 8)
		ObjetsRallye.MURET:
			# un muret de pierres sèches, le long de la route : son ombre, le mur, le dessus plus clair, les joints
			var u := Vector2(O.ax[i], O.ay[i])
			var d := u.normalized()
			var nrm := Vector2(-d.y, d.x)
			var rr: float = O.r[i]
			var corps := PackedVector2Array([p - u - nrm * rr, p + u - nrm * rr, p + u + nrm * rr, p - u + nrm * rr])
			var ombre := PackedVector2Array()
			for q in corps: ombre.append(q + OMBRE_DECALE * 0.9)
			c.polygone(ombre, OMBRE)
			c.polygone(corps, MUR[0])
			c.barre(p - u * 0.98, p + u * 0.98, MUR[1], rr * 1.4)
			var nb := int(u.length() * 2 / 0.55)
			for k in range(1, nb):
				var q := p - u + u * 2 * float(k) / nb
				var dec := nrm * rr * (0.35 if k % 2 else -0.35)
				c.barre(q + dec - nrm * rr * 0.32, q + dec + nrm * rr * 0.32, MUR[0], 0.05)
			c.barre(p - u * 0.98 - nrm * rr * 0.05, p + u * 0.98 - nrm * rr * 0.05, MUR[2], 0.06)
			if enneige: c.barre(p - u * 0.9 + nrm * rr * 0.2, p + u * 0.7 + nrm * rr * 0.2, NEIGE[1], rr * 0.5)
		ObjetsRallye.BORNE:
			# fauchée : couchée dans l'herbe, dans le sens où la voiture l'a poussée (le pied resté à sa place)
			if O.tombees.has(i):
				var d := Vector2.from_angle(float(O.tombees[i]) + (h.randf() - 0.5) * 0.6)
				var bout := p + d * 0.75
				c.barre(p + OMBRE_DECALE * 0.12, bout + OMBRE_DECALE * 0.12, OMBRE, 0.2)
				c.barre(p, bout, Color("#3a3a3a"), 0.18)
				c.barre(p + d * 0.02, bout - d * 0.02, Color("#f4f4f0"), 0.13)
				c.barre(bout - d * 0.2, bout - d * 0.06, BORNE_ROUGE, 0.09)
				return
			# une borne blanche (vue d'en haut, son chapeau), et son catadioptre rouge
			c.disque(p + OMBRE_DECALE * 0.5, 0.2, OMBRE, 8)
			c.disque(p, 0.19, Color("#3a3a3a"), 10)
			c.disque(p, 0.15, Color("#f4f4f0"), 10)
			c.disque(p + Vector2(-0.04, -0.05), 0.07, BORNE_ROUGE, 6)
		ObjetsRallye.CONGERE:
			# une congère : un bourrelet allongé le long de la route, son ombre bleue, le dessus éclairé
			var u := Vector2(cos(O.angle[i]), sin(O.angle[i]))
			var ell := func(o: Vector2, along: float, across: float) -> PackedVector2Array:
				var pts := PackedVector2Array()
				for k in 14:
					var a := k * TAU / 14
					pts.append(o + u * cos(a) * along + u.orthogonal() * sin(a) * across)
				return pts
			# défaite (Voiture._congere) : il n'en reste que des paquets de neige éparpillés au ras du sol, poussés
			# dans le sens où la voiture l'a traversée, et une trace aplatie
			if O.tombees.has(i):
				var d := Vector2.from_angle(float(O.tombees[i]))
				c.polygone(ell.call(p + d * t * 0.4, t * 1.3, t * 0.75), Color(OMBRE_NEIGE, 0.12))
				for k in 7:
					var o := p + d * (0.2 + 1.6 * h.randf()) * t + d.orthogonal() * (h.randf() - 0.5) * t * 1.8
					var a := t * (0.16 + 0.24 * h.randf())
					c.polygone(ell.call(o + OMBRE_DECALE * a * 0.3, a * 1.45, a * 0.85), Color(OMBRE_NEIGE, 0.22))
					c.polygone(ell.call(o, a * 1.4, a * 0.8), NEIGE[0])
					c.polygone(ell.call(o - Vector2(0.08, 0.1) * a, a * 0.9, a * 0.45), NEIGE[2])
				return
			c.polygone(ell.call(p + OMBRE_DECALE * t * 0.45, t * 1.55, t * 0.95), OMBRE_NEIGE)
			c.polygone(ell.call(p, t * 1.5, t * 0.9), NEIGE[0])
			c.polygone(ell.call(p - Vector2(0.14, 0.18) * t, t * 1.2, t * 0.6), NEIGE[1])
			c.polygone(ell.call(p - Vector2(0.26, 0.3) * t, t * 0.6, t * 0.26), NEIGE[2])


func _cime(c: Lot, i: int) -> void:
	var p := Vector2(O.x[i], O.y[i])
	var t: float = O.taille[i]
	var h := RandomNumberGenerator.new()
	h.seed = O.graine[i] + 1
	match O.sorte[i]:
		ObjetsRallye.ARBRE when forme == "acacia":
			# un acacia : une cime plate et large, découpée, éclairée par plaques
			var pts := PackedVector2Array()
			for k in 16:
				var a := k * TAU / 16
				pts.append(p + Vector2(cos(a) * 1.15, sin(a) * 0.85).rotated(O.angle[i]) * t * (0.8 + 0.25 * h.randf()))
			c.polygone(pts, feuillu[0])
			for k in 8:
				var a := h.randf() * TAU
				var r := sqrt(h.randf()) * t * 0.65
				c.disque(p + Vector2(cos(a), sin(a)) * r - Vector2(0.1, 0.12) * t, t * (0.2 + 0.1 * h.randf()), feuillu[2] if k % 2 else feuillu[1], 8)
			for k in 3:
				var a := h.randf() * TAU
				c.disque(p - Vector2(0.3, 0.3) * t + Vector2(cos(a), sin(a)) * t * 0.25, t * 0.1, feuillu[3], 6)
		ObjetsRallye.ARBRE when forme == "olivier":
			# un olivier : des bouquets argentés séparés, le tronc noueux au milieu
			var n := 3 + h.randi() % 2
			for k in n:
				var a := O.angle[i] + k * TAU / n
				var q := p + Vector2(cos(a), sin(a)) * t * 0.42
				c.disque(q, t * 0.5, feuillu[0], 10)
				c.disque(q - Vector2(0.1, 0.13) * t, t * 0.32, feuillu[1], 8)
				c.disque(q - Vector2(0.18, 0.22) * t, t * 0.16, feuillu[2], 6)
			c.disque(p, t * 0.13, BOIS[0], 6)
			c.disque(p - Vector2(0.3, 0.35) * t, t * 0.1, feuillu[3], 6)
		ObjetsRallye.ARBRE:
			# un feuillu : des touffes autour d'un cœur sombre, éclairées d'en haut à gauche
			c.disque(p, t, feuillu[0], 16)
			var n := 6 + h.randi() % 3
			for k in n:
				var a := k * TAU / n + h.randf() * 0.6 + O.angle[i]
				c.disque(p + Vector2(cos(a), sin(a)) * t * 0.6, t * (0.36 + 0.1 * h.randf()), feuillu[1], 10)
			c.disque(p - Vector2(0.2, 0.26) * t, t * 0.46, feuillu[2], 12)
			for k in 3:
				var a := h.randf() * TAU
				c.disque(p - Vector2(0.3, 0.35) * t + Vector2(cos(a), sin(a)) * t * 0.22, t * 0.14, feuillu[3], 6)
		ObjetsRallye.PALMIER:
			# un palmier : des palmes effilées en étoile depuis le cœur, leur nervure claire
			var n := 7 + h.randi() % 3
			for k in n:
				var a := O.angle[i] + k * TAU / n + (h.randf() - 0.5) * 0.3
				var u := Vector2(cos(a), sin(a))
				var o := u.orthogonal()
				var L := t * (0.85 + 0.2 * h.randf())
				c.polygone(PackedVector2Array([p, p + u * L * 0.45 + o * t * 0.17, p + u * L, p + u * L * 0.5 - o * t * 0.12]), PALME[0])
				c.polygone(PackedVector2Array([p, p + u * L * 0.45 + o * t * 0.1, p + u * L * 0.9]), PALME[1] if u.dot(Vector2(-0.6, -0.8)) < 0.3 else PALME[2])
				c.barre(p + u * t * 0.1, p + u * L * 0.92, PALME[2], 0.06)
			c.disque(p, t * 0.12, PALME[3], 8)
		ObjetsRallye.CACTUS:
			var v := h.randf()
			if v < 0.45:
				# un cactus cierge vu d'en haut : le fût, ses bras, leurs côtes éclairées, une fleur
				c.disque(p, t * 0.34, CACTUS[0], 10)
				for k in 2 + h.randi() % 3:
					var a := O.angle[i] + k * TAU / 3.2 + h.randf() * 0.4
					var u := Vector2(cos(a), sin(a))
					c.barre(p, p + u * t * 0.75, CACTUS[0], t * 0.34)
					c.disque(p + u * t * 0.75, t * 0.17, CACTUS[1], 8)
					c.disque(p + u * t * 0.75 - Vector2(0.04, 0.05) * t, t * 0.08, CACTUS[2], 6)
				c.disque(p - Vector2(0.06, 0.08) * t, t * 0.24, CACTUS[1], 10)
				c.disque(p - Vector2(0.1, 0.12) * t, t * 0.1, CACTUS[2] if h.randf() < 0.7 else CACTUS[4], 6)
			elif v < 0.75:
				# une raquette (le nopal) : des palettes ovales serrées
				for k in 4 + h.randi() % 3:
					var a := O.angle[i] + k * 1.3
					var u := Vector2(cos(a), sin(a))
					var q := p + u * t * (0.2 + 0.4 * h.randf())
					var pts := PackedVector2Array()
					for j in 10:
						var b := j * TAU / 10
						pts.append(q + (u * cos(b) * 0.42 + u.orthogonal() * sin(b) * 0.28) * t)
					c.polygone(pts, CACTUS[1] if k % 2 else CACTUS[0])
					c.disque(q - Vector2(0.08, 0.1) * t, t * 0.1, CACTUS[2], 6)
			else:
				# un agave : une rosette de feuilles pointues, bleutées
				for etage in 2:
					var pts := PackedVector2Array()
					var nb := 10
					for k in nb * 2:
						var a := O.angle[i] + etage * 0.3 + k * PI / nb
						pts.append(p + Vector2(cos(a), sin(a)) * t * (1.0 - 0.35 * etage) * (1.0 if k % 2 == 0 else 0.3))
					c.polygone(pts, CACTUS[3].darkened(0.25) if etage == 0 else CACTUS[3])
		ObjetsRallye.SAPIN:
			# un sapin : des étages d'aiguilles en étoile, du plus large au plus clair
			# (sous la neige : les étages du dessus blancs ; en montagne, le dernier poudré)
			var couleurs: Array = SAPIN
			if decor == "neige": couleurs = [SAPIN[0], NEIGE[0], NEIGE[2]]
			elif decor == "montagne" and h.randf() < 0.45: couleurs = [SAPIN[0], SAPIN[1], Color("#dfe7e3")]
			for etage in 3:
				var R := t * (1.0 - 0.28 * etage)
				var pts := PackedVector2Array()
				var nb := 9
				var a0 := O.angle[i] + etage * 0.35
				for k in nb * 2:
					var a := a0 + k * PI / nb
					pts.append(p + Vector2(cos(a), sin(a)) * (R if k % 2 == 0 else R * 0.62))
				c.polygone(pts, couleurs[etage])
			c.disque(p, t * 0.1, SAPIN[1] if enneige else SAPIN[2].lightened(0.15), 8)
