## LE SPECTATEUR D'UN RALLYE EN LIGNE (Bruno : « il n'y aura jamais plusieurs voitures sur une spéciale,
## chacun roulera en même temps mais de son côté […] tout le monde commence en même temps et en mode
## spectateur ça switch entre les différentes voitures avec une vue de l'avancée globale de tout le monde
## sur la spéciale »).
##
## Une seule voiture à l'écran, celle qu'on suit (CourseVue la dessine seule, comme chaque pilote ne voit
## que la sienne) ; le Réalisateur (AUTO) passe de l'une à l'autre toutes les DUREE_PLAN secondes, et quitte
## de lui-même une voiture arrivée ou abandonnée. ‹ ›, les flèches, ou toucher un nom : on choisit.
##
## Le panneau, en haut à gauche (en haut, debout) : la voiture suivie, son chrono et où elle en est ; la
## carte de la spéciale avec un repère par pilote (couché) ; L'AVANCÉE, une ligne par pilote — sa barre du
## départ à l'arrivée, les intermédiaires, son temps — dans l'ordre : arrivés au temps, puis ceux qui
## roulent, le plus avancé d'abord, puis les abandons.
##
## Il sert au spectateur de la table, et au pilote arrivé (ou abandonné) qui regarde les autres finir
## (`pilote` : sa voiture ; il garde sa pause, MENU, au lieu de QUITTER).
class_name SpectateurRallye
extends Spectateur

const DUREE_PLAN := 10.0          # s : le Réalisateur change de voiture
const RELAIS := 4.0               # s : une voiture arrivée (ou abandonnée) est quittée pour une qui roule
const BARRE := Color("#2f3a44")
const ABANDON := Color("#ff8a75")

var pilote: Voiture = null
var _arreteeDepuis := -1.0


func commence(c: Course, moi: Voiture = null) -> void:
	super.commence(c)
	pilote = moi
	vue = "follow"
	mode = "auto"
	_arreteeDepuis = -1.0
	_dernierPlan = c.time
	# le pilote arrivé commence par celui qui roule en tête ; le spectateur, par le premier de la grille
	var r := _roulent()
	index = c.cars.find(r[0]) if moi != null and r.size() else 0
	if jeu: jeu.camInit = false
	_depuis = 1.0


## Ceux qui roulent encore, le plus avancé d'abord.
func _roulent() -> Array[Voiture]:
	var l: Array[Voiture] = []
	for v in course.cars:
		if not v.finished and not v.abandon: l.append(v)
	l.sort_custom(func(a, b): return avance(a) > avance(b))
	return l


## Où une voiture en est sur la spéciale, de 0 (le départ) à 1 (l'arrivée).
func avance(v: Voiture) -> float:
	if v.finished and not v.abandon: return 1.0
	var T := course.track
	return clampf((v.s - T.depart) / maxf(1.0, T.arrivee - T.depart), 0.0, 1.0)


## Son chrono : le temps de la spéciale à l'arrivée, sinon celui qui court (l'assistance d'avant comprise).
func chrono(v: Voiture) -> float:
	if v.finished and v.lapTimes.size(): return v.lapTimes[-1]
	if v.started: return maxf(0.0, course.time - v.lapStart) + v.penaliteDepart
	return v.penaliteDepart


## L'ordre de L'AVANCÉE : les arrivés au temps, ceux qui roulent (le plus avancé d'abord), les abandons.
func ordre() -> Array[Voiture]:
	var l: Array[Voiture] = course.cars.duplicate()
	var rang := func(v: Voiture) -> int: return 2 if v.abandon else (0 if v.finished else 1)
	l.sort_custom(func(a, b):
		var ra: int = rang.call(a)
		var rb: int = rang.call(b)
		if ra != rb: return ra < rb
		if ra == 0: return chrono(a) < chrono(b)
		return avance(a) > avance(b))
	return l


func choisit(i: int) -> void:
	index = i; mode = "follow"; _arreteeDepuis = -1.0; _depuis = 1.0


func pas(d: int) -> void:
	index = (index + d + course.cars.size()) % course.cars.size()
	mode = "follow"; _arreteeDepuis = -1.0; _depuis = 1.0


## AUTO ou au choix (la manette : A).
func vueSuivante() -> void:
	mode = "follow" if mode == "auto" else "auto"
	_dernierPlan = course.time if course else 0.0
	_depuis = 1.0


func basculeChronos() -> void:
	vueSuivante()


func maj(dt: float) -> void:
	if course == null: return
	var c := suivie()
	var arretee := c.finished or c.abandon
	if not arretee: _arreteeDepuis = -1.0
	elif _arreteeDepuis < 0: _arreteeDepuis = course.time
	var r := _roulent()
	var plan := mode == "auto" and course.state != "countdown" and course.time - _dernierPlan >= DUREE_PLAN
	var relais := arretee and _arreteeDepuis >= 0 and course.time - _arreteeDepuis >= RELAIS
	if (plan or relais) and r.size() and not (r.size() == 1 and r[0] == c):
		var k := r.find(c)
		index = course.cars.find(r[(k + 1) % r.size()] if k >= 0 else r[0])
		_dernierPlan = course.time
		_arreteeDepuis = -1.0
		_depuis = 1.0
	vue = "follow"
	var cle := str(index)
	if cle != _cle:
		_cle = cle
		jeu.camInit = false
	_depuis += dt
	if _depuis >= 0.25:
		_depuis = 0.0
		_textes2()
	_mise()
	queue_redraw()


func _textes2() -> void:
	var c := suivie()
	var T := course.track
	var km := (T.arrivee - T.depart) / 1000.0
	var etat := ""
	if c.abandon: etat = Textes.t("rallyDnf")
	elif c.finished: etat = Textes.t("rallyArrived")
	elif not c.started: etat = Textes.t("rallyAtStart")
	else: etat = "%d km/h" % roundi(absf(c.v) * 3.6)
	var ou := "%s / %s km" % [_km(avance(c) * km), _km(km)]
	var fin := ""
	if course.state == "finishing" and not is_nan(course.finishDeadline):
		fin = Textes.t("specEndsIn", maxi(0, ceili(course.finishDeadline - course.time)))
	var lignes := []
	var o := ordre()
	for k in o.size():
		var v := o[k]
		var t := Textes.t("rallyDnf") if v.abandon else Style.temps(chrono(v))
		lignes.append({ i = course.cars.find(v), nom = str(v.nom).to_upper(), rang = "" if v.abandon else str(k + 1),
			temps = t, f = avance(v), arrive = v.finished and not v.abandon, abandon = v.abandon, moi = v == pilote })
	var perdu: bool = Reseau.net != null and Reseau.net.silence() > 2
	_texte = { nom = str(c.nom).to_upper(),
		chrono = Style.temps(chrono(c)) if not c.abandon else Textes.t("rallyDnf"), arrive = c.finished and not c.abandon, abandon = c.abandon,
		etat = etat, ou = ou, fin = fin, lignes = lignes, perdu = perdu, horloge = "%s %s" % [Textes.t("specRace"), Style.temps(maxf(0, course.time))] }


static func _km(v: float) -> String:
	var s := "%.1f" % v
	return s.replace(".", ",") if Textes.langue() == "fr" else s


## Le titre de la spéciale : « ES2 · LA MAÏRIS ».
func _titreSpeciale() -> String:
	var es := ""
	if jeu and jeu.enLigne != null:
		var p: Dictionary = jeu.enLigne.get("championnat", {})
		if not p.is_empty(): es = Textes.t("stageNum", int(p.get("index", 0)) + 1) + " · "
	return es + Rallye.nomSpeciale(course.track.id)


# ---------------------------------------------------------------- la mise en page

func _mise() -> void:
	var Wl := size.x
	var Hl := size.y
	paysage = Wl > Hl
	var pw := clampf(Wl * 0.27, 270, 340) if paysage else Wl - 16
	var x := 16.0
	var iw := pw - 16
	var y := 14.0
	M = {}
	var zones := []
	M.titre = Rect2(x, y, iw, 24)
	y += 28
	M.prec = Rect2(x, y, 34, 30)
	M.suiv = Rect2(x + 38, y, 34, 30)
	var aw := Style.largeur(Textes.t("rallyAuto"), 15) + 24
	M.auto = Rect2(x + 78, y, aw, 30)
	var qt := Textes.t("rallyWatchMenu") if pilote != null else Textes.t("specLeave")
	var qw := Style.largeur(qt, 15) + 22
	M.quitter = Rect2(x + iw - qw, y, qw, 30)
	M.quitterTexte = qt
	y += 38
	M.suivie = Rect2(x, y, iw, 46)
	y += 52
	if paysage:
		var mh := minf(iw * 180 / 320, 150.0 if Hl <= 520 else 190.0)
		var mw := mh * 320 / 180
		M.carte = Rect2(x + (iw - mw) / 2, y, mw, mh)
		zones.append([M.carte, func(p: Vector2): _choisitSur(p, func(c: Voiture): return _surCarte(c), 18)])
		y += mh + 8
	M.entete = Vector2(x, y + 12)
	y += 20
	var rh := 30.0 if paysage else 27.0
	M.lignes = []
	var l: Array = _texte.get("lignes", [])
	var bas := Hl - 12
	var n := mini(l.size(), maxi(0, floori((bas - y - (18 if pilote == null and not Style.tactile() else 0)) / rh)))
	for k in n:
		var rect := Rect2(x, y, iw, rh - 3)
		M.lignes.append(rect)
		var i: int = l[k].i
		zones.append([rect, func(_p): choisit(i)])
		y += rh
	if not Style.tactile():
		M.note = Vector2(x, y + 12)
		y += 18
	M.panneau = Rect2(8, 6, pw, y - 6 + 6)
	zones.push_front([M.quitter, func(_p): _quitteOuMenu()])
	zones.push_front([M.auto, func(_p): vueSuivante()])
	zones.push_front([M.suiv, func(_p): pas(1)])
	zones.push_front([M.prec, func(_p): pas(-1)])
	_zones = zones


func _quitteOuMenu() -> void:
	if pilote != null:
		if jeu: jeu.basculePause()
	else: quitte()


func _gui_input(e: InputEvent) -> void:
	if course == null: return
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	var p: Vector2 = e.position
	if M.is_empty() or not (M.panneau as Rect2).has_point(p): return
	accept_event()
	for z in _zones:
		if (z[0] as Rect2).has_point(p):
			z[1].call(p)
			_depuis = 1.0
			return


## Le panneau ne prend que ses propres touchers : ailleurs, l'écran reste à la course (la pause du pilote).
func _has_point(p: Vector2) -> bool:
	return not M.is_empty() and (M.panneau as Rect2).has_point(p)


# ---------------------------------------------------------------- le dessin

func _draw() -> void:
	if course == null or M.is_empty() or _texte.is_empty(): return
	var boite := StyleBoxFlat.new()
	boite.bg_color = FOND
	boite.border_color = OR
	boite.set_border_width_all(1)
	boite.set_corner_radius_all(8)
	draw_style_box(boite, M.panneau)
	var t: Rect2 = M.titre
	var titre := Textes.t("rallyLive")
	var wt := Style.largeur(titre, 17)
	draw_circle(Vector2(t.position.x + 5, t.position.y + 13), 4.5, Color("#ff4b3e") if int(Time.get_ticks_msec() / 600) % 2 == 0 else Color("#7a2a24"))
	Style.texte(self, titre, Vector2(t.position.x + 15, t.position.y + 19), 17, Style.CREME)
	Style.texte(self, _titreSpeciale(), Vector2(t.position.x + 15 + wt + 10, t.position.y + 18), 13, OR, HORIZONTAL_ALIGNMENT_RIGHT, t.size.x - 25 - wt)
	for r: Rect2 in [M.prec, M.suiv]:
		_case(r, FLECHE, 4)
		var c := r.get_center()
		var s := -1.0 if r == M.prec else 1.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(6 * s, 0), c + Vector2(-5 * s, -7), c + Vector2(-5 * s, 7)]), Style.NUIT_PLEINE)
	_case(M.auto, Color("#4f5f3c") if mode == "auto" else CASE_CLAIRE, 5)
	Style.texte(self, Textes.t("rallyAuto"), M.auto.position + Vector2(0, 21), 15, Style.CREME, HORIZONTAL_ALIGNMENT_CENTER, M.auto.size.x)
	_case(M.quitter, CASE_CLAIRE, 5)
	Style.texte(self, M.quitterTexte, M.quitter.position + Vector2(0, 21), 15, Style.CREME, HORIZONTAL_ALIGNMENT_CENTER, M.quitter.size.x)
	_suivieDessin()
	if M.has("carte"): _carteSpeciale()
	Style.texte(self, Textes.t("rallyProgress"), M.entete, 12, OR)
	if _texte.perdu: Style.texte(self, Textes.t("specLinkLost"), M.entete, 12, ABANDON, HORIZONTAL_ALIGNMENT_RIGHT, M.panneau.size.x - 16)
	elif _texte.fin != "": Style.texte(self, _texte.fin, M.entete, 12, FLECHE, HORIZONTAL_ALIGNMENT_RIGHT, M.panneau.size.x - 16)
	_avancee()
	if M.has("note"):
		var note := Textes.t("rallyWatchKeys")
		if Input.get_connected_joypads().size(): note = Textes.t("rallyWatchPad")
		Style.texte(self, note, M.note, 12, Color(PALE, 0.8), HORIZONTAL_ALIGNMENT_LEFT, M.panneau.size.x - 16)


## La voiture suivie : sa couleur, son nom, sa voiture, son chrono ; où elle en est.
func _suivieDessin() -> void:
	var r: Rect2 = M.suivie
	_case(r, CASE, 5)
	draw_rect(r, CHOISI, false, 1)
	var c := suivie()
	var i := course.cars.find(c)
	draw_circle(r.position + Vector2(13, 15), 6.5, couleurs[i])
	draw_arc(r.position + Vector2(13, 15), 6.5, 0, TAU, 18, Color("#dce1e6"), 1, true)
	var fC := 19
	var ch: String = _texte.chrono
	var wc := Style.largeur(ch, fC) + 4
	var couleurChrono := Style.LIGNE_JAUNE if _texte.arrive else (ABANDON if _texte.abandon else Style.CREME)
	Style.texte(self, ch, Vector2(r.end.x - 8 - wc, r.position.y + 21), fC, couleurChrono, HORIZONTAL_ALIGNMENT_RIGHT, wc)
	Style.texte(self, _texte.nom, r.position + Vector2(26, 21), 17, Style.CREME, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40 - wc)
	var bas := "%s · %s" % [_texte.etat, _texte.ou]
	Style.texte(self, bas, r.position + Vector2(10, 39), 13, PALE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20)


## La carte de la spéciale : le tracé, le départ (vert) et l'arrivée (rouge), un repère par pilote.
func _carteSpeciale() -> void:
	var r: Rect2 = M.carte
	var k := r.size.x / 320
	_case(r, Color("#141c24"), 5)
	var pts := PackedVector2Array()
	for p in _trace: pts.append(r.position + p * k)
	draw_polyline(pts, Color("#6e7d87"), maxf(2.5, 6 * k), true)
	draw_polyline(pts, Color("#d6dfe2"), 1, true)
	var T := course.track
	for m in [[T.depart, Color("#3cc84b")], [T.arrivee, Color("#e0342c")]]:
		var q: Vector2 = r.position + (_miniOrigine + T.pos(m[0], 0) * _miniEchelle) * k
		draw_circle(q, 5, Color(0, 0, 0, 0.6))
		draw_circle(q, 3.8, m[1])
	var o := ordre()
	var rayon := maxf(3.5, 5 * k * 1.2)
	for j in range(o.size() - 1, -1, -1):
		var c := o[j]
		var i := course.cars.find(c)
		if i == index: continue
		var q := _surCarte(c)
		draw_circle(q, rayon, Color(couleurs[i], 0.55 if c.abandon else 1.0))
		draw_arc(q, rayon, 0, TAU, 16, Color.WHITE, 1, true)
	var q2 := _surCarte(suivie())
	draw_circle(q2, rayon + 1, couleurs[index])
	draw_arc(q2, rayon + 1, 0, TAU, 16, Color.WHITE, 1, true)
	draw_arc(q2, rayon + 4, 0, TAU, 20, ANNEAU, 1.5, true)


## L'AVANCÉE : une ligne par pilote — son rang, sa couleur, son nom, son temps, et sa barre de la spéciale.
func _avancee() -> void:
	var l: Array = _texte.get("lignes", [])
	var T := course.track
	var long := maxf(1.0, T.arrivee - T.depart)
	for k in mini(l.size(), M.lignes.size()):
		var rect: Rect2 = M.lignes[k]
		var e: Dictionary = l[k]
		_case(rect, CASE, 4)
		if e.i == index: draw_rect(rect, CHOISI, false, 1)
		var y := rect.position.y
		Style.texte(self, e.rang, Vector2(rect.position.x + 4, y + 14), 12, PALE, HORIZONTAL_ALIGNMENT_CENTER, 14)
		draw_circle(rect.position + Vector2(26, 9), 4.5, couleurs[e.i])
		draw_arc(rect.position + Vector2(26, 9), 4.5, 0, TAU, 14, Color("#dce1e6"), 1, true)
		var wT := 74.0
		var couleurT := Style.LIGNE_JAUNE if e.arrive else (ABANDON if e.abandon else Style.CREME)
		Style.texte(self, e.temps, Vector2(rect.end.x - 6 - wT, y + 14), 13, couleurT, HORIZONTAL_ALIGNMENT_RIGHT, wT)
		var nom: String = e.nom + ("  ·  " + Textes.t("youTag") if e.moi else "")
		Style.texte(self, nom, Vector2(rect.position.x + 36, y + 14), 13, Style.CREME, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 48 - wT)
		# la barre : du départ à l'arrivée, les intermédiaires en travers
		var b := Rect2(rect.position.x + 36, rect.end.y - 7, rect.size.x - 44, 4)
		draw_rect(b, BARRE)
		var f: float = e.f
		var plein := Color(couleurs[e.i], 0.45) if e.abandon else couleurs[e.i]
		if f > 0: draw_rect(Rect2(b.position, Vector2(b.size.x * f, b.size.y)), plein)
		for si in T.intermediaires:
			var xi := b.position.x + b.size.x * clampf((si - T.depart) / long, 0, 1)
			draw_line(Vector2(xi, b.position.y - 2), Vector2(xi, b.end.y + 2), Color("#c9ccd1", 0.8), 1)
		if e.arrive:
			_damier(Rect2(b.end.x - 6, b.position.y - 2, 6, b.size.y + 4))
		elif not e.abandon:
			draw_circle(Vector2(b.position.x + b.size.x * f, b.get_center().y), 3.5, Style.CREME)


func _damier(r: Rect2) -> void:
	var s := r.size.x / 2
	for a in ceili(r.size.y / s):
		for bb in 2:
			var c := Color("#171a1d") if (a + bb) % 2 == 0 else Color("#f5f3e8")
			draw_rect(Rect2(r.position + Vector2(bb * s, a * s), Vector2(s, minf(s, r.size.y - a * s))), c)
