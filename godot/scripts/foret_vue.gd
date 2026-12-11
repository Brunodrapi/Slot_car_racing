## GRIP RALLYE, LA SPÉCIALE : son sol et sa forêt, dessinés par Godot (une spéciale n'a pas de décor capté du
## jeu web, Decor). Sous la route (TerreVue) et les objets du bord (ObjetsVue) :
##   - le sol, partout : un bruit de deux couleurs, calé sur le monde (PRAIRIE_TUILE mètres) ;
##   - la forêt, de chaque côté de la route, de sa lisière (Piste.foret, E) jusqu'au terrain d'un autre bout
##     de la route (G) : le sous-bois qui s'assombrit sur quelques mètres, puis la canopée, des cimes
##     serrées. La rangée d'arbres de la lisière (ObjetsRallye) passe par-dessus la couture.
## Selon le décor de la spéciale (Piste.decor, DECORS) : « foret », l'automne des Ardennes (les couleurs de
## Stand de frites, js/tracks.js) ; « montagne », l'herbe sèche d'un col en hiver, des plaques de neige, les
## pins et les mélèzes nus, poudrés de blanc ; « neige », tout blanc, les sapins chargés de neige.
class_name ForetVue
extends Node2D

const PRAIRIE := Color("#537f48")          # l'herbe du thème « forest » (TerreVue.HERBE_SOMBRE)
const PRAIRIE_CLAIRE := Color("#6a9a5c")
const PRAIRIE_TUILE := 48.0
const SOUS_BOIS := Color("#3b4428")
const CANOPEE_TUILE := 40.0              # mètres couverts par la texture de la canopée…
const CANOPEE_PX := 512                    # … en tant de pixels
const FONDU := 3.0                         # le sous-bois s'assombrit sur tant de mètres
const RETRAIT := 1.5                       # la canopée commence un peu après la lisière
# les cimes : vert qui résiste, olive, rouge orangé, orange, moutarde, jaune, et des sapins (base, lumière)
const CIMES := [["#55693F", "#80985A"], ["#878A45", "#B8B866"], ["#AE4D2F", "#E0784E"], ["#C97B3C", "#F4AE68"],
	["#AD7D2A", "#DEAE4C"], ["#BF9A33", "#EECD5E"], ["#2E4B33", "#3A5B3D"], ["#2E4B33", "#3A5B3D"], ["#55693F", "#80985A"]]
# LES DÉCORS : le sol (deux couleurs, la part couverte de plaques de neige), le sous-bois, les cimes (base,
# lumière), et le blanc qui les poudre (0 : rien ; 1 : la lumière des cimes est de la neige)
const DECORS := {
	"foret": { sol = [PRAIRIE, PRAIRIE_CLAIRE], plaques = 0.0, sousBois = SOUS_BOIS, cimes = CIMES, poudre = 0.0 },
	"montagne": { sol = [Color("#6d6c4f"), Color("#8f8b66")], plaques = 0.3, sousBois = Color("#2c372c"),
		cimes = [["#264030", "#3a5a40"], ["#2E4B33", "#46664A"], ["#31503a", "#4d7050"], ["#6e6550", "#958b6e"], ["#264030", "#3a5a40"]], poudre = 0.45 },
	"neige": { sol = [Color("#dde5ec"), Color("#f7fafc")], plaques = 0.0, sousBois = Color("#b3c1cd"),
		cimes = [["#1f3a2a", "#f1f5f8"], ["#26422f", "#e6edf3"], ["#1b3124", "#f7f9fb"], ["#2b4734", "#dfe8ef"]], poudre = 1.0 },
}
const NEIGE_SOL := Color("#eef2f5")


## Le décor d'une spéciale (DECORS), « foret » s'il n'est pas connu.
static func decorDe(piste: Piste) -> Dictionary:
	return DECORS.get(piste.decor, DECORS["foret"])


## La couleur du fond, sous tout (Decor.fond) : celle du sol.
static func fondDe(piste: Piste) -> Color:
	var d := decorDe(piste)
	return (d.sol[0] as Color).lerp(NEIGE_SOL, float(d.plaques) * 0.5)


func _init(piste: Piste) -> void:
	light_mask = 1 | Decor.LUMIERE_SOL
	var d := decorDe(piste)
	# le sol : un grand carré autour de la spéciale
	var b := Rect2(piste.xs[0], piste.ys[0], 0, 0)
	for i in range(0, piste.n, 10): b = b.expand(Vector2(piste.xs[i], piste.ys[i]))
	b = b.grow(400)
	var sol := SurfaceTool.new()
	sol.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]:
		sol.set_color(Color.WHITE); sol.set_uv(q / PRAIRIE_TUILE); sol.add_vertex(Vector3(q.x, q.y, 0))
	for k in [0, 1, 2, 0, 2, 3]: sol.add_index(k)
	var img: Image = TerreVue._texture(d.sol[0], d.sol[1], 0.0)
	if float(d.plaques) > 0: _plaques(img, float(d.plaques))
	_ajoute(sol.commit(), ImageTexture.create_from_image(img))
	if piste.foret.is_empty(): return
	var sousBois: Color = d.sousBois
	# la forêt, côté par côté : le sous-bois (fondu depuis la lisière), puis la canopée
	var bois := SurfaceTool.new()
	bois.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cimes := SurfaceTool.new()
	cimes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nb := 0
	var nc := 0
	for c in ["L", "R"]:
		var cote := 1.0 if c == "L" else -1.0
		var E: PackedFloat64Array = piste.foret["E_" + c]
		var G: PackedFloat64Array = piste.foret["G_" + c]
		for i in piste.n - 1:
			var j := i + 1
			if G[i] <= E[i] + 2 or G[j] <= E[j] + 2: continue
			var p := func(k: int, dd: float) -> Vector2:
				return Vector2(piste.xs[k] + piste.nx[k] * cote * dd, piste.ys[k] + piste.ny[k] * cote * dd)
			# le sous-bois : transparent sur la lisière, plein FONDU mètres plus loin, jusqu'au bout
			var pts := [[p.call(i, E[i]), p.call(i, minf(E[i] + FONDU, G[i])), p.call(i, G[i])],
				[p.call(j, E[j]), p.call(j, minf(E[j] + FONDU, G[j])), p.call(j, G[j])]]
			for r in 2:
				for k in 3:
					var q: Vector2 = pts[r][k]
					bois.set_color(Color(sousBois, 0.0 if k == 0 else 1.0)); bois.set_uv(Vector2.ZERO); bois.add_vertex(Vector3(q.x, q.y, 0))
			for k in [0, 1, 3, 1, 4, 3, 1, 2, 4, 2, 5, 4]: bois.add_index(nb + k)
			nb += 6
			# la canopée, un peu en retrait de la lisière
			var a0 := E[i] + RETRAIT
			var a1 := E[j] + RETRAIT
			if G[i] <= a0 + 0.5 or G[j] <= a1 + 0.5: continue
			for q in [p.call(i, a0), p.call(i, G[i]), p.call(j, a1), p.call(j, G[j])]:
				cimes.set_color(Color.WHITE); cimes.set_uv(q / CANOPEE_TUILE); cimes.add_vertex(Vector3(q.x, q.y, 0))
			for k in [0, 1, 2, 1, 3, 2]: cimes.add_index(nc + k)
			nc += 4
	if nb: _ajoute(bois.commit(), null)
	if nc: _ajoute(cimes.commit(), ImageTexture.create_from_image(_canopee(d)))


## Des plaques de neige sur le sol (la montagne en hiver) : là où un bruit large dépasse un seuil, le blanc,
## au bord adouci ; la part couverte vaut à peu près `part`.
static func _plaques(img: Image, part: float) -> void:
	var b := FastNoiseLite.new()
	b.seed = 41; b.frequency = 0.02; b.fractal_octaves = 3
	var t := b.get_seamless_image(img.get_width(), img.get_height())
	var seuil := 1.0 - part
	for y in img.get_height():
		for x in img.get_width():
			var v := t.get_pixel(x, y).r
			var f := clampf((v - seuil) / 0.1, 0, 1)
			if f > 0: img.set_pixel(x, y, img.get_pixel(x, y).lerp(NEIGE_SOL, f * 0.95))
	img.generate_mipmaps()


func _ajoute(maille: ArrayMesh, tex: Texture2D) -> void:
	var mi := MeshInstance2D.new()
	mi.mesh = maille
	if tex:
		mi.texture = tex
		mi.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		mi.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.light_mask = light_mask
	add_child(mi)


## La canopée vue d'en haut : des cimes serrées, chacune de sa couleur — l'ombre qu'elle porte, des touffes autour
## d'un cœur, puis les touffes éclairées d'en haut à gauche et un reflet. Peintes en quatre passes (toutes les ombres,
## puis toutes les cimes…) sur une texture qui se raccorde à elle-même (chaque disque est aussi peint de l'autre côté).
static func _canopee(d: Dictionary) -> Image:
	var T := CANOPEE_PX
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	var sousBois: Color = d.sousBois
	var poudre: float = d.poudre
	img.fill(sousBois.darkened(0.25) if poudre < 1 else Color("#21352a"))
	var h := RandomNumberGenerator.new()
	h.seed = 21
	var cimes := []
	var pals: Array = d.cimes
	for k in 160:
		var pal: Array = pals[h.randi() % pals.size()]
		# poudrées de neige : la lumière tourne au blanc, d'autant plus que le décor est enneigé
		var clair := Color(pal[1]).lerp(sousBois, 0.12) if poudre < 1 else Color(pal[1])
		if poudre > 0 and poudre < 1 and h.randf() < poudre: clair = clair.lerp(NEIGE_SOL, 0.75)
		cimes.append({ c = Vector2(h.randf() * T, h.randf() * T), r = (2.0 + 1.4 * h.randf()) * T / CANOPEE_TUILE,
			base = Color(pal[0]).lerp(SOUS_BOIS, 0.18 if poudre < 1 else 0.0), clair = clair, a = h.randf() * TAU })
	for passe in 4:
		for m in cimes:
			var c: Vector2 = m.c
			var R: float = m.r
			match passe:
				0: _disque(img, c + Vector2(0.22, 0.3) * R, R * 1.02, Color(0.08, 0.1, 0.05))
				1:
					_disque(img, c, R * 0.72, m.base)
					for k in 6:
						var a: float = m.a + k * TAU / 6
						_disque(img, c + Vector2(cos(a), sin(a)) * R * 0.45, R * 0.5, m.base)
				2:
					for k in 3:
						var a: float = m.a + k * 2.1
						_disque(img, c - Vector2(0.22, 0.28) * R + Vector2(cos(a), sin(a)) * R * 0.2, R * 0.36, m.clair)
				3: _disque(img, c - Vector2(0.34, 0.4) * R, R * 0.15, Color(m.clair).lightened(0.18))
	img.generate_mipmaps()
	return img


## Un disque plein, peint ligne par ligne, qui passe d'un bord de la texture à l'autre.
static func _disque(img: Image, c: Vector2, r: float, col: Color) -> void:
	var T := img.get_width()
	for dy in range(-int(r), int(r) + 1):
		var w := int(sqrt(maxf(0, r * r - dy * dy)))
		var y := posmod(int(c.y) + dy, T)
		var x0 := posmod(int(c.x) - w, T)
		var l := 2 * w + 1
		if x0 + l <= T: img.fill_rect(Rect2i(x0, y, l, 1), col)
		else:
			img.fill_rect(Rect2i(x0, y, T - x0, 1), col)
			img.fill_rect(Rect2i(0, y, l - (T - x0), 1), col)
