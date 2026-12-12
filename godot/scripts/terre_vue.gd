## GRIP RALLYE : la route de la spéciale, posée par-dessus le sol (Decor, ForetVue), sous les voitures et
## ce qui passe au-dessus d'elles.
##
## Le long de la piste, du bord droit (lat < 0) au bord gauche (lat > 0) :
##   - les dégagements du circuit (bitume peint, bacs à gravier : asphaltW, bacW) deviennent de l'herbe ;
##   - les bas-côtés, qui débordent de la route et s'effacent vers l'extérieur : du gravier sur la terre et
##     l'asphalte, des congères sur la neige et la glace (une ombre bleue au pied) ;
##   - la route, d'une texture de bruit calée sur le monde (TUILE mètres), celle de sa surface (Piste.sol :
##     la terre, l'asphalte, la neige, la glace). D'une surface à l'autre, elles se fondent (Piste.poids) :
##     chacune est posée par-dessus les précédentes, dans l'ordre de Rallye.SOLS, avec l'opacité qui donne
##     le bon mélange ;
##   - deux ornières, de part et d'autre de la trajectoire idéale (lines.racing), de la couleur du sol ;
##   - sur l'asphalte, les lignes blanches : les rives, la ligne du milieu en tirets (pâlies sous la glace).
## Puis les lignes et les panneaux du rallye (Panneaux) et les notes peintes au sol (Marquages).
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
# CHAQUE SURFACE : sa texture (sombre, clair, la part de cailloux semés et leur couleur), la couleur de ses
# ornières, de ses bas-côtés, jusqu'où ils débordent (m), et l'ombre au pied des congères
const ASPECT := {
	Rallye.TERRE: { sombre = TERRE_SOMBRE, clair = TERRE_CLAIRE, cailloux = 0.012, caillou = Color("#ccb693"), orniere = ORNIERE, bord = GRAVIER, large = BORD, ombre = 0.0 },
	Rallye.ASPHALTE: { sombre = Color("#45474b"), clair = Color("#5e6064"), cailloux = 0.035, caillou = Color("#8d8f93"), orniere = Color(0.06, 0.06, 0.07, 0.20), bord = Color("#a39d90"), large = 1.3, ombre = 0.0 },
	Rallye.NEIGE: { sombre = Color("#c9d3dc"), clair = Color("#f4f7f9"), cailloux = 0.004, caillou = Color("#9aa7b3"), orniere = Color(0.52, 0.58, 0.67, 0.50), bord = Color("#fbfcfd"), large = 2.8, ombre = 0.42 },
	Rallye.GLACE: { sombre = Color("#7d93a3"), clair = Color("#cfe0ea"), cailloux = 0.02, caillou = Color("#ffffff"), orniere = Color(0.30, 0.40, 0.50, 0.38), bord = Color("#f2f6f9"), large = 2.2, ombre = 0.32 },
}
# LA TERRE DE CHAQUE PAYS (Piste.decor) : à la place de celle d'ASPECT, sa texture, ses bas-côtés, ses ornières,
# et la poussière qu'elle soulève, la trace qu'elle garde (Effets)
const TERRES := {
	"savane": { sombre = Color("#8a4a2a"), clair = Color("#b5683c"), caillou = Color("#c98a5c"), bord = Color("#b07a52"), orniere = Color(0.36, 0.16, 0.08, 0.30), poussiere = Color8(217, 160, 118), trace = Color("#5a2e18") },
	"jungle": { sombre = Color("#8e4528"), clair = Color("#b9603a"), caillou = Color("#cf8a62"), bord = Color("#a8603e"), orniere = Color(0.36, 0.14, 0.07, 0.32), poussiere = Color8(212, 150, 116), trace = Color("#5a2614") },
	"grece": { sombre = Color("#a89f8c"), clair = Color("#d6cfbd"), caillou = Color("#efebe2"), bord = Color("#dcd5c6"), orniere = Color(0.40, 0.36, 0.30, 0.26), poussiere = Color8(236, 230, 216), trace = Color("#7a7262") },
	"maquis": { sombre = Color("#a8875e"), clair = Color("#d2b68a"), caillou = Color("#e6d8bc"), bord = Color("#d8c39c"), poussiere = Color8(234, 220, 192), trace = Color("#6a5236") },
	"pinede": { sombre = Color("#a88b62"), clair = Color("#d4b98e"), caillou = Color("#e6d6b8"), bord = Color("#d6c29e"), poussiere = Color8(234, 223, 198), trace = Color("#6a5638") },
	"plaine": { sombre = Color("#9a7d58"), clair = Color("#c8aa7e"), caillou = Color("#ddc9a6"), bord = Color("#cdb48c"), poussiere = Color8(230, 214, 184), trace = Color("#5e4a32") },
	"mexique": { sombre = Color("#9a6a3c"), clair = Color("#c69256"), caillou = Color("#ddb98a"), bord = Color("#c8a070"), poussiere = Color8(226, 196, 154), trace = Color("#5e3e20") },
	"finlande": { sombre = Color("#7d705e"), clair = Color("#a99a82"), caillou = Color("#c4b8a4"), bord = Color("#b3a690"), poussiere = Color8(220, 210, 192), trace = Color("#4a4236") },
	"norvege": { sombre = Color("#6e665a"), clair = Color("#9a907f"), caillou = Color("#b8b0a2"), bord = Color("#a49c8e"), poussiere = Color8(214, 208, 196), trace = Color("#433e36") },
	"chili": { sombre = Color("#6a4632"), clair = Color("#94654a"), caillou = Color("#b38a6e"), bord = Color("#9a7058"), orniere = Color(0.26, 0.15, 0.09, 0.32), poussiere = Color8(201, 165, 138), trace = Color("#3a2214") },
	"eucalyptus": { sombre = Color("#86674a"), clair = Color("#b5906a"), caillou = Color("#cdb898"), bord = Color("#bfa47e"), poussiere = Color8(220, 199, 166), trace = Color("#4e3826") },
}
const OMBRE_CONGERE := Color(0.36, 0.45, 0.62)
const LIGNE := Color(0.95, 0.95, 0.93, 0.85)  # la peinture des lignes de l'asphalte
const RIVE := 0.32                     # la rive, à tant du bord de la route (m)…
const RIVE_L := 0.14                   # … de tant de large
const TIRET := [3.0, 10.0]             # la ligne du milieu : tant de trait, tant de vide (m)
var piste: Piste
var notes: Marquages                   # les notes peintes (passe : celles qu'on a passées s'effacent)


func _init(laPiste: Piste) -> void:
	piste = laPiste
	light_mask = 1 | Decor.LUMIERE_SOL
	var bords := func(i: int, dedans: float, dehors: float) -> Array:
		return [Vector2(piste.xs[i] + piste.nx[i] * dehors, piste.ys[i] + piste.ny[i] * dehors),
			Vector2(piste.xs[i] + piste.nx[i] * dedans, piste.ys[i] + piste.ny[i] * dedans)]
	var n := piste.n
	# une spéciale (Piste.ouverte) ne se referme pas : pas de bande du dernier point au premier
	var nq := n - 1 if piste.ouverte else n
	# les surfaces présentes, et leur poids en chaque point (la terre partout, sans surfaces)
	var poids := {}
	if piste.poids.is_empty():
		var un := PackedFloat64Array()
		un.resize(n); un.fill(1.0)
		poids[Rallye.TERRE] = un
	else: poids = piste.poids
	var aspects := {}
	for code in Rallye.SOLS: aspects[code] = aspect(code, piste.decor)
	var melange := func(i: int, cle: String) -> Variant:
		var r: Variant = null
		for code in poids:
			var w: float = poids[code][i]
			if w <= 0.0: continue
			var v: Variant = aspects[code][cle]
			r = v * w if r == null else r + v * w
		return r
	# les dégagements du circuit (bitume peint, bacs à gravier) deviennent de l'herbe, en fondu sur le
	# dernier mètre (les protections, au-delà, restent visibles)
	var herbe := SurfaceTool.new()
	herbe.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vh := 0
	var degage := false
	for cote in [1.0, -1.0]:
		var c := "L" if cote > 0 else "R"
		var aw: PackedFloat64Array = piste.asphaltW.get(c, PackedFloat64Array())
		var bw: PackedFloat64Array = piste.bacW.get(c, PackedFloat64Array())
		for i in nq + 1:
			var k := i % n
			var route: float = (piste.hwL[k] if cote > 0 else piste.hwR[k]) + piste.kerb[k]
			var large := maxf(aw[k] if aw.size() == n else 0.0, bw[k] if bw.size() == n else 0.0)
			if large > 0: degage = true
			var plein := maxf(0.0, large - FONDU)
			var pts: Array = [route, route + plein, route + large]
			for j in 3:
				var q := Vector2(piste.xs[k] + piste.nx[k] * cote * pts[j], piste.ys[k] + piste.ny[k] * cote * pts[j])
				herbe.set_color(Color(1, 1, 1, 0.0 if j == 2 else 1.0)); herbe.set_uv(q / TUILE); herbe.add_vertex(_v3(q))
		for i in nq:
			var a := vh + i * 3
			for q in [a, a + 1, a + 3, a + 1, a + 4, a + 3, a + 1, a + 2, a + 4, a + 2, a + 5, a + 4]: herbe.add_index(q)
		vh += (nq + 1) * 3
	if degage: _ajoute(herbe.commit(), ImageTexture.create_from_image(_texture(HERBE_SOMBRE, HERBE_CLAIRE, 0.0)))
	# les bas-côtés : de chaque côté, du bord de la route (opaque) jusqu'à leur largeur (transparent)
	var gravier := SurfaceTool.new()
	gravier.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cote in [1.0, -1.0]:
		for i in nq + 1:
			var k := i % n
			var route: float = (piste.hwL[k] if cote > 0 else piste.hwR[k]) + piste.kerb[k]
			var col: Color = melange.call(k, "bord")
			var large: float = melange.call(k, "large")
			var b: Array = bords.call(k, cote * route, cote * (route + large))
			gravier.set_color(Color(col, 0.0)); gravier.set_uv(Vector2(0, 0)); gravier.add_vertex(_v3(b[0]))
			gravier.set_color(Color(col, 0.85 if large < 2 else 0.97)); gravier.set_uv(Vector2(0, 0)); gravier.add_vertex(_v3(b[1]))
		var o: int = 0 if cote > 0 else (nq + 1) * 2
		for i in nq:
			var a := o + i * 2
			for q in [a, a + 1, a + 2, a + 1, a + 3, a + 2]: gravier.add_index(q)
	_ajoute(gravier.commit(), null)
	# la route : chaque surface présente, par-dessus les précédentes, avec l'opacité qui donne le mélange
	# (sous la surface X, celles d'avant ont ensemble le poids S ; X à w/(S + w) par-dessus les donne justes)
	var avant := PackedFloat64Array()
	avant.resize(n)
	for code in Rallye.SOLS:
		if not poids.has(code): continue
		var w: PackedFloat64Array = poids[code]
		var a: Dictionary = aspects[code]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var alpha := func(i: int) -> float:
			return 0.0 if w[i] <= 1e-4 else w[i] / (avant[i] + w[i])
		var nv := 0
		for i in nq:
			var j := (i + 1) % n
			var a0: float = alpha.call(i)
			var a1: float = alpha.call(j)
			if a0 <= 0.001 and a1 <= 0.001: continue
			for q in [[i, a0], [j, a1]]:
				var k: int = q[0]
				var b: Array = bords.call(k, -(piste.hwR[k] + piste.kerb[k]), piste.hwL[k] + piste.kerb[k])
				# la texture calée sur le monde, pas sur la piste : à l'intérieur d'une épingle, où la bande se
				# replie sur elle-même, les triangles qui se recouvrent montrent le même sol (sans rayons)
				for pt in b:
					st.set_color(Color(1, 1, 1, q[1])); st.set_uv(pt / TUILE); st.add_vertex(_v3(pt))
			for q in [nv, nv + 1, nv + 2, nv + 1, nv + 3, nv + 2]: st.add_index(q)
			nv += 4
		for i in n: avant[i] += w[i]
		if nv: _ajoute(st.commit(), ImageTexture.create_from_image(_texture(a.sombre, a.clair, a.cailloux, a.caillou, 11 + code * 7)))
	# au pied des congères (la neige, la glace), une ombre bleue sur le bord de la route
	var ombre := SurfaceTool.new()
	ombre.begin(Mesh.PRIMITIVE_TRIANGLES)
	var no := 0
	for cote in [1.0, -1.0]:
		for i in nq:
			var j := (i + 1) % n
			var f0: float = melange.call(i, "ombre")
			var f1: float = melange.call(j, "ombre")
			if f0 <= 0.01 and f1 <= 0.01: continue
			for q in [[i, f0], [j, f1]]:
				var k: int = q[0]
				var route: float = (piste.hwL[k] if cote > 0 else piste.hwR[k]) + piste.kerb[k]
				var b: Array = bords.call(k, cote * (route - 0.55), cote * (route + 0.25))
				ombre.set_color(Color(OMBRE_CONGERE, 0.0)); ombre.set_uv(Vector2.ZERO); ombre.add_vertex(_v3(b[1]))
				ombre.set_color(Color(OMBRE_CONGERE, q[1])); ombre.set_uv(Vector2.ZERO); ombre.add_vertex(_v3(b[0]))
			for q in [no, no + 1, no + 2, no + 1, no + 3, no + 2]: ombre.add_index(q)
			no += 4
	if no: _ajoute(ombre.commit(), null)
	# les ornières, de part et d'autre de la trajectoire, de la couleur du sol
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
				var col: Color = melange.call(k, "orniere")
				for p in b:
					ornieres.set_color(col); ornieres.set_uv(Vector2.ZERO); ornieres.add_vertex(_v3(p))
			var o := m
			for i in nq:
				var a := o + i * 2
				for q in [a, a + 1, a + 2, a + 1, a + 3, a + 2]: ornieres.add_index(q)
			m += (nq + 1) * 2
		_ajoute(ornieres.commit(), null)
	# sur l'asphalte, les lignes blanches : les deux rives, et la ligne du milieu en tirets ; sous la glace
	# (une route de montagne verglacée), elles restent pâles
	if poids.has(Rallye.ASPHALTE):
		var wa: PackedFloat64Array = poids[Rallye.ASPHALTE]
		var wg: PackedFloat64Array = poids.get(Rallye.GLACE, PackedFloat64Array())
		var peint := SurfaceTool.new()
		peint.begin(Mesh.PRIMITIVE_TRIANGLES)
		var np := 0
		var force := func(k: int) -> float:
			return clampf(wa[k] + (0.3 * wg[k] if wg.size() == n else 0.0), 0, 1)
		for sorte in ["L", "R", "M"]:
			for i in nq:
				var j := (i + 1) % n
				var f0: float = force.call(i)
				var f1: float = force.call(j)
				if f0 <= 0.01 and f1 <= 0.01: continue
				if sorte == "M" and fmod(i * piste.ds, TIRET[0] + TIRET[1]) >= TIRET[0]: continue
				for q in [[i, f0], [j, f1]]:
					var k: int = q[0]
					var c: float = (piste.hwL[k] - RIVE) if sorte == "L" else (-(piste.hwR[k] - RIVE) if sorte == "R" else (piste.hwL[k] - piste.hwR[k]) / 2)
					var b: Array = bords.call(k, c - RIVE_L / 2, c + RIVE_L / 2)
					for pt in b:
						peint.set_color(Color(LIGNE, LIGNE.a * q[1])); peint.set_uv(Vector2.ZERO); peint.add_vertex(_v3(pt))
				for q in [np, np + 1, np + 2, np + 1, np + 3, np + 2]: peint.add_index(q)
				np += 4
		if np: _ajoute(peint.commit(), null)
	# un circuit (l'ancien rallye) : sa ligne de départ, en damier ; une spéciale : les lignes et les
	# panneaux du rallye (Panneaux)
	if piste.ouverte:
		var pan := Panneaux.new()
		pan.light_mask = light_mask
		pan.prepare(piste)
		add_child(pan)
	else: _damier()
	# les notes peintes sur la route, comme les marquages des circuits (js/render.js, _drawBoards)
	notes = Marquages.new()
	notes.light_mask = light_mask
	notes.prepare(piste)
	add_child(notes)


## La ligne de départ d'un circuit : un damier de deux rangées sur toute la largeur.
func _damier() -> void:
	var depart := SurfaceTool.new()
	depart.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := 0
	var i0 := piste.idx(0.0)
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
## L'aspect d'une surface (ASPECT), la terre à la couleur du pays (TERRES).
static func aspect(code: int, decor: String) -> Dictionary:
	if code == Rallye.TERRE and TERRES.has(decor): return (ASPECT[code] as Dictionary).merged(TERRES[decor], true)
	return ASPECT[code]


static func _texture(sombre: Color, clair: Color, cailloux: float, caillou := GRAVIER.lightened(0.15), graine := 11) -> Image:
	var large := FastNoiseLite.new()
	large.seed = graine; large.frequency = 0.012; large.fractal_octaves = 3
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
			if h.randf() < cailloux: c = c.lerp(caillou, 0.7)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return img


## LE DÉPART ET L'ARRIVÉE D'UNE SPÉCIALE, COMME EN RALLYE (Bruno : « Au niveau de zones de départs et
## d'arrivée : ce n'est pas cohérent avec un rally ») — plus de damier de circuit :
##   - le départ : une ligne blanche en travers, les panneaux rouges au drapeau de part et d'autre, et la
##     tente du départ (le chronométreur, son horloge) sur le bas-côté ;
##   - l'arrivée lancée : le panneau jaune au damier 100 m avant (attention, l'arrivée), puis les panneaux
##     rouges au damier sur la ligne ; on la passe à fond ;
##   - le STOP, où l'on s'arrête pour pointer : le panneau jaune STOP, puis le rouge, sa tente ;
##   - les intermédiaires (Bruno : « Sur le circuit il faut voir les trait sur les différentes sections ») :
##     un trait blanc en tirets en travers de la route, et de part et d'autre un panneau bleu à son numéro.
## Les panneaux sont vus d'en haut, en travers de la route, jamais la tête en bas à l'écran (lisible) ; où ils
## sont : Rallye.signalisation (les arbres et les rochers les laissent libres, ObjetsRallye).
class Panneaux extends Node2D:
	const ROUGE := Color("#d42a22")
	const JAUNE := Color("#f5c518")
	const BLEU := Color("#1f5fbf")
	const BRUN := Color("#7a4a26")         # le panneau d'un col, comme ceux des routes de montagne
	const BLANC := Color("#f7f5ef")
	const NOIR := Color("#151515")
	const OMBRE := Color(0, 0, 0, 0.28)
	const NET := 48.0

	## Chaque ligne, chaque tente, chaque panneau : son propre petit Morceau, que Godot ne dessine que
	## quand il est à l'écran (un seul calque pour toute la spéciale se redessinait en entier à chaque image).
	func prepare(T: Piste) -> void:
		var sig := Rallye.signalisation(T)
		for l in sig.lignes: Morceau.ajoute(self, Vector2.ZERO, 0.0, _ligne.bind(l))
		for te in sig.tentes: Morceau.ajoute(self, te.pos, te.cap + PI / 2, _tente.bind(te))
		for m in sig.panneaux: Morceau.ajoute(self, m.pos, lisible(m.cap + PI / 2), _panneau.bind(m))

	## Le panneau tourné en travers de la route, mais jamais la tête en bas à l'écran (la caméra ne tourne
	## pas) : « STOP » se lit, quel que soit le sens de la route.
	static func lisible(a: float) -> float:
		a = wrapf(a, -PI, PI)
		if a > PI / 2 + 0.01: a -= PI
		elif a < -PI / 2 - 0.01: a += PI
		return a

	## Une ligne en travers de la route : pleine (le départ, l'arrivée) ou en tirets (un intermédiaire).
	static func _ligne(ci: CanvasItem, l: Dictionary) -> void:
		var a: Vector2 = l.a
		var b: Vector2 = l.b
		var t: Vector2 = l.t * 0.2
		if l.tirets:
			var n := 9
			for k in n:
				if k % 2: continue
				var p := a.lerp(b, float(k) / n)
				var q := a.lerp(b, float(k + 1) / n)
				ci.draw_colored_polygon(PackedVector2Array([p - t, q - t, q + t, p + t]), Color(BLANC, 0.8))
		else:
			ci.draw_colored_polygon(PackedVector2Array([a - t * 1.6, b - t * 1.6, b + t * 1.6, a + t * 1.6]), Color(BLANC, 0.92))

	## Une tente (le départ, le STOP) : un toit rayé, son ombre.
	static func _tente(ci: CanvasItem, te: Dictionary) -> void:
		var couleur := ROUGE if int(te.couleur) == 0 else BLEU
		ci.draw_rect(Rect2(-1.6, -1.6, 3.6, 3.6), OMBRE)
		for k in 4:
			ci.draw_rect(Rect2(-2.0 + k * 1.0, -2.0, 1.0, 4.0), couleur if k % 2 == 0 else BLANC)
		ci.draw_rect(Rect2(-2.0, -2.0, 4.0, 4.0), Color(0, 0, 0, 0.35), false, 0.08)
		ci.draw_line(Vector2(-2.0, 0), Vector2(2.0, 0), Color(0, 0, 0, 0.18), 0.1)

	## Un panneau : rouge (le départ, l'arrivée, le STOP), jaune (l'annonce), bleu (un intermédiaire).
	static func _panneau(ci: CanvasItem, m: Dictionary) -> void:
		var w := 3.6 if m.sorte == "col" else 2.3
		var h := 1.7
		var r := Rect2(-w / 2, -h / 2, w, h)
		ci.draw_rect(Rect2(r.position + Vector2(0.25, 0.35), r.size), OMBRE)
		var fond: Color = ROUGE if m.sorte in ["depart", "arrivee", "stop"] else (JAUNE if m.sorte in ["annonce", "stopAnnonce", "saut"] else (BRUN if m.sorte == "col" else BLEU))
		ci.draw_rect(r, BLANC)
		ci.draw_rect(r.grow(-0.12), fond)
		match m.sorte:
			"depart": _drapeau(ci, Vector2.ZERO, false, BLANC)
			"saut": _saut(ci, NOIR)
			"annonce", "arrivee": _drapeau(ci, Vector2.ZERO, true, NOIR if m.sorte == "annonce" else BLANC)
			_:
				# le texte, net au plus près : écrit NET fois plus grand, puis réduit
				var police := Style.racing()
				var encre := NOIR if m.sorte == "stopAnnonce" else BLANC
				var txt: String = m.texte
				var taille := roundi(NET * (1.15 if m.sorte == "inter" else 0.8))
				while police.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > (w - 0.5) * NET and taille > 8: taille -= 2
				var larg := police.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
				ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE / NET)
				ci.draw_string(police, Vector2(-larg / 2, taille * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, encre)
				ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

	## Le dessin du saut, au centre du panneau : la bosse, et la voiture qui s'envole au-dessus.
	static func _saut(ci: CanvasItem, encre: Color) -> void:
		var bosse := PackedVector2Array()
		for k in 13:
			var u := -1.0 + k / 6.0
			bosse.append(Vector2(u * 0.95, 0.55 - 0.42 * exp(-u * u * 4.5)))
		bosse.append(Vector2(0.95, 0.62)); bosse.append(Vector2(-0.95, 0.62))
		ci.draw_colored_polygon(bosse, encre)
		ci.draw_set_transform(Vector2(0.18, -0.28), -0.32, Vector2.ONE)
		ci.draw_rect(Rect2(-0.42, -0.13, 0.84, 0.22), encre)
		ci.draw_rect(Rect2(-0.2, -0.3, 0.38, 0.18), encre)
		ci.draw_circle(Vector2(-0.24, 0.1), 0.1, encre)
		ci.draw_circle(Vector2(0.26, 0.1), 0.1, encre)
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

	## Un drapeau sur sa hampe, au centre du panneau : plein (le départ) ou à damier (l'arrivée).
	static func _drapeau(ci: CanvasItem, c: Vector2, damier: bool, encre: Color) -> void:
		var o := c + Vector2(-0.55, -0.55)
		ci.draw_line(o, o + Vector2(0, 1.15), encre, 0.09)
		var f := Rect2(o + Vector2(0.05, 0), Vector2(1.05, 0.66))
		if not damier:
			ci.draw_rect(f, encre)
			return
		var k := f.size / Vector2(4, 3)
		for x in 4:
			for y in 3:
				ci.draw_rect(Rect2(f.position + Vector2(x, y) * k, k), BLANC if (x + y) % 2 == 0 else NOIR)
		ci.draw_rect(f, encre, false, 0.05)


## Un petit morceau de dessin posé sur la route (un panneau, une note peinte) : Godot ne le dessine que
## quand il est à l'écran. `dessin` reçoit le morceau, et dessine autour de son origine.
class Morceau extends Node2D:
	var dessin: Callable

	static func ajoute(parent: Node2D, pos: Vector2, rot: float, d: Callable) -> Morceau:
		var m := Morceau.new()
		m.position = pos
		m.rotation = rot
		m.dessin = d
		m.light_mask = parent.light_mask
		parent.add_child(m)
		return m

	func _draw() -> void:
		dessin.call(self)


## LES NOTES PEINTES SUR LA TERRE (Bruno : « pour les indications de virage, c'est mieux sur le chemin
## directement, comme avant dans les circuits » ; puis, le panneau du haut enlevé : « rajoute plus de flèches
## sur la route, notamment 100, 50 et juste au moment du virage, et que les flèches disparaissent dès que je
## suis passé dessus ») : pour chaque virage de Rallye.virages, la flèche de sa note au milieu de la route —
## à 100 m de son entrée s'il y a la place depuis le virage d'avant, à 50 aussi, avec le chiffre, et
## AU_VIRAGE mètres avant lui, sans chiffre. La même grammaire que js/render.js : de la peinture claire, usée
## (82 %), étirée dans le sens de la marche, à la mesure de la largeur de la piste. Une note passée s'efface
## (passe : la voiture suivie), sur les EFFACE mètres où on roule dessus ; en reculant, elle revient.
class Marquages extends Node2D:
	const PEINTURE := Color(0.94, 0.925, 0.894, 0.82)
	const FILET := Color(0.05, 0.04, 0.07, 0.55)
	const AU_VIRAGE := 6.0
	const EFFACE := 4.0
	var _ss := PackedFloat64Array()     # où est chaque note (m), dans l'ordre de la route
	var _mm: Array[Node2D] = []         # … et son Morceau
	var _passees := 0                   # les notes [0, _passees) sont derrière la voiture

	## (chaque note : son Morceau, dessiné seulement à l'écran)
	func prepare(piste: Piste) -> void:
		var v: Array = Rallye.virages(piste)
		var notes := []
		for k in v.size():
			var prec: Dictionary = v[(k - 1 + v.size()) % v.size()]
			var place := piste.diff(prec.fin, v[k].debut)
			# le premier virage d'une spéciale : la place depuis le début de la route
			if piste.ouverte and k == 0: place = float(v[k].debut)
			var reculs := []
			if place >= 115: reculs.append(100.0)
			if place >= 62: reculs.append(50.0)
			reculs.append(minf(AU_VIRAGE, maxf(0, place - 8)))
			for recul in reculs:
				var s := piste.wrap_(float(v[k].debut) - recul)
				var i := piste.idx(s)
				var hw := (piste.hwL[i] + piste.hwR[i]) / 2
				var w := hw * 1.25
				var m := { w = w, l = w * 1.7, glyphe = Rallye.glyphe(v[k]), sens = int(v[k].sens), chiffre = int(recul) if recul >= 50 else 0 }
				notes.append([s, Morceau.ajoute(self, piste.pos(s, 0.0), piste.headingAt(s) + PI / 2, _note.bind(m))])
		notes.sort_custom(func(a, b): return a[0] < b[0])
		for n in notes:
			_ss.append(n[0])
			_mm.append(n[1])
		# LES TREMPLINS (Piste.tremplins) : vue d'en haut, la rampe éclairée puis, passé la lèvre, la descente à
		# l'ombre — d'autant plus marquées que la pente (sur celle de la route autour) est forte ; pas de trait
		# blanc, qui se lirait comme une ligne de chrono
		for j in piste.tremplins:
			var o := piste.pos(j, 0.0)
			var base := (piste.altAt(j + 30.0) - piste.altAt(j - 30.0)) / 60.0
			var bandes := []
			var s := j - 22.0
			while s < j + 20.0:
				var rel := (piste.penteAt(s + 0.5) - base)
				# (sur la neige et la glace, déjà claires : une ombre bleutée, plus légère)
				var blanc := piste.solAt(s) in [Rallye.NEIGE, Rallye.GLACE]
				var ombre := Color(0.12, 0.18, 0.32) if blanc else Color(0.02, 0.02, 0.05)
				var c := Color(1.0, 0.98, 0.9, clampf(rel * 5.0, 0.0, 0.5)) if rel > 0 else Color(ombre, clampf(-rel * 5.5, 0.0, 0.58) * (0.55 if blanc else 1.0))
				var i0 := piste.idx(s)
				var i1 := piste.idx(s + 1.0)
				var q := PackedVector2Array([piste.pos(s, piste.hwL[i0]) - o, piste.pos(s + 1.0, piste.hwL[i1]) - o, piste.pos(s + 1.0, -piste.hwR[i1]) - o, piste.pos(s, -piste.hwR[i0]) - o])
				if c.a > 0.02: bandes.append([q, c])
				s += 1.0
			Morceau.ajoute(self, o, 0.0, _tremplin.bind(bandes))

	static func _tremplin(ci: CanvasItem, bandes: Array) -> void:
		for b in bandes: ci.draw_colored_polygon(b[0], b[1])

	## La voiture suivie est à `s` (m) : les notes qu'elle a passées s'effacent, celles où elle roule
	## pâlissent ; quand elle recule (ou repart pour un tour), celles de devant reviennent.
	func passe(s: float) -> void:
		var n := _ss.size()
		while _passees > 0 and _ss[_passees - 1] + EFFACE > s:
			_passees -= 1
			_mm[_passees].visible = true
		while _passees < n and _ss[_passees] + EFFACE <= s:
			_mm[_passees].visible = false
			_passees += 1
		var k := _passees
		while k < n and _ss[k] < s:
			_mm[k].modulate.a = clampf((_ss[k] + EFFACE - s) / EFFACE, 0, 1)
			k += 1
		if k < n: _mm[k].modulate.a = 1.0

	static func _note(ci: CanvasItem, m: Dictionary) -> void:
		var l: float = m.l
		var w: float = m.w
		var chiffre: bool = m.chiffre > 0
		Rallye.dessineFleche(ci, Vector2(0, l * (-0.28 if chiffre else -0.08)), w, l * (0.46 if chiffre else 0.58), m.glyphe, m.sens, PEINTURE, w * 0.12)
		if chiffre:
			# le chiffre, net au plus près : écrit 16 fois plus grand, puis réduit
			var police := Style.racing()
			var taille := roundi(w * 0.42 * 16)
			var txt := str(m.chiffre)
			var larg := police.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
			ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE / 16.0)
			var o := Vector2(-larg / 2, l * 0.14 * 16 + taille * 0.36)
			ci.draw_string_outline(police, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, roundi(taille * 0.17), FILET)
			ci.draw_string(police, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, PEINTURE)
			ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
