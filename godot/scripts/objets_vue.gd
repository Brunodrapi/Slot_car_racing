## GRIP RALLYE : les objets du bord de la spéciale (ObjetsRallye), vus d'en haut. Au sol, sous les voitures :
## les rochers, les troncs couchés, les souches, l'ombre des arbres ; par-dessus tout (comme la couche du dessus
## du décor), la cime des arbres et des sapins. Par paquets voisins : ceux hors de l'écran ne coûtent rien.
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


func _init(piste: Piste) -> void:
	O = ObjetsRallye.de(piste)
	light_mask = 1 | Decor.LUMIERE_SOL
	var cimes := Node2D.new()
	cimes.z_index = 4
	cimes.light_mask = 0
	add_child(cimes)
	for debut in range(0, O.x.size(), PAQUET):
		var fin := mini(debut + PAQUET, O.x.size())
		var sol := Node2D.new()
		sol.light_mask = light_mask
		sol.draw.connect(func(): for i in range(debut, fin): _sol(sol, i))
		add_child(sol)
		var haut := Node2D.new()
		haut.light_mask = 0
		haut.draw.connect(func(): for i in range(debut, fin): _cime(haut, i))
		cimes.add_child(haut)


func _sol(c: CanvasItem, i: int) -> void:
	var p := Vector2(O.x[i], O.y[i])
	var t: float = O.taille[i]
	var h := RandomNumberGenerator.new()
	h.seed = O.graine[i]
	match O.sorte[i]:
		ObjetsRallye.ARBRE, ObjetsRallye.SAPIN:
			c.draw_circle(p + OMBRE_DECALE * t, t * 0.95, OMBRE)
		ObjetsRallye.ROCHER:
			var pts := PackedVector2Array()
			for k in 8:
				var a := k * TAU / 8 + O.angle[i] + (h.randf() - 0.5) * 0.5
				pts.append(p + Vector2(cos(a), sin(a)) * t * (0.78 + 0.22 * h.randf()))
			var ombre := PackedVector2Array()
			for q in pts: ombre.append(q + OMBRE_DECALE * t * 0.5)
			c.draw_colored_polygon(ombre, OMBRE)
			c.draw_colored_polygon(pts, PIERRE[1])
			# la face éclairée, vers la lumière
			var face := PackedVector2Array()
			for q in pts: face.append(p + (q - p) * 0.55 - Vector2(0.22, 0.28) * t)
			c.draw_colored_polygon(face, PIERRE[2])
			var tour := pts.duplicate()
			tour.append(pts[0])
			c.draw_polyline(tour, PIERRE[0], 0.07)
		ObjetsRallye.TRONC:
			var u := Vector2(O.ax[i], O.ay[i])
			var d := u.normalized()
			var nrm := Vector2(-d.y, d.x)
			var rr: float = O.r[i]
			var corps := PackedVector2Array([p - u - nrm * rr, p + u - nrm * rr, p + u + nrm * rr, p - u + nrm * rr])
			var ombre := PackedVector2Array()
			for q in corps: ombre.append(q + OMBRE_DECALE * rr * 1.4)
			c.draw_colored_polygon(ombre, OMBRE)
			c.draw_colored_polygon(corps, BOIS[0])
			# le dessus du tronc, plus clair
			var cs := -0.35 if nrm.y > 0 else 0.35
			c.draw_line(p - u * 0.97 + nrm * rr * cs, p + u * 0.97 + nrm * rr * cs, BOIS[1], rr * 0.55)
			# l'écorce
			for k in 4:
				var a := (h.randf() * 1.6 - 0.8)
				var q := p + u * a
				c.draw_line(q - nrm * rr * 0.8, q + nrm * rr * 0.5 + d * 0.15, BOIS[0].darkened(0.25), 0.05)
			# les deux bouts sciés
			for bout in [p - u, p + u]:
				c.draw_circle(bout, rr, BOIS[0])
				c.draw_circle(bout, rr * 0.82, BOIS[2])
				c.draw_arc(bout, rr * 0.5, 0, TAU, 14, BOIS[3], 0.04)
				c.draw_arc(bout, rr * 0.22, 0, TAU, 10, BOIS[3], 0.04)
		ObjetsRallye.SOUCHE:
			c.draw_circle(p + OMBRE_DECALE * t * 0.6, t, OMBRE)
			c.draw_circle(p, t, BOIS[0])
			c.draw_circle(p, t * 0.8, BOIS[2])
			c.draw_arc(p, t * 0.52, 0, TAU, 16, BOIS[3], 0.04)
			c.draw_arc(p, t * 0.25, 0, TAU, 10, BOIS[3], 0.04)


func _cime(c: CanvasItem, i: int) -> void:
	var p := Vector2(O.x[i], O.y[i])
	var t: float = O.taille[i]
	var h := RandomNumberGenerator.new()
	h.seed = O.graine[i] + 1
	match O.sorte[i]:
		ObjetsRallye.ARBRE:
			# un feuillu : des touffes autour d'un cœur sombre, éclairées d'en haut à gauche
			c.draw_circle(p, t, FEUILLU[0])
			var n := 6 + h.randi() % 3
			for k in n:
				var a := k * TAU / n + h.randf() * 0.6 + O.angle[i]
				c.draw_circle(p + Vector2(cos(a), sin(a)) * t * 0.6, t * (0.36 + 0.1 * h.randf()), FEUILLU[1])
			c.draw_circle(p - Vector2(0.2, 0.26) * t, t * 0.46, FEUILLU[2])
			for k in 3:
				var a := h.randf() * TAU
				c.draw_circle(p - Vector2(0.3, 0.35) * t + Vector2(cos(a), sin(a)) * t * 0.22, t * 0.14, FEUILLU[3])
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
				c.draw_colored_polygon(pts, SAPIN[etage])
			c.draw_circle(p, t * 0.1, SAPIN[2].lightened(0.15))
