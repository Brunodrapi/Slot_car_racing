## LE PODIUM DU CHAMPIONNAT, EN CARTES (la maquette de Bruno) : trois cartes de pilote — la voiture et sa
## livrée, le nom, les points — sous le bandeau « CHAMPIONNAT / CLASSEMENT FINAL » et le drapeau du dernier
## circuit. P1 au centre, plus grande, rouge, avec ses lauriers ; P2 et P3 crème, de part et d'autre. En
## paysage, côte à côte (Resultats) ; debout, P1 en haut et les deux autres dessous (ResultatsTel).
class_name Podium
extends RefCounted

const ROUGE := Color("#c8302a")
const ROUGE_FONCE := Color("#93201b")
const CREME := Color("#f1e6cc")
const NOIR := Color("#202523")
const OR := Color("#e6b422")
const LAURIERS := "res://images/interface/lauriers.webp"   # les lauriers du P1 (l'image de Bruno)
# LES FONDS DES CARTES (les images de Bruno) et, en pixels de chacune, où les couper : la fin du décor du
# haut, le début du bas (juste au-dessus de la bande des points), puis le haut et le bas de cette bande. Le
# haut et le bas gardent leurs proportions ; seul le milieu, crème et uni, s'étire à la hauteur de la carte.
const FONDS := ["res://images/interface/carte-p1.webp", "res://images/interface/carte-p2.webp", "res://images/interface/carte-p3.webp"]
const COUPES := [[262.0, 512.0, 518.0, 682.0], [176.0, 508.0, 515.0, 681.0], [176.0, 508.0, 515.0, 681.0]]
const COIN := 46.0                 # le coin coupé des cartes, en pixels de l'image
const BANDE_DEBOUT := 0.16         # debout, la bande des points au plus à 16 % de la hauteur de la carte
const ROUES := "res://donnees/roues-vignettes.json"   # le bas de la roue arrière de chaque vignette

static var _roues := {}


## Les trois premiers : { nom, pts, moi, tex (la vignette de sa voiture, dans sa livrée) } ; les
## voitures sont celles de la dernière course du championnat. Les images se chargent ici, avant le dessin
## (les lauriers aussi).
static func donnees(classement: Array, course: Course) -> Array:
	Style.tex(LAURIERS)
	for f in FONDS: Style.tex(f)
	var voitures := {}
	if course != null:
		for i in course.cars.size():
			voitures[Championnat.cle(course, i)] = course.cars[i]
	var l := []
	for j in mini(3, classement.size()):
		var e: Dictionary = classement[j].duplicate()
		var c = voitures.get(e.cle)
		e.tex = Tel.vignette(String(c.cls.id), int(c.livree)) if c != null else null
		e.roue = _roue(String(Catalogue.dessin(String(c.cls.id), int(c.livree)).get("vignette", ""))) if c != null else _roue("")
		l.append(e)
	return l


## Le bas de la roue arrière d'une vignette, en fraction de l'image (outils/roues-vignettes.py).
static func _roue(fichier: String) -> Vector2:
	if _roues.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(ROUES)) if FileAccess.file_exists(ROUES) else null
		_roues = j if j is Dictionary else { "": [] }
	var p = _roues.get(fichier)
	return Vector2(float(p[0]), float(p[1])) if p is Array and p.size() == 2 else Vector2(0.88, 0.78)


## Le drapeau du circuit de la dernière course (chargé avant le dessin).
static func drapeau(course: Course) -> Texture2D:
	if course == null: return null
	var info: Dictionary = Paddock.infosCircuits().get(String(course.track.id), {})
	return Style.drapeau(String(info.get("pays", ""))) if info.get("pays") else null


## Le bandeau : « CHAMPIONNAT » en rouge après un damier, « CLASSEMENT FINAL » sur la crème avec le drapeau,
## le logo du jeu à droite.
static func entete(ci: CanvasItem, r: Rect2, dr: Texture2D) -> void:
	var h1 := r.size.y * 0.5
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, h1)), NOIR)
	Style.damier(ci, Rect2(r.position.x + 6, r.position.y, h1 * 1.6, h1), 4, CREME, NOIR, h1 * 0.3)
	# le logo à droite ; « CHAMPIONNAT » dans ce qui reste, plus petit s'il le faut
	var logo := Style.tex(Style.LOGO)
	var lw := minf(r.size.x * 0.22, h1 * 3.6) if logo else 0.0
	if logo:
		var lh := lw * logo.get_height() / logo.get_width()
		ci.draw_texture_rect(logo, Rect2(r.end.x - lw - 8, r.position.y + (h1 - lh) / 2, lw, lh), false)
	var x0 := r.position.x + h1 * 1.8
	var place := r.end.x - lw - 16 - x0 - h1 * 0.8
	var titre := Tel.t("pdChampionnat")
	var taille := roundi(h1 * 0.7)
	while taille > 10 and Style.largeur(titre, taille) > place: taille -= 1
	var wR := Style.largeur(titre, taille) + h1 * 0.8
	Style.plein(ci, PackedVector2Array([Vector2(x0 + h1 * 0.3, r.position.y), Vector2(x0 + wR + h1 * 0.3, r.position.y),
		Vector2(x0 + wR, r.position.y + h1), Vector2(x0, r.position.y + h1)]), ROUGE)
	Style.texte(ci, titre, Vector2(x0 + h1 * 0.4, r.position.y + h1 * 0.5 + taille * 0.36), taille, CREME)
	var y2 := r.position.y + h1
	ci.draw_rect(Rect2(r.position.x, y2, r.size.x, r.size.y - h1), CREME)
	var xt := r.position.x + 12
	if dr:
		var fh := (r.size.y - h1) * 0.56
		var fw := fh * 1.5
		ci.draw_texture_rect(dr, Rect2(xt, y2 + (r.size.y - h1 - fh) / 2, fw, fh), false)
		xt += fw + 12
	Style.texte(ci, Tel.t("pdFinal"), Vector2(xt, y2 + (r.size.y - h1) * 0.76), roundi((r.size.y - h1) * 0.66), NOIR)


## Une carte de pilote. `rang` : 1, 2 ou 3. Le fond est l'image de Bruno, coupée en trois bandes (COUPES) ;
## tout se place en pixels de cette image, ramenés à la carte (`ty`). `bandeMax` : la bande des points au
## plus à cette part de la hauteur de la carte (debout, elle prenait trop de place).
static func carte(ci: CanvasItem, r: Rect2, e: Dictionary, rang: int, bandeMax := 1.0) -> void:
	var premier := rang == 1
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var fond := Style.tex(FONDS[rang - 1])
	var c: Array = COUPES[rang - 1]
	var tw := float(fond.get_width()) if fond else 540.0
	var th := float(fond.get_height()) if fond else 700.0
	# le haut et le bas à l'échelle de la largeur ; le milieu prend ce qui reste (une carte trop basse se
	# tasse d'un bloc)
	var k := w / tw
	var kh: float = k if (th - (c[1] - c[0])) * k <= h else h / (th - (c[1] - c[0]))
	var kBas: float = minf(kh, bandeMax * h / (c[3] - c[2]))
	var hHaut: float = c[0] * kh
	var hBas: float = (th - c[1]) * kBas
	var hMil := maxf(0.0, h - hHaut - hBas)
	var kMil: float = hMil / (c[1] - c[0])
	var ty := func(v: float) -> float:
		if v <= c[0]: return y + v * kh
		if v <= c[1]: return y + hHaut + (v - c[0]) * kMil
		return y + hHaut + hMil + (v - c[1]) * kBas
	if fond:
		ci.draw_texture_rect_region(fond, Rect2(x, y, w, hHaut), Rect2(0, 0, tw, c[0]))
		ci.draw_texture_rect_region(fond, Rect2(x, y + hHaut, w, hMil), Rect2(0, c[0], tw, c[1] - c[0]))
		ci.draw_texture_rect_region(fond, Rect2(x, y + hHaut + hMil, w, hBas), Rect2(0, c[1], tw, th - c[1]))
	# la carte du joueur : un liseré doré tout autour, coins coupés compris
	if e.get("moi", false):
		var cx := COIN * k
		var cy: float = COIN * kh
		var cb: float = COIN * kBas
		var o := 2.0
		ci.draw_polyline(PackedVector2Array([Vector2(x + cx, y + o), Vector2(x + w - cx, y + o), Vector2(x + w - o, y + cy), Vector2(x + w - o, y + h - cb),
			Vector2(x + w - cx, y + h - o), Vector2(x + cx, y + h - o), Vector2(x + o, y + h - cb), Vector2(x + o, y + cy), Vector2(x + cx, y + o)]), OR, 4.0, true)
	# le rang : P1 dans ses lauriers, sur le rouge du haut ; P2, P3 dans l'onglet noir
	if premier:
		var lr := Style.tex(LAURIERS)
		var lh: float = ty.call(165.0) - ty.call(22.0)
		if lr:
			var lw := lh * lr.get_width() / lr.get_height()
			ci.draw_texture_rect(lr, Rect2(x + (w - lw) / 2, ty.call(22.0), lw, lh), false)
		Style.texte(ci, "P1", Vector2(x, ty.call(132.0)), roundi(lh * 0.74), CREME, HORIZONTAL_ALIGNMENT_CENTER, w)
	else:
		Style.texte(ci, "P%d" % rang, Vector2(x + 44 * k, ty.call(138.0)), roundi(96 * kh), CREME)
	# la voiture, dans sa livrée, et ses traits de vitesse : ils partent sous la roue arrière, pas plus bas,
	# et filent vers le bord en montant (dessinés avant la voiture, qui passe devant)
	var tailleNom := roundi(60 * kh)
	var yNom: float = ty.call(c[2]) - 12 * kh
	var tex: Texture2D = e.get("tex")
	if tex:
		# de sous le rang jusqu'au-dessus du nom (une carte tassée ne fait pas passer la voiture sur le nom)
		var haut: float = ty.call(175.0 if premier else 150.0)
		var zone := Rect2(x + w * 0.06, haut, w * 0.88, minf(ty.call(472.0), yNom - tailleNom * 0.85) - haut)
		var k2 := minf(zone.size.x / tex.get_width(), zone.size.y / tex.get_height())
		var t := Vector2(tex.get_width(), tex.get_height()) * k2
		var rv := Rect2(zone.position + (zone.size - t) / 2, t)
		var roue: Vector2 = rv.position + e.get("roue", Vector2(0.88, 0.78)) * rv.size
		var fin := x + w - 30 * k
		var ep := maxf(2.0, h * 0.011)
		for n in 3:
			var x0 := roue.x - w * 0.03 + n * w * 0.07
			var y0 := roue.y + ep * 0.6 - n * h * 0.035
			var monte := (fin - x0) * 0.09
			if x0 < fin - 8:
				Style.plein(ci, PackedVector2Array([Vector2(x0, y0), Vector2(fin, y0 - monte), Vector2(fin, y0 - monte + ep), Vector2(x0, y0 + ep)]), Color(ROUGE, 0.75))
		ci.draw_texture_rect(tex, rv, false)
	# le nom sur la crème, juste au-dessus de la bande ; les points dans la bande
	var nom := String(e.get("nom", "")).to_upper()
	Style.texte(ci, nom, Vector2(x + 6, yNom), tailleNom, NOIR, HORIZONTAL_ALIGNMENT_CENTER, w - 12)
	var bande: float = ty.call(c[3]) - ty.call(c[2])
	Style.texte(ci, Tel.t("pdPoints", Championnat.formatPoints(float(e.get("pts", 0)))), Vector2(x, ty.call(c[2]) + bande * 0.5 + bande * 0.62 * 0.36), roundi(bande * 0.62), CREME,
		HORIZONTAL_ALIGNMENT_CENTER, w)


## Le podium en paysage, dans `r` : le bandeau, puis P2, P1 (plus grande), P3.
static func paysage(ci: CanvasItem, r: Rect2, l: Array, dr: Texture2D) -> void:
	var he := minf(110, r.size.y * 0.2)
	entete(ci, Rect2(r.position, Vector2(r.size.x, he)), dr)
	var zone := Rect2(r.position.x, r.position.y + he + 14, r.size.x, r.size.y - he - 14)
	var w1 := minf(zone.size.x * 0.36, zone.size.y * 0.78)
	var w2 := w1 * 0.86
	var h1 := minf(zone.size.y, w1 * 1.32)
	var h2 := h1 * 0.88
	var cx := zone.get_center().x
	var ecart := 14.0
	if l.size() > 1: carte(ci, Rect2(cx - w1 / 2 - ecart - w2, zone.end.y - h2, w2, h2), l[1], 2)
	if l.size() > 2: carte(ci, Rect2(cx + w1 / 2 + ecart, zone.end.y - h2, w2, h2), l[2], 3)
	if l.size() > 0: carte(ci, Rect2(cx - w1 / 2, zone.end.y - h1, w1, h1), l[0], 1)


## Le podium debout, dans `r` : le bandeau, P1 en grand, puis P2 et P3 côte à côte.
static func portrait(ci: CanvasItem, r: Rect2, l: Array, dr: Texture2D) -> void:
	var he := minf(96, r.size.x * 0.24)
	entete(ci, Rect2(r.position, Vector2(r.size.x, he)), dr)
	var y := r.position.y + he + 12
	var reste := r.end.y - y
	var h1 := reste * 0.6
	var w1 := minf(r.size.x, h1 * 0.88)
	if l.size() > 0: carte(ci, Rect2(r.get_center().x - w1 / 2, y, w1, h1), l[0], 1, BANDE_DEBOUT)
	var y2 := y + h1 + 12
	var w2 := (r.size.x - 12) / 2
	var h2 := r.end.y - y2
	if l.size() > 1: carte(ci, Rect2(r.position.x, y2, w2, h2), l[1], 2, BANDE_DEBOUT)
	if l.size() > 2: carte(ci, Rect2(r.position.x + w2 + 12, y2, w2, h2), l[2], 3, BANDE_DEBOUT)
