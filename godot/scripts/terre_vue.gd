## GRIP RALLYE : la route de terre, posée par-dessus la route du décor (Decor, couche du sol), sous les
## voitures et ce qui passe au-dessus d'elles.
##
## Le long de la piste, du bord droit (lat < 0) au bord gauche (lat > 0) :
##   - les dégagements du circuit (bitume peint, bacs à gravier : asphaltW, bacW) deviennent de l'herbe ;
##   - les bas-côtés de gravier, qui débordent de BORD mètres et s'effacent vers l'extérieur ;
##   - la terre, sur la route et ses vibreurs, d'une texture de bruit calée sur le monde (TUILE mètres) ;
##   - deux ornières plus sombres, de part et d'autre de la trajectoire idéale (lines.racing).
## Puis la ligne de départ, en damier, et les notes peintes au sol (Marquages).
class_name TerreVue
extends Node2D

const TUILE := 7.0                     # mètres couverts par la texture
const BORD := 1.6                      # le gravier déborde de la route
const TERRE := Color("#9b7a55")
const TERRE_CLAIRE := Color("#b48f66")
const TERRE_SOMBRE := Color("#7d5f40")
const GRAVIER := Color("#c3a980")
const ORNIERE := Color(0.32, 0.22, 0.13, 0.30)
const HERBE_SOMBRE := Color("#537f48")  # l'herbe du thème « forest » de Stand de frites (js/render.js)
const HERBE_CLAIRE := Color("#6a9a5c")
const FONDU := 1.2                     # mètres où l'herbe des dégagements s'efface
const ORNIERE_ECART := 0.8             # de chaque côté de la trajectoire
const ORNIERE_LARGEUR := 0.55


func _init(piste: Piste) -> void:
	light_mask = 1 | Decor.LUMIERE_SOL
	var tex := ImageTexture.create_from_image(_texture(TERRE_SOMBRE, TERRE_CLAIRE, 0.012))
	var bords := func(i: int, dedans: float, dehors: float) -> Array:
		return [Vector2(piste.xs[i] + piste.nx[i] * dehors, piste.ys[i] + piste.ny[i] * dehors),
			Vector2(piste.xs[i] + piste.nx[i] * dedans, piste.ys[i] + piste.ny[i] * dedans)]
	var n := piste.n
	# une spéciale (Piste.ouverte) ne se referme pas : pas de bande du dernier point au premier
	var nq := n - 1 if piste.ouverte else n
	# les dégagements du circuit (bitume peint, bacs à gravier) deviennent de l'herbe, en fondu sur le
	# dernier mètre (les protections, au-delà, restent visibles)
	var herbe := SurfaceTool.new()
	herbe.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vh := 0
	for cote in [1.0, -1.0]:
		var c := "L" if cote > 0 else "R"
		var aw: PackedFloat64Array = piste.asphaltW.get(c, PackedFloat64Array())
		var bw: PackedFloat64Array = piste.bacW.get(c, PackedFloat64Array())
		for i in nq + 1:
			var k := i % n
			var route: float = (piste.hwL[k] if cote > 0 else piste.hwR[k]) + piste.kerb[k]
			var large := maxf(aw[k] if aw.size() == n else 0.0, bw[k] if bw.size() == n else 0.0)
			var plein := maxf(0.0, large - FONDU)
			var pts: Array = [route, route + plein, route + large]
			var s := i * piste.ds
			for j in 3:
				var q := Vector2(piste.xs[k] + piste.nx[k] * cote * pts[j], piste.ys[k] + piste.ny[k] * cote * pts[j])
				herbe.set_color(Color(1, 1, 1, 0.0 if j == 2 else 1.0)); herbe.set_uv(q / TUILE); herbe.add_vertex(_v3(q))
		for i in nq:
			var a := vh + i * 3
			for q in [a, a + 1, a + 3, a + 1, a + 4, a + 3, a + 1, a + 2, a + 4, a + 2, a + 5, a + 4]: herbe.add_index(q)
		vh += (nq + 1) * 3
	_ajoute(herbe.commit(), ImageTexture.create_from_image(_texture(HERBE_SOMBRE, HERBE_CLAIRE, 0.0)))
	# les bas-côtés : de chaque côté, du bord de la route (opaque) jusqu'à BORD plus loin (transparent)
	var gravier := SurfaceTool.new()
	gravier.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cote in [1.0, -1.0]:
		for i in nq + 1:
			var k := i % n
			var route: float = (piste.hwL[k] if cote > 0 else piste.hwR[k]) + piste.kerb[k]
			var b: Array = bords.call(k, cote * route, cote * (route + BORD))
			gravier.set_color(Color(GRAVIER, 0.0)); gravier.set_uv(Vector2(0, 0)); gravier.add_vertex(_v3(b[0]))
			gravier.set_color(Color(GRAVIER, 0.85)); gravier.set_uv(Vector2(0, 0)); gravier.add_vertex(_v3(b[1]))
		var o: int = 0 if cote > 0 else (nq + 1) * 2
		for i in nq:
			var a := o + i * 2
			for q in [a, a + 1, a + 2, a + 1, a + 3, a + 2]: gravier.add_index(q)
	_ajoute(gravier.commit(), null)
	# la terre : la route et ses vibreurs, la texture dans le sens de la piste
	var terre := SurfaceTool.new()
	terre.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nq + 1:
		var k := i % n
		var g: float = piste.hwL[k] + piste.kerb[k]
		var d: float = piste.hwR[k] + piste.kerb[k]
		var s := i * piste.ds
		var b: Array = bords.call(k, -d, g)
		# la texture calée sur le monde, pas sur la piste : à l'intérieur d'une épingle, où la bande se
		# replie sur elle-même, les triangles qui se recouvrent montrent la même terre (sans rayons)
		terre.set_color(Color.WHITE); terre.set_uv(b[0] / TUILE); terre.add_vertex(_v3(b[0]))
		terre.set_color(Color.WHITE); terre.set_uv(b[1] / TUILE); terre.add_vertex(_v3(b[1]))
	for i in nq:
		var a := i * 2
		for q in [a, a + 1, a + 2, a + 1, a + 3, a + 2]: terre.add_index(q)
	_ajoute(terre.commit(), tex)
	# les ornières, de part et d'autre de la trajectoire
	var ornieres := SurfaceTool.new()
	ornieres.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ligne: PackedFloat64Array = piste.lines.get("racing", PackedFloat64Array())
	var m := 0
	if ligne.size() == n:
		for cote in [1.0, -1.0]:
			for i in nq + 1:
				var k := i % n
				var c: float = ligne[k] + cote * ORNIERE_ECART
				var b: Array = bords.call(k, c - ORNIERE_LARGEUR / 2, c + ORNIERE_LARGEUR / 2)
				for p in b:
					ornieres.set_color(ORNIERE); ornieres.set_uv(Vector2.ZERO); ornieres.add_vertex(_v3(p))
			var o := m
			for i in nq:
				var a := o + i * 2
				for q in [a, a + 1, a + 2, a + 1, a + 3, a + 2]: ornieres.add_index(q)
			m += (nq + 1) * 2
		_ajoute(ornieres.commit(), null)
	# la ligne de départ : un damier de deux rangées sur toute la largeur (une spéciale : au départ, et
	# l'arrivée de même)
	var depart := SurfaceTool.new()
	depart.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := 0
	for ligne_s in ([piste.depart, piste.arrivee] if piste.ouverte else [0.0]):
		var i0 := piste.idx(ligne_s)
		var g0: float = piste.hwL[i0]
		var d0: float = piste.hwR[i0]
		var cases := 10
		var t := Vector2(cos(piste.th[i0]), sin(piste.th[i0]))
		var nn := Vector2(piste.nx[i0], piste.ny[i0])
		var p0 := Vector2(piste.xs[i0], piste.ys[i0])
		var cote_case := (g0 + d0) / cases
		for r in 2:
			for c in cases:
				var lat := -d0 + c * cote_case
				var coin := p0 + nn * lat + t * (r * cote_case - cote_case)
				var col := Color("#f4f1ea") if (r + c) % 2 == 0 else Color("#1d1d1f")
				for p in [coin, coin + nn * cote_case, coin + nn * cote_case + t * cote_case, coin + t * cote_case]:
					depart.set_color(col); depart.set_uv(Vector2.ZERO); depart.add_vertex(_v3(p))
				for q in [v, v + 1, v + 2, v, v + 2, v + 3]: depart.add_index(q)
				v += 4
	_ajoute(depart.commit(), null)
	# les notes peintes sur la terre, comme les marquages des circuits (js/render.js, _drawBoards)
	var notes := Marquages.new()
	notes.prepare(piste)
	notes.light_mask = light_mask
	add_child(notes)


static func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, p.y, 0)


func _ajoute(maille: ArrayMesh, tex: Texture2D) -> void:
	var mi := MeshInstance2D.new()
	mi.mesh = maille
	if tex:
		mi.texture = tex
		mi.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		mi.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.light_mask = light_mask
	add_child(mi)


## La terre : deux bruits, un large pour les plaques plus claires ou plus sombres, un fin pour le grain,
## et des cailloux clairs semés. La texture se raccorde à elle-même (get_seamless_image).
static func _texture(sombre: Color, clair: Color, cailloux: float) -> Image:
	var large := FastNoiseLite.new()
	large.seed = 11; large.frequency = 0.012; large.fractal_octaves = 3
	var fin := FastNoiseLite.new()
	fin.seed = 5; fin.frequency = 0.09; fin.fractal_octaves = 2
	var a := large.get_seamless_image(256, 256)
	var b := fin.get_seamless_image(256, 256)
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var h := RandomNumberGenerator.new()
	h.seed = 3
	for y in 256:
		for x in 256:
			var la := a.get_pixel(x, y).r
			var fi := b.get_pixel(x, y).r
			var c := sombre.lerp(clair, clampf(la * 1.3 - 0.15, 0, 1))
			c = c.lerp(sombre, clampf((0.45 - fi) * 1.2, 0, 0.35))
			if h.randf() < cailloux: c = c.lerp(GRAVIER.lightened(0.15), 0.7)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return img


## LES NOTES PEINTES SUR LA TERRE (Bruno : « pour les indications de virage, c'est mieux sur le chemin
## directement, comme avant dans les circuits ; avec en plus l'affichage en haut ») : pour chaque virage de
## Rallye.virages — les mêmes que les notes du haut —, la flèche de sa note au milieu de la route, et la
## distance qui reste jusqu'à son entrée : à 100 m s'il y a la place depuis le virage d'avant, sinon à 50,
## sinon juste avant lui, sans chiffre (comme sur les circuits quand deux virages s'enchaînent). La même
## grammaire que js/render.js : de la peinture claire, usée (82 %), étirée dans le sens de la marche, à
## la mesure de la largeur de la piste.
class Marquages extends Node2D:
	const PEINTURE := Color(0.94, 0.925, 0.894, 0.82)
	const FILET := Color(0.05, 0.04, 0.07, 0.55)
	var liste: Array = []      # { pos, cap, w, l, glyphe, sens, chiffre }

	func prepare(piste: Piste) -> void:
		var v: Array = Rallye.virages(piste)
		for k in v.size():
			var prec: Dictionary = v[(k - 1 + v.size()) % v.size()]
			var place := piste.diff(prec.fin, v[k].debut)
			# le premier virage d'une spéciale : la place depuis le début de la route
			if piste.ouverte and k == 0: place = float(v[k].debut)
			var recul := 100.0 if place >= 115 else (50.0 if place >= 62 else minf(20.0, maxf(0, place - 8)))
			var s := piste.wrap_(float(v[k].debut) - recul)
			var i := piste.idx(s)
			var hw := (piste.hwL[i] + piste.hwR[i]) / 2
			var w := hw * 1.25
			liste.append({ pos = piste.pos(s, 0.0), cap = piste.headingAt(s), w = w, l = w * 1.7,
				glyphe = Rallye.glyphe(v[k]), sens = int(v[k].sens), chiffre = int(recul) if recul >= 50 else 0 })
		queue_redraw()

	func _draw() -> void:
		var police := Style.racing()
		for m in liste:
			var l: float = m.l
			var w: float = m.w
			var chiffre: bool = m.chiffre > 0
			draw_set_transform(m.pos, m.cap + PI / 2, Vector2.ONE)
			Rallye.dessineFleche(self, Vector2(0, l * (-0.28 if chiffre else -0.08)), w, l * (0.46 if chiffre else 0.58), m.glyphe, m.sens, PEINTURE, w * 0.12)
			if chiffre:
				# le chiffre, net au plus près : écrit 16 fois plus grand, puis réduit
				var taille := roundi(w * 0.42 * 16)
				var txt := str(m.chiffre)
				var larg := police.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
				draw_set_transform(m.pos, m.cap + PI / 2, Vector2.ONE / 16.0)
				var o := Vector2(-larg / 2, l * 0.14 * 16 + taille * 0.36)
				draw_string_outline(police, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, roundi(taille * 0.17), FILET)
				draw_string(police, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, PEINTURE)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

