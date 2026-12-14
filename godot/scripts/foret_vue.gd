## GRIP RALLYE, LA SPÉCIALE : son sol et sa forêt, dessinés par Godot (une spéciale n'a pas de décor capté du
## jeu web, Decor). Sous la route (TerreVue) et les objets du bord (ObjetsVue) :
##   - le sol, partout : un bruit de deux couleurs, calé sur le monde (PRAIRIE_TUILE mètres) ;
##   - la forêt, de chaque côté de la route, de sa lisière (Piste.foret, E) jusqu'au terrain d'un autre bout
##     de la route (G) : le sous-bois qui s'assombrit sur quelques mètres, puis la canopée, des cimes
##     serrées. La rangée d'arbres de la lisière (ObjetsRallye) passe par-dessus la couture.
## Selon le décor de la spéciale (Piste.decor, DECORS) : « foret », l'automne des Ardennes (les couleurs de
## Stand de frites, js/tracks.js) ; « montagne », l'herbe sèche d'un col en hiver, des plaques de neige, les
## pins et les mélèzes nus, poudrés de blanc ; « neige », tout blanc, les sapins chargés de neige. Et celui de
## chaque rallye (outils/rallyes) : la savane du Kenya, le maquis de Sardaigne, les eucalyptus du Portugal…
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
	# LES RALLYES (outils/rallyes) : chacun son pays. En plus : des touffes semées sur le sol (combien sur la
	# texture, leurs couleurs, leur rayon en pixels), la couleur des feuillus du bord (ObjetsVue : sombre →
	# reflet), leur forme (« acacia » : plate et large ; « olivier » : en bouquets argentés), des buissons, des
	# rochers. La terre de la route : TerreVue.TERRES
	# la Norvège en été : la mousse, les épicéas, les pins, des bouleaux
	"norvege": { sol = [Color("#4f6b3f"), Color("#6b8a52")], plaques = 0.0, sousBois = Color("#24301e"), poudre = 0.0,
		cimes = [["#1f3a28", "#2f5236"], ["#2d4a2c", "#4a6b3c"], ["#5f8a3a", "#8fb35a"], ["#24402c", "#36593b"], ["#1f3a28", "#2f5236"]],
		feuillu = ["#3f6a2c", "#5a8a3c", "#7aa850", "#9cc56a"], pierre = ["#5d5f5c", "#86888a", "#acaeae"] },
	# le Kenya : la savane d'herbe sèche, des acacias, des buissons épineux, la latérite rouge
	"savane": { sol = [Color("#a08a4e"), Color("#c2a96a")], plaques = 0.0, sousBois = Color("#4a4a2a"), poudre = 0.0,
		cimes = [["#4a5a2a", "#7a8c45"]], touffes = [70, "#6b6a36", "#86844a", 2.0, 4.5],
		feuillu = ["#4d5a28", "#617034", "#7a8a42", "#97a656"], forme = "acacia",
		buisson = ["#5a5e2c", "#737a3a", "#8e9550"], pierre = ["#6e5444", "#94765f", "#b8987c"] },
	# le Portugal : les eucalyptus bleutés, quelques pins, l'herbe sèche
	"eucalyptus": { sol = [Color("#6a7046"), Color("#8a8a5a")], plaques = 0.0, sousBois = Color("#30372a"), poudre = 0.0,
		cimes = [["#4f6a55", "#7f9c84"], ["#5a7458", "#8aa68a"], ["#2f4a2e", "#4b6b43"], ["#62775a", "#97ac8c"], ["#4f6a55", "#7f9c84"]],
		feuillu = ["#435c4a", "#5a765e", "#7a9680", "#9ab39e"], buisson = ["#4a5a36", "#5f7244", "#7a8c58"] },
	# la Sardaigne : le maquis serré, les chênes-lièges, le granit, les murets de pierres sèches
	"maquis": { sol = [Color("#7a7a4c"), Color("#9c9864")], plaques = 0.0, sousBois = Color("#2f3a24"), poudre = 0.0,
		cimes = [["#33452a", "#52683a"]], touffes = [260, "#3f4f2c", "#56683a", 2.0, 5.0],
		feuillu = ["#2f4a28", "#40602f", "#577a3e", "#6a8f4a"], buisson = ["#34482a", "#4a6236", "#647c48"],
		pierre = ["#7d756d", "#a59c92", "#cbc2b6"] },
	# la Pologne : les champs, les pins, des bouleaux
	"plaine": { sol = [Color("#7c9a4a"), Color("#9fb862")], plaques = 0.0, sousBois = Color("#2a3a22"), poudre = 0.0,
		cimes = [["#2a4a2e", "#3f6a3c"], ["#34553a", "#4d7a4a"], ["#6a9440", "#98c060"], ["#2a4a2e", "#3f6a3c"]],
		feuillu = ["#3c6a2a", "#548a38", "#74aa4c", "#98c866"] },
	# la Lettonie : la pinède sur le sable, la bruyère
	"pinede": { sol = [Color("#5d6e3e"), Color("#7d8c52")], plaques = 0.0, sousBois = Color("#283322"), poudre = 0.0,
		cimes = [["#2b472c", "#46683f"], ["#31512f", "#557a45"], ["#25402a", "#3c5f3a"], ["#63893d", "#91b55c"]],
		feuillu = ["#3f6a2c", "#5a8a3c", "#7aa850", "#9cc56a"] },
	# la Finlande : les épicéas, les pins, les bouleaux, la mousse, le granit
	"finlande": { sol = [Color("#4d6a3c"), Color("#6c8a4e")], plaques = 0.0, sousBois = Color("#22301e"), poudre = 0.0,
		cimes = [["#1e3a26", "#2f5434"], ["#2a472b", "#466a3f"], ["#5a8a3a", "#8ab858"], ["#203d29", "#335a38"]],
		feuillu = ["#4a7a2e", "#64963e", "#86b456", "#a8cf72"], pierre = ["#6a6563", "#928c88", "#bab3ad"] },
	# la Grèce : l'herbe brûlée, les oliviers argentés, le calcaire blanc, les murets
	"grece": { sol = [Color("#9c8f5e"), Color("#bcae7a")], plaques = 0.0, sousBois = Color("#4a4a30"), poudre = 0.0,
		cimes = [["#5a6a4a", "#93a38a"]], touffes = [140, "#6e7048", "#8a8c5c", 1.6, 3.6],
		feuillu = ["#56664a", "#71836a", "#93a38a", "#b3c0aa"], forme = "olivier",
		buisson = ["#5c6440", "#757e52", "#929a6a"], pierre = ["#8e8a80", "#bdb8ac", "#e2ded4"] },
	# le Chili : les plantations de pins et d'eucalyptus sur les collines, la terre brune
	"chili": { sol = [Color("#5f7440"), Color("#7f9452")], plaques = 0.0, sousBois = Color("#263020"), poudre = 0.0,
		cimes = [["#2a442c", "#3f6340"], ["#53705a", "#82a088"], ["#33502f", "#4f7442"], ["#2a442c", "#3f6340"]],
		feuillu = ["#435c4a", "#5a765e", "#7a9680", "#9ab39e"] },
	# l'Europe centrale : les prés, les forêts de hêtres et d'épicéas, les villages
	"centrale": { sol = [Color("#6a8c48"), Color("#8aac5e")], plaques = 0.0, sousBois = Color("#26361f"), poudre = 0.0,
		cimes = [["#3d6a30", "#609448"], ["#4a7a38", "#74a456"], ["#2a4a30", "#3f6a42"], ["#557f36", "#80aa52"]],
		feuillu = ["#2f5a28", "#447a34", "#62994a", "#82b660"] },
	# le Japon : la forêt serrée de cèdres et de cyprès, quelques feuillus, la mousse
	"japon": { sol = [Color("#3f5a34"), Color("#57744a")], plaques = 0.0, sousBois = Color("#1d2a1b"), poudre = 0.0,
		cimes = [["#1d3a26", "#2d5434"], ["#24442a", "#3a6340"], ["#3c6a30", "#5f9248"], ["#1d3a26", "#2d5434"], ["#5f8a3c", "#8ab35a"]],
		feuillu = ["#2f5a2a", "#427a36", "#5f964a", "#7eb262"] },
	# la Corse : le maquis, le granit rose, les murets, des chênes verts
	"corse": { sol = [Color("#6f7448"), Color("#8d9060")], plaques = 0.0, sousBois = Color("#2c3622"), poudre = 0.0,
		cimes = [["#33452a", "#52683a"]], touffes = [240, "#3c4a2a", "#52633a", 2.0, 5.0],
		feuillu = ["#2c4426", "#3c5a30", "#52723f", "#688a4e"], buisson = ["#34482a", "#4a6236", "#647c48"],
		pierre = ["#7a6c66", "#a8968c", "#cdbcb0"] },
	# le Mexique : les hauts plateaux secs, l'ocre, les cactus, les agaves, des chênes rabougris
	"mexique": { sol = [Color("#9a8a5a"), Color("#b8a472")], plaques = 0.0, sousBois = Color("#4a4030"), poudre = 0.0,
		cimes = [["#4a5a30", "#7a8c50"]], touffes = [90, "#6a6a3a", "#82824a", 1.6, 3.8],
		feuillu = ["#4a5a30", "#5f7240", "#7a8c50", "#93a460"], buisson = ["#5a5f32", "#727a40", "#8c9554"],
		pierre = ["#5e5248", "#857868", "#a89a88"] },
	# Sumatra : la jungle serrée, les palmiers, la latérite rouge
	"jungle": { sol = [Color("#3e6a34"), Color("#578a44")], plaques = 0.0, sousBois = Color("#1c2e18"), poudre = 0.0,
		cimes = [["#2a5a2a", "#4a8a3a"], ["#336a2e", "#5a9a42"], ["#244a24", "#3c7034"], ["#4a7a2a", "#7ab040"]],
		feuillu = ["#24552a", "#357436", "#4e9446", "#6cb25a"], buisson = ["#2a5a28", "#3c7a34", "#5a9a48"] },
	# la Croatie : les collines vertes, les chênes, le calcaire, les murets
	"croatie": { sol = [Color("#5e7a44"), Color("#7d9a58")], plaques = 0.0, sousBois = Color("#26341f"), poudre = 0.0,
		cimes = [["#3f6a32", "#64924a"], ["#4c7a38", "#78a554"], ["#35582c", "#557a40"], ["#5a7d3a", "#86ad5a"], ["#2a4a30", "#3f6a42"]],
		feuillu = ["#355e2a", "#4a7a36", "#68994a", "#88b462"], buisson = ["#3a5a2c", "#4f7238", "#6a8c4c"],
		pierre = ["#8a8780", "#b1ada3", "#d2cec4"] },
}
const NEIGE_SOL := Color("#eef2f5")
# LES ZONES (Piste.zones ; Bruno : « il ne faut pas que toutes les spéciales soient en forêts. Certaines (Pologne)
# doivent avoir des zones avec des champs (de fleurs notamment). D'autre des ravins (Grèce) etc ») :
#   - un champ, en parcelles (PARCELLE mètres, un chemin d'herbe entre elles), chacune sa culture (celles du
#     décor, CHAMPS), en rangs parallèles à la route ; la forêt reste au fond ;
#   - un ravin : la lèvre de pierre, la pente dans l'ombre, puis la vallée tout en bas (les cimes, petites,
#     dans la brume) ;
#   - un lac : la rive, l'eau (plus claire au bord), la rive d'en face sous la forêt.
const CHAMP_TUILE := 8.0         # mètres couverts par la texture d'une culture
const CULTURE_PX := 128
const PARCELLE := [55.0, 150.0]  # la longueur d'une parcelle (m)…
const CHEMIN := 1.6              # … et le chemin d'herbe entre deux
const CHAMPS := {
	"plaine": ["colza", "ble", "coquelicots", "bleuets", "tournesol", "labour", "prairie"],
	"centrale": ["colza", "ble", "prairie", "labour", "coquelicots"],
	"pinede": ["ble", "prairie", "labour", "bleuets"],
	"finlande": ["lupins", "ble", "prairie"],
	"croatie": ["vigne", "prairie", "lavande", "ble"],
	"eucalyptus": ["vigne", "prairie", "ble"],
	"chili": ["vigne", "ble", "labour"],
	"jungle": ["the"],
}
const LEVRE := 1.4               # la lèvre de pierre d'un ravin (m)…
const PENTE := 8.0               # … la pente dans l'ombre…
const VALLEE_TUILE := 15.0       # … et la vallée : les cimes, plus petites qu'à côté de la route (CANOPEE_TUILE)
const VALLEE := Color(0.66, 0.74, 0.84)  # … teintées de brume
const RIVE := 2.4                # la rive d'un lac (m)
const EAU_TUILE := 14.0
const EAU := Color("#3b6a86")
const SABLE := Color("#cbb98a")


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
	if d.has("touffes"):
		# (en plus fin : des touffes de quelques pixels seraient des carrés)
		img.resize(512, 512, Image.INTERPOLATE_BILINEAR)
		_touffes(img, d.touffes, d.sol[0])
	_ajoute(sol.commit(), ImageTexture.create_from_image(img))
	if piste.foret.is_empty(): return
	if not piste.zones.is_empty(): _zones(piste, d)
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


## Des touffes semées sur le sol (le maquis, la savane) : [combien, sombre, clair, rayon min, max en pixels
## d'une texture de 256]
## — chacune son ombre, son cœur sombre et sa lumière en haut à gauche.
static func _touffes(img: Image, t: Array, sol: Color) -> void:
	var h := RandomNumberGenerator.new()
	h.seed = 29
	var T := float(img.get_width())
	var e := T / 256.0
	var ombre := sol.darkened(0.3)
	var pts := []
	for k in int(t[0]): pts.append([Vector2(h.randf() * T, h.randf() * T), (t[3] + (t[4] - t[3]) * h.randf()) * e])
	for m in pts: _disque(img, m[0] + Vector2(0.4, 0.5) * m[1], m[1], ombre)
	for m in pts:
		_disque(img, m[0], m[1], Color(t[1]))
		_disque(img, m[0] - Vector2(0.3, 0.35) * m[1], m[1] * 0.55, Color(t[2]))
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


## Les zones de la spéciale (Piste.zones) : les champs, les ravins, les lacs — chaque couche dans sa maille,
## dessinées dans l'ordre (la vallée, puis la pente, la lèvre ; l'eau, puis le haut-fond et les rives ; les champs).
func _zones(piste: Piste, d: Dictionary) -> void:
	var couches := {}             # nom → [SurfaceTool, sommets, texture]
	var ordre := ["vallee", "pente", "levre", "eau", "hautFond", "rive"]
	var pierre := Color((d.get("pierre", ["#6e6a62", "#8e8a80", "#b8b2a6"]) as Array)[1])
	var cultures: Array = CHAMPS.get(piste.decor, ["prairie", "ble"])
	for z in piste.zones:
		var a := int(z[0])
		var b := mini(int(z[1]), piste.n - 1)
		var cote := float(z[2])
		var d1 := float(z[5])
		var bord := func(i: int) -> float: return Piste.zoneBord(z, float(i))
		match String(z[3]):
			"ravin":
				var levre := Color(pierre.lightened(0.08))
				var ombre := Color("#1c201a")
				_bande(couches, "levre", piste, a, b, cote, bord, func(i): return bord.call(i) + LEVRE, levre, levre.darkened(0.25), 0.0)
				_bande(couches, "pente", piste, a, b, cote, func(i): return bord.call(i) + LEVRE, func(i): return minf(d1, bord.call(i) + LEVRE + PENTE),
					pierre.darkened(0.45), ombre, 0.0)
				_bande(couches, "vallee", piste, a, b, cote, func(i): return bord.call(i) + LEVRE + PENTE - 0.5, func(i): return maxf(d1, bord.call(i) + LEVRE + PENTE),
					VALLEE.darkened(0.4), VALLEE, -VALLEE_TUILE)
			"lac":
				var eau := func(i): return minf(d1, bord.call(i) + RIVE)
				_bande(couches, "rive", piste, a, b, cote, bord, eau, SABLE.darkened(0.08), SABLE, 0.0)
				_bande(couches, "eau", piste, a, b, cote, eau, func(i): return maxf(d1, eau.call(i)), Color.WHITE, Color.WHITE, -EAU_TUILE)
				_bande(couches, "hautFond", piste, a, b, cote, eau, func(i): return minf(maxf(d1, eau.call(i)), eau.call(i) + 6.0),
					Color("#8fbfb0", 0.55), Color("#8fbfb0", 0.0), 0.0)
				_bande(couches, "rive", piste, a, b, cote, func(i): return maxf(d1, eau.call(i)), func(i): return maxf(d1, eau.call(i)) + 3.0, SABLE, SABLE.darkened(0.2), 0.0)
			_:
				# les parcelles : chacune sa culture, tirée de la graine de la zone
				var h := RandomNumberGenerator.new()
				h.seed = int(z[6])
				var i0 := a
				var avant := ""
				while i0 < b - 10:
					var i1 := mini(b, i0 + int(PARCELLE[0] + h.randf() * (PARCELLE[1] - PARCELLE[0])))
					if b - i1 < PARCELLE[0] * 0.5: i1 = b
					var c: String = cultures[h.randi() % cultures.size()]
					if c == avant and cultures.size() > 1: c = cultures[(cultures.find(c) + 1) % cultures.size()]
					avant = c
					var fond := func(i: int) -> float: return minf(d1, piste.foret["G_" + ("L" if cote > 0 else "R")][i] - 0.5)
					_bande(couches, "champ:" + c, piste, i0, i1, cote, bord, fond, Color.WHITE, Color.WHITE, CHAMP_TUILE)
					i0 = i1 + int(CHEMIN + 0.5)
	for nom in couches.keys():
		if not nom in ordre: ordre.append(nom)
	for nom in ordre:
		if not couches.has(nom): continue
		var tex: Texture2D = null
		if nom == "vallee": tex = ImageTexture.create_from_image(_canopee(d))
		elif nom == "eau": tex = ImageTexture.create_from_image(_eau())
		elif nom.begins_with("champ:"): tex = ImageTexture.create_from_image(_culture(nom.substr(6)))
		_ajoute((couches[nom][0] as SurfaceTool).commit(), tex)


## Une bande le long de la route, de ce côté (1 : la gauche), de i0 à i1 : de a(i) à b(i) mètres du centre, de la
## couleur ca (près) à cb (loin) ; texturée en tuiles de `tuile` mètres (u le long de la route, v en travers : des
## rangs parallèles à la route), calée sur le monde (-tuile : rien d'étiré à l'extérieur d'une épingle), ou pas (0).
func _bande(couches: Dictionary, nom: String, piste: Piste, i0: int, i1: int, cote: float, a: Callable, b: Callable, ca: Color, cb: Color, tuile: float) -> void:
	if not couches.has(nom):
		var st0 := SurfaceTool.new()
		st0.begin(Mesh.PRIMITIVE_TRIANGLES)
		couches[nom] = [st0, 0]
	var st: SurfaceTool = couches[nom][0]
	var nb: int = couches[nom][1]
	var pas := 2
	var i := i0
	var prec := -1
	while true:
		var da: float = a.call(i)
		var db: float = b.call(i)
		var P := Vector2(piste.xs[i], piste.ys[i])
		var N := Vector2(piste.nx[i], piste.ny[i]) * cote
		for k in 2:
			var dd := da if k == 0 else db
			var q := P + N * dd
			st.set_color(ca if k == 0 else cb)
			st.set_uv(Vector2(i, dd) / tuile if tuile > 0 else (q / -tuile if tuile < 0 else Vector2.ZERO))
			st.add_vertex(Vector3(q.x, q.y, 0))
		if prec >= 0 and db > da + 0.05:
			for k in [0, 1, 2, 1, 3, 2]: st.add_index(nb - 2 + k)
		prec = i
		nb += 2
		if i >= i1: break
		i = mini(i1, i + pas)
	couches[nom][1] = nb


## L'eau d'un lac vue d'en haut : le bleu, des rides claires parallèles à la rive, quelques reflets.
static func _eau() -> Image:
	var T := CULTURE_PX
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	img.fill(EAU)
	var h := RandomNumberGenerator.new()
	h.seed = 53
	for k in 140:
		var x := h.randi() % T
		var y := h.randi() % T
		var l := 6 + h.randi() % 18
		var c := EAU.lightened(0.1 + 0.12 * h.randf())
		for j in l: img.set_pixel((x + j) % T, y, c)
	for k in 30: img.set_pixel(h.randi() % T, h.randi() % T, Color("#d6ebf2"))
	img.generate_mipmaps()
	return img


## Une culture vue d'en haut, en rangs le long de la route (x : le long ; y : en travers), sur une texture qui se
## raccorde à elle-même : le colza, le blé, les coquelicots, les bleuets, la lavande, les tournesols, la terre
## labourée, la prairie fleurie, la vigne, le thé, les lupins.
static func _culture(nom: String) -> Image:
	var T := CULTURE_PX
	var px := T / CHAMP_TUILE            # pixels par mètre
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	var h := RandomNumberGenerator.new()
	h.seed = hash(nom)
	var fond := func(c0: String, c1: String, part: float) -> void:
		var a := Color(c0)
		var b := Color(c1)
		for y in T:
			for x in T: img.set_pixel(x, y, a.lerp(b, h.randf() * part))
	var rangs := func(pasM: float, epaisM: float, col: String) -> void:
		var e := maxi(1, int(epaisM * px))
		var p := pasM * px
		var y := 0.0
		while y < T:
			for dy in e: img.fill_rect(Rect2i(0, (int(y) + dy) % T, T, 1), Color(col))
			y += p
	var points := func(nb: int, cols: Array, r0: float, r1: float) -> void:
		for k in nb: _disque(img, Vector2(h.randf() * T, h.randf() * T), r0 + (r1 - r0) * h.randf(), Color(cols[h.randi() % cols.size()]))
	# des touffes alignées sur des rangs (la lavande, la vigne, le thé, les tournesols)
	var touffes := func(pasM: float, r: float, ecartM: float, base: String, clair: String) -> void:
		var y := pasM * px * 0.5
		while y < T:
			var x := h.randf() * ecartM * px
			while x < T + ecartM * px:
				var c := Vector2(x, y + (h.randf() - 0.5) * 1.2)
				_disque(img, c + Vector2(0.3, 0.6) * r, r, Color(base).darkened(0.35))
				_disque(img, c, r, Color(base))
				_disque(img, c - Vector2(0.3, 0.35) * r, r * 0.5, Color(clair))
				x += ecartM * px * (0.8 + 0.4 * h.randf())
			y += pasM * px
	match nom:
		"colza":
			fond.call("#d9b521", "#f2d84a", 1.0)
			rangs.call(0.9, 0.12, "#c4a21c")
			points.call(60, ["#9aa83a", "#f7e468"], 0.8, 1.6)
		"ble":
			fond.call("#cfa752", "#e3c278", 1.0)
			rangs.call(0.45, 0.1, "#b48d42")
			points.call(40, ["#e8d08a"], 0.6, 1.2)
		"coquelicots":
			fond.call("#8f9e46", "#b3b25a", 1.0)
			points.call(380, ["#d8261c", "#e43a26", "#c81e18"], 0.8, 1.7)
			points.call(60, ["#2a2018"], 0.4, 0.6)
		"bleuets":
			fond.call("#c3aa5c", "#d8c27a", 1.0)
			rangs.call(0.45, 0.08, "#ad9448")
			points.call(260, ["#3d6ad8", "#5a84e8", "#2f55b8"], 0.7, 1.4)
		"lavande":
			fond.call("#857055", "#9a8466", 1.0)
			touffes.call(1.2, 0.42 * px, 0.55, "#7f5fba", "#a98ad8")
		"tournesol":
			fond.call("#4f6e2a", "#6a8a38", 1.0)
			touffes.call(0.9, 0.3 * px, 0.6, "#f0c018", "#f8dc5a")
		"labour":
			fond.call("#6a4c32", "#7c5a3c", 1.0)
			rangs.call(0.35, 0.12, "#4f3624")
			rangs.call(0.35, 0.05, "#8a6646")
		"prairie":
			fond.call("#5f8f40", "#7aa852", 1.0)
			points.call(420, ["#f4f2ea", "#f2d23a", "#e87aa8", "#9a6ad0", "#d8402c", "#f4f2ea"], 0.6, 1.3)
		"vigne":
			fond.call("#9a7a52", "#ae8e62", 1.0)
			touffes.call(1.6, 0.4 * px, 0.45, "#4f7a2c", "#76a444")
		"the":
			fond.call("#2b4420", "#33502a", 1.0)
			touffes.call(1.0, 0.45 * px, 0.4, "#4f9a3a", "#76c058")
		"lupins":
			fond.call("#4f7a3a", "#689448", 1.0)
			points.call(320, ["#8a5ac8", "#a46ad8", "#d87ab8", "#f0eef4", "#6a48b0"], 0.7, 1.5)
		_:
			fond.call("#5f8f40", "#7aa852", 1.0)
	img.generate_mipmaps()
	return img
