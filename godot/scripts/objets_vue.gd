## GRIP RALLYE : les objets du bord de la spéciale (ObjetsRallye), vus d'en haut. Au sol, sous les voitures :
## les rochers, les troncs couchés, les souches, l'ombre des arbres ; par-dessus tout (comme la couche du dessus
## du décor), la cime des arbres et des sapins. Par paquets voisins : ceux hors de l'écran ne coûtent rien.
## Chaque paquet est un seul dessin (Lot : ses disques, polygones et traits en triangles, une seule liste) :
## dessinés forme par forme, les 3300 objets de la spéciale envoyaient 1400 dessins par image à la carte
## graphique, et la course ramait au téléphone (Bruno : « Ça lag pas mal »).
class_name ObjetsVue
extends Node2D

const PAQUET := 20
const OMBRE := Color(0.05, 0.08, 0.03, 0.28)
const OMBRE_DECALE := Vector2(0.35, 0.55)        # la lumière vient d'en haut à gauche (en longueurs de l'objet)
const FEUILLU := [Color("#2b542a"), Color("#3b6f33"), Color("#578f42"), Color("#6fa64f")]
const SAPIN := [Color("#1c3f26"), Color("#285634"), Color("#3c7140")]
const PIERRE := [Color("#64615a"), Color("#8b8880"), Color("#b2aea4")]
const BOIS := [Color("#5a3d25"), Color("#7a5634"), Color("#caa676"), Color("#9a774e")]

var O: ObjetsRallye
var sommets := 0                                  # combien de sommets en tout (les essais le lisent)
var _maillages: Array[ArrayMesh] = []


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
	light_mask = 1 | Decor.LUMIERE_SOL
	var cimes := Node2D.new()
	cimes.z_index = 4
	cimes.light_mask = 0
	add_child(cimes)
	for debut in range(0, O.x.size(), PAQUET):
		var fin := mini(debut + PAQUET, O.x.size())
		var bas := Lot.new()
		var dessus := Lot.new()
		for k in range(debut, fin):
			_sol(bas, k)
			_cime(dessus, k)
		sommets += bas.v.size() + dessus.v.size()
		var mBas := bas.maillage()
		var mHaut := dessus.maillage()
		if mBas:
			_maillages.append(mBas)
			var sol := Node2D.new()
			sol.light_mask = light_mask
			sol.draw.connect(func(): sol.draw_mesh(mBas, null))
			add_child(sol)
		if mHaut:
			_maillages.append(mHaut)
			var haut := Node2D.new()
			haut.light_mask = 0
			haut.draw.connect(func(): haut.draw_mesh(mHaut, null))
			cimes.add_child(haut)


func _sol(c: Lot, i: int) -> void:
	var p := Vector2(O.x[i], O.y[i])
	var t: float = O.taille[i]
	var h := RandomNumberGenerator.new()
	h.seed = O.graine[i]
	match O.sorte[i]:
		ObjetsRallye.ARBRE, ObjetsRallye.SAPIN:
			c.disque(p + OMBRE_DECALE * t, t * 0.95, OMBRE, 12)
		ObjetsRallye.ROCHER:
			var pts := PackedVector2Array()
			for k in 8:
				var a := k * TAU / 8 + O.angle[i] + (h.randf() - 0.5) * 0.5
				pts.append(p + Vector2(cos(a), sin(a)) * t * (0.78 + 0.22 * h.randf()))
			var ombre := PackedVector2Array()
			for q in pts: ombre.append(q + OMBRE_DECALE * t * 0.5)
			c.polygone(ombre, OMBRE)
			c.polygone(pts, PIERRE[1])
			# la face éclairée, vers la lumière
			var face := PackedVector2Array()
			for q in pts: face.append(p + (q - p) * 0.55 - Vector2(0.22, 0.28) * t)
			c.polygone(face, PIERRE[2])
			var tour := pts.duplicate()
			tour.append(pts[0])
			c.ligne(tour, PIERRE[0], 0.07)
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
			c.barre(p - u * 0.97 + nrm * rr * cs, p + u * 0.97 + nrm * rr * cs, BOIS[1], rr * 0.55)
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
			c.disque(p, t * 0.8, BOIS[2], 12)
			c.cercle(p, t * 0.52, BOIS[3], 0.04, 14)
			c.cercle(p, t * 0.25, BOIS[3], 0.04, 8)


func _cime(c: Lot, i: int) -> void:
	var p := Vector2(O.x[i], O.y[i])
	var t: float = O.taille[i]
	var h := RandomNumberGenerator.new()
	h.seed = O.graine[i] + 1
	match O.sorte[i]:
		ObjetsRallye.ARBRE:
			# un feuillu : des touffes autour d'un cœur sombre, éclairées d'en haut à gauche
			c.disque(p, t, FEUILLU[0], 16)
			var n := 6 + h.randi() % 3
			for k in n:
				var a := k * TAU / n + h.randf() * 0.6 + O.angle[i]
				c.disque(p + Vector2(cos(a), sin(a)) * t * 0.6, t * (0.36 + 0.1 * h.randf()), FEUILLU[1], 10)
			c.disque(p - Vector2(0.2, 0.26) * t, t * 0.46, FEUILLU[2], 12)
			for k in 3:
				var a := h.randf() * TAU
				c.disque(p - Vector2(0.3, 0.35) * t + Vector2(cos(a), sin(a)) * t * 0.22, t * 0.14, FEUILLU[3], 6)
		ObjetsRallye.SAPIN:
			# un sapin : des étages d'aiguilles en étoile, du plus large au plus clair
			for etage in 3:
				var R := t * (1.0 - 0.28 * etage)
				var pts := PackedVector2Array()
				var nb := 9
				var a0 := O.angle[i] + etage * 0.35
				for k in nb * 2:
					var a := a0 + k * PI / nb
					pts.append(p + Vector2(cos(a), sin(a)) * (R if k % 2 == 0 else R * 0.62))
				c.polygone(pts, SAPIN[etage])
			c.disque(p, t * 0.1, SAPIN[2].lightened(0.15), 8)
