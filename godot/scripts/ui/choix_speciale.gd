## GRIP RALLYE : LE CHOIX DE LA SPÉCIALE (Bruno : « Il faut maintenant créer plusieurs spéciales avec plusieurs
## environnement ») — la carte RALLYE du menu y mène. Une carte par spéciale (Rallye.SPECIALES) : son tracé,
## coloré par surface (la terre, l'asphalte, la neige, la glace), le départ en vert, l'arrivée en rouge, les
## intermédiaires en travers ; son nom, son décor en une phrase, sa longueur, ses surfaces, ton record avec
## ta voiture. On la touche (ou Entrée), on part ; Échap ou RETOUR ramène au menu.
## Dessiné d'un bloc, à l'échelle d'un téléphone de 390 points de large debout, ou d'un écran de 720 de haut.
class_name ChoixSpeciale
extends Control

const FOND := Color("#1b201c")
const COULEURS := { "foret": [Color("#2f4a2c"), Color("#f6eacf")], "montagne": [Color("#3f4a56"), Color("#f6eacf")], "neige": [Color("#dfe9f1"), Color("#14202c")] }
const SOL_COULEUR := { Rallye.TERRE: Color("#b8875a"), Rallye.ASPHALTE: Color("#3b3d41"), Rallye.NEIGE: Color("#ffffff"), Rallye.GLACE: Color("#7cc8ff") }
var selecteur := OptionButton.new()
var pistes: Array[Piste] = []
var cartes: Array[Rect2] = []
var retour := Rect2()
var choix := 0
var k := 1.0
var W := 390.0
var tel := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	for id in Rallye.SPECIALES:
		pistes.append(Piste.charge("res://donnees/circuits/" + id))
	choix = maxi(0, Rallye.SPECIALES.find(Rallye.speciale(App.reglages)))
	var id := Catalogue.rallyeChoisi(App.reglages)
	for v in Catalogue.voituresDe("rally"):
		var i := selecteur.item_count
		selecteur.add_icon_item(load("res://images/vignettes/%s-0.png" % v.id), v.nom)
		selecteur.set_item_metadata(i, v.id)
		if v.id == id: selecteur.select(i)
	selecteur.add_theme_constant_override("icon_max_width", 58)
	selecteur.get_popup().add_theme_constant_override("icon_max_width", 58)
	selecteur.item_selected.connect(func(i):
		App.reglages.voitureRallye = selecteur.get_item_metadata(i)
		App.sauve()
		queue_redraw())
	add_child(selecteur)
	resized.connect(queue_redraw)
	grab_focus.call_deferred()


func _draw() -> void:
	tel = Tel.actif()
	k = size.x / 390.0 if tel else clampf(size.y / 720.0, 0.75, 2.0)
	W = size.x / k
	var H := size.y / k
	draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	draw_rect(Rect2(0, 0, W, H), FOND)
	# la barre du titre et son retour
	var hb := 64.0 if tel else 65.0
	if tel: BarreTitre.tel(self, Rect2(0, 0, W, hb), Textes.t("stagesTitle"))
	else: BarreTitre.pc(self, Rect2(0, 0, W, hb), Textes.t("stagesTitle"))
	retour = Rect2(0, 0, 73 if tel else 119, hb)
	if tel: _retourTel()
	else: _retourPC()
	# les cartes, l'une sous l'autre
	var marge := 14.0 if tel else 24.0
	var lw := minf(W - 2 * marge, 820.0)
	var x0 := (W - lw) / 2
	var y := hb + marge
	selecteur.position = Vector2(x0, y) * k
	selecteur.size = Vector2(lw, 42) * k
	y += 50
	var hc := clampf((H - y - marge - (pistes.size() - 1) * 12) / pistes.size(), 120.0, 190.0)
	cartes.clear()
	for i in pistes.size():
		var r := Rect2(x0, y, lw, hc)
		cartes.append(r)
		_carte(i, r)
		y += hc + 12
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _retourTel() -> void:
	BarreTitre.fleche(self, Vector2(21.5, 33), Vector2(12.5, 33), BarreTitre.TEXTE, 1.4, 3.5)
	Style.texte(self, Textes.t("backWord").to_upper(), Vector2(24, 37.3), 14, BarreTitre.TEXTE)


func _retourPC() -> void:
	BarreTitre.fleche(self, Vector2(36, 34), Vector2(20, 34), BarreTitre.TEXTE, 2.0, 5.0)
	Style.texte(self, Textes.t("backWord").to_upper(), Vector2(40, 42), 22, BarreTitre.TEXTE)


func _carte(i: int, r: Rect2) -> void:
	var T := pistes[i]
	var id: String = Rallye.SPECIALES[i]
	var c: Array = COULEURS.get(T.decor, COULEURS["foret"])
	var fond: Color = c[0]
	var encre: Color = c[1]
	Style.biseau(self, r, fond)
	if i == choix: _cadre(r.grow(-3))
	# le tracé, à gauche, dans un carré
	var m := r.size.y - 20
	var carre := Rect2(r.position.x + 12, r.position.y + 10, m, m)
	draw_rect(carre, Color(0, 0, 0, 0.22))
	_trace(T, carre.grow(-8))
	# le nom, le décor, la longueur et les surfaces, le record
	var x := carre.end.x + 14
	var place := r.end.x - 14 - x
	var fN := 26 if tel else 38
	var nom := Textes.t("stage_" + id)
	while fN > 14 and Style.largeur(nom, fN) > place: fN -= 1
	var yy := r.position.y + 12 + fN
	Style.texte(self, nom, Vector2(x, yy), fN, encre)
	var fL := 13 if tel else 17
	# la phrase du décor, coupée en lignes si la carte est étroite (au téléphone)
	for ligne in _lignes(Textes.t("stage_" + id + "_lieu"), fL, place):
		yy += fL + 4
		Style.texte(self, ligne, Vector2(x, yy), fL, Color(encre, 0.8))
	yy += 6
	# la longueur et les surfaces, en pastilles
	yy += 10
	var km := "%.1f km" % ((T.arrivee - T.depart) / 1000.0)
	var xp := x
	var hp := 22.0 if tel else 26.0
	var fP := 12 if tel else 15
	for t in [[km, Color(0, 0, 0, 0.3), encre]] + _surfaces(T) + _relief(T, encre):
		var wp := Style.largeur(t[0], fP) + 16
		# (trop large : à la ligne, s'il reste la place au-dessus du record)
		if xp + wp > r.end.x - 10:
			if xp == x or yy + 2 * hp + 6 > r.end.y - 14 - (14 if tel else 18) - 6: break
			xp = x; yy += hp + 6
		Style.biseau(self, Rect2(xp, yy, wp, hp), t[1])
		Style.texte(self, t[0], Vector2(xp + 8, yy + hp * 0.5 + fP * 0.36), fP, t[2])
		xp += wp + 6
	# le record de cette spéciale avec ta voiture
	var cle := "%s/%s/pointe" % [id, Catalogue.rallyeChoisi(App.reglages)]
	var rec := float(App.reglages.get("recordsRallye", {}).get(cle, -1.0))
	var fR := 14 if tel else 18
	var txt := Textes.t("stageRecord", Style.temps(rec)) if rec > 0 else Textes.t("stageNoRecord")
	Style.texte(self, txt, Vector2(x, r.end.y - 12), fR, Style.LIGNE_JAUNE if rec > 0 and T.decor != "neige" else encre)


## Le cadre jaune de la carte choisie, au biseau de la carte (Style.biseau).
func _cadre(r: Rect2) -> void:
	var cut := minf(9, r.size.y * .23)
	var x := r.position.x
	var y := r.position.y
	var pts := PackedVector2Array([Vector2(x + cut, y), Vector2(r.end.x, y), Vector2(r.end.x - cut, r.end.y), Vector2(x, r.end.y), Vector2(x + cut, y)])
	draw_polyline(pts, Style.LIGNE_JAUNE, 3, true)


## `txt` coupé aux espaces en lignes d'au plus `place` points de large.
func _lignes(txt: String, f: int, place: float) -> Array:
	var res := []
	var cour := ""
	for mot in txt.split(" "):
		var essai := mot if cour == "" else cour + " " + mot
		if cour != "" and Style.largeur(essai, f) > place:
			res.append(cour)
			cour = mot
		else: cour = essai
	if cour != "": res.append(cour)
	return res


## Les surfaces de la spéciale, dans l'ordre de la route : [texte, fond, encre] pour chaque pastille.
func _surfaces(T: Piste) -> Array:
	var vus := []
	if T.sol.is_empty(): vus.append(Rallye.TERRE)
	else:
		for i in range(int(T.depart), int(T.arrivee), 5):
			var c := int(T.sol[i])
			if vus.is_empty() or vus[-1] != c: vus.append(c)
	var noms := { Rallye.TERRE: "solTerre", Rallye.ASPHALTE: "solAsphalte", Rallye.NEIGE: "solNeige", Rallye.GLACE: "solGlace" }
	var res := []
	for c in vus:
		var f: Color = SOL_COULEUR[c]
		res.append([Textes.t(noms[c]), f, Color("#14202c") if f.get_luminance() > 0.5 else Color.WHITE])
	return res


## Le relief de la spéciale (Piste.alt, Piste.tremplins) en pastilles : son point le plus haut quand elle
## grimpe vraiment (plus de 60 m), et ses sauts.
func _relief(T: Piste, encre: Color) -> Array:
	var res := []
	if T.alt.size():
		var lo := INF
		var hi := -INF
		for i in range(int(T.depart), int(T.arrivee), 5):
			lo = minf(lo, T.alt[i]); hi = maxf(hi, T.alt[i])
		if hi - lo > 60.0: res.append([Textes.t("stageSummit", Hud._metres(roundi(hi))), Color(0, 0, 0, 0.3), encre])
	var nb := T.tremplins.size()
	if nb > 0: res.append([Textes.t("stageJumps" if nb > 1 else "stageJump", nb), Hud.SAUT, Color("#2a1600")])
	return res


## Le tracé de la spéciale dans `r`, coloré par surface : le départ, les intermédiaires, l'arrivée.
func _trace(T: Piste, r: Rect2) -> void:
	var b := Rect2(T.xs[0], T.ys[0], 0, 0)
	for i in range(0, T.n, 8): b = b.expand(Vector2(T.xs[i], T.ys[i]))
	var sc := minf(r.size.x / maxf(1, b.size.x), r.size.y / maxf(1, b.size.y))
	var o := r.position + (r.size - b.size * sc) / 2
	var P := func(s: float) -> Vector2:
		var q := T.pos(s, 0.0)
		return o + (q - b.position) * sc
	var pts := PackedVector2Array()
	for i in range(0, T.n, 6): pts.append(P.call(i * T.ds))
	draw_polyline(pts, Color(0, 0, 0, 0.55), 6, true)
	var cour := PackedVector2Array()
	var sol := -1
	for i in range(0, T.n, 6):
		var c := T.solAt(i * T.ds)
		if c != sol and cour.size():
			cour.append(P.call(i * T.ds))
			if cour.size() > 1: draw_polyline(cour, SOL_COULEUR[sol], 3, true)
			cour = PackedVector2Array()
		sol = c
		cour.append(P.call(i * T.ds))
	if cour.size() > 1: draw_polyline(cour, SOL_COULEUR[sol], 3, true)
	for si in T.intermediaires:
		var c: Vector2 = P.call(si)
		var nrm := Vector2(-sin(T.headingAt(si)), cos(T.headingAt(si))) * 6
		draw_line(c - nrm, c + nrm, Color("#c9ccd1"), 2)
	for j in T.tremplins:
		var c: Vector2 = P.call(j)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)]), Hud.SAUT)
	draw_circle(P.call(T.depart), 5, Color("#3cc84b"))
	draw_circle(P.call(T.arrivee), 5, Color("#e0342c"))


func _part(i: int) -> void:
	App.reglages.speciale = Rallye.SPECIALES[i]
	App.reglages.mode = "rally"
	App.sauve()
	App.aller("course")


func _gui_input(e: InputEvent) -> void:
	var p := Vector2(-1, -1)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: p = e.position
	elif e is InputEventScreenTouch and e.pressed: p = e.position
	if p.x < 0: return
	p /= k
	accept_event()
	if retour.has_point(p):
		App.aller("accueil")
		return
	for i in cartes.size():
		if cartes[i].has_point(p):
			_part(i)
			return


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		App.aller("accueil")
	elif e.is_action_pressed("ui_down"):
		choix = (choix + 1) % pistes.size(); queue_redraw()
	elif e.is_action_pressed("ui_up"):
		choix = (choix - 1 + pistes.size()) % pistes.size(); queue_redraw()
	elif e.is_action_pressed("ui_accept"):
		_part(choix)
	else: return
	get_viewport().set_input_as_handled()
