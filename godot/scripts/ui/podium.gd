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


## Les trois premiers : { nom, pts, moi, tex (la vignette de sa voiture, dans sa livrée) } ; les
## voitures sont celles de la dernière course du championnat. Les images se chargent ici, avant le dessin.
static func donnees(classement: Array, course: Course) -> Array:
	var voitures := {}
	if course != null:
		for i in course.cars.size():
			voitures[Championnat.cle(course, i)] = course.cars[i]
	var l := []
	for j in mini(3, classement.size()):
		var e: Dictionary = classement[j].duplicate()
		var c = voitures.get(e.cle)
		e.tex = Tel.vignette(String(c.cls.id), int(c.livree)) if c != null else null
		l.append(e)
	return l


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


## Une carte de pilote. `rang` : 1, 2 ou 3.
static func carte(ci: CanvasItem, r: Rect2, e: Dictionary, rang: int) -> void:
	var premier := rang == 1
	var b := StyleBoxFlat.new()
	b.bg_color = ROUGE if premier else CREME
	b.border_color = OR if e.get("moi", false) else NOIR
	b.set_border_width_all(4 if e.get("moi", false) else 3)
	b.set_corner_radius_all(roundi(r.size.x * 0.05))
	b.anti_aliasing = true
	ci.draw_style_box(b, r)
	var w := r.size.x
	var h := r.size.y
	var x := r.position.x
	var y := r.position.y
	var bas := h * 0.2                                   # la bande des points
	var fondBas := ROUGE_FONCE if premier else NOIR
	var bb := StyleBoxFlat.new()
	bb.bg_color = fondBas
	bb.corner_radius_bottom_left = roundi(w * 0.05) - 2; bb.corner_radius_bottom_right = roundi(w * 0.05) - 2
	ci.draw_style_box(bb, Rect2(x + 3, y + h - bas - 3, w - 6, bas))
	# le rang : P1 en grand avec ses lauriers ; P2, P3 sur un biseau noir en haut à gauche
	var tRang := roundi(h * (0.15 if premier else 0.11))
	if premier:
		_lauriers(ci, Vector2(x + w / 2, y + h * 0.125), h * 0.095)
		Style.texte(ci, "P1", Vector2(x, y + h * 0.17), tRang, CREME, HORIZONTAL_ALIGNMENT_CENTER, w)
	else:
		var hb := h * 0.15
		Style.plein(ci, PackedVector2Array([Vector2(x + 3, y + 3), Vector2(x + w * 0.5, y + 3), Vector2(x + w * 0.42, y + hb), Vector2(x + 3, y + hb)]), NOIR)
		Style.texte(ci, "P%d" % rang, Vector2(x + 12, y + hb * 0.8), tRang, CREME)
	# des traits de vitesse derrière la voiture (rouges, comme la maquette : la couleur de base d'une livrée
	# n'est pas toujours celle de son dessin)
	var cv := ROUGE
	var yc := y + h * (0.47 if premier else 0.45)
	for k in 3:
		var yy := yc + h * (0.05 + k * 0.05)
		var x1 := x + w * (0.55 + k * 0.06)
		Style.plein(ci, PackedVector2Array([Vector2(x1, yy), Vector2(x + w - 8, yy - h * 0.03), Vector2(x + w - 8, yy - h * 0.015), Vector2(x1, yy + h * 0.012)]),
			Color(Color.WHITE if premier else cv, 0.55))
	# la voiture, dans sa livrée
	var tex: Texture2D = e.get("tex")
	if tex:
		var zone := Rect2(x + w * 0.08, y + h * (0.24 if premier else 0.17), w * 0.84, h * 0.38)
		var k2 := minf(zone.size.x / tex.get_width(), zone.size.y / tex.get_height())
		var t := Vector2(tex.get_width(), tex.get_height()) * k2
		ci.draw_texture_rect(tex, Rect2(zone.position + (zone.size - t) / 2, t), false)
	# le nom, puis les points
	var nom := String(e.get("nom", "")).to_upper()
	var tn := roundi(h * 0.085)
	var yn := y + h - bas - h * 0.06
	if premier:
		ci.draw_string_outline(Style.racing(), Vector2(x + 6, yn), nom, HORIZONTAL_ALIGNMENT_CENTER, w - 12, tn, 6, ROUGE_FONCE)
		Style.texte(ci, nom, Vector2(x + 6, yn), tn, CREME, HORIZONTAL_ALIGNMENT_CENTER, w - 12)
	else:
		Style.texte(ci, nom, Vector2(x + 6, yn), tn, NOIR, HORIZONTAL_ALIGNMENT_CENTER, w - 12)
	Style.texte(ci, Tel.t("pdPoints", Championnat.formatPoints(float(e.get("pts", 0)))), Vector2(x, y + h - bas * 0.27 - 3), roundi(bas * 0.66), CREME,
		HORIZONTAL_ALIGNMENT_CENTER, w)


## Deux branches de lauriers dorés autour du P1 : elles partent d'en bas, au milieu, et montent de chaque
## côté, ouvertes en haut ; une tige, des feuilles par paires, de plus en plus petites vers le bout.
static func _lauriers(ci: CanvasItem, c: Vector2, rayon: float) -> void:
	for cote: float in [-1.0, 1.0]:
		var tige := PackedVector2Array()
		for k in 13:
			var phi := deg_to_rad(165.0 - k * 10.0)
			tige.append(c + Vector2(sin(phi) * cote * rayon * 1.15, -cos(phi) * rayon))
		ci.draw_polyline(tige, OR, maxf(1.5, rayon * 0.06), true)
		for k in 6:
			var phi := deg_to_rad(155.0 - k * 21.0)
			var p := c + Vector2(sin(phi) * cote * rayon * 1.15, -cos(phi) * rayon)
			var tangente := Vector2(cos(phi) * cote * 1.15, sin(phi)).normalized()
			var dehors := Vector2(sin(phi) * cote, -cos(phi)).normalized()
			var taille := rayon * (0.36 - k * 0.03)
			for sens: float in [1.0, -0.55]:
				var axe: Vector2 = (tangente + dehors * sens).normalized()
				_feuille(ci, p + axe * taille * 0.5, axe, taille)
		# la dernière feuille, au bout de la branche
		var bout := c + Vector2(sin(deg_to_rad(40.0)) * cote * rayon * 1.15, -cos(deg_to_rad(40.0)) * rayon)
		_feuille(ci, bout + Vector2(cote * 0.25, -1).normalized() * rayon * 0.12, Vector2(cote * 0.25, -1).normalized(), rayon * 0.26)


static func _feuille(ci: CanvasItem, centre: Vector2, axe: Vector2, longueur: float) -> void:
	var f := PackedVector2Array()
	for i in 12:
		var t := TAU * i / 12
		f.append(centre + axe * cos(t) * longueur * 0.5 + axe.orthogonal() * sin(t) * longueur * 0.2)
	ci.draw_colored_polygon(f, OR)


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
	var w1 := minf(r.size.x, h1 / 0.98)
	if l.size() > 0: carte(ci, Rect2(r.get_center().x - w1 / 2, y, w1, h1), l[0], 1)
	var y2 := y + h1 + 12
	var w2 := (r.size.x - 12) / 2
	var h2 := r.end.y - y2
	if l.size() > 1: carte(ci, Rect2(r.position.x, y2, w2, h2), l[1], 2)
	if l.size() > 2: carte(ci, Rect2(r.position.x + w2 + 12, y2, w2, h2), l[2], 3)
