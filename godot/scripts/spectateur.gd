## LE SPECTATEUR d'une table (js/spectator.js, SpectatorView) : cinq vues — le Réalisateur, qui
## alterne circuit complet, suivi et duel toutes les huit secondes ; le suivi d'un pilote ; le
## circuit complet avec des repères numérotés ; des caméras fixes sur la ligne et les grands virages ;
## le duel d'un pilote et de celui qui le précède. Un panneau en haut à gauche : la vue, le pilote
## (flèches, ou toucher son nom ou son repère), le classement avec les écarts, la minicarte, et le
## chronométrage complet sur CHRONOS. Le spectateur ne pilote rien et ne met rien en pause.
class_name Spectateur
extends Control

const VUES := ["auto", "follow", "full", "fixed", "duel"]
const NOMS := { auto = "specAuto", follow = "specFollow", full = "specFull", fixed = "specFixed", duel = "specDuel" }
const FOND := Color("#171c21ed")
const OR := Color("#c7a553")
const CASE := Color("#232b33")
const CASE_CLAIRE := Color("#2f3a44")
const CHOISI := Color("#e9be37")
const ANNEAU := Color("#f6df87")
const FLECHE := Color("#f0a43a")
const PALE := Color("#b9c2c9")

var jeu
var course: Course
var mode := "auto"
var vue := "full"               # la vue effective : le Réalisateur passe de l'une à l'autre
var index := 0                  # le pilote suivi (indice dans course.cars)
var fixe := 0                   # le poste des caméras fixes
var postes: Array[float] = []
var couleurs: Array[Color] = []
var chronosOuverts := false     # details-open : le chronométrage à la place du classement
var chronosCompacts := false    # compact-timing : en portrait, le circuit complet revient au classement
var menuOuvert := false
var paysage := false
var _dernierPlan := -10.0
var _plan := -1
var _cle := ""
var _k := 1.0
var _bornes := Rect2()
var _trace := PackedVector2Array()  # le tracé de la minicarte, sur 320 × 180
var _miniEchelle := 1.0
var _miniOrigine := Vector2.ZERO
var M := {}                     # la mise en page du panneau (en points d'écran du navigateur)
var _zones := []                # [Rect2, Callable] : ce qui se touche, dans l'ordre de priorité
var _texte := {}                # les lignes du panneau, recalculées quatre fois par seconde
var _depuis := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().size_changed.connect(_cadre)
	_cadre()


func _cadre() -> void:
	var vp := get_viewport_rect().size
	_k = Style.echelleTactile(vp) if Style.tactile() else 1.0
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	scale = Vector2(_k, _k)
	size = vp / _k


func commence(c: Course) -> void:
	course = c
	mode = "auto"; index = 0; fixe = 0; _dernierPlan = -10.0; _plan = -1; _cle = ""; menuOuvert = false
	# Les couleurs des humains d'abord, telles quelles ; les IA prennent une couleur encore libre,
	# pour que chaque repère ait sa clé.
	var livrees: Array = Catalogue.donnees.livreries
	var prises := {}
	couleurs.clear()
	couleurs.resize(c.cars.size())
	var ordre := c.cars.duplicate()
	ordre.sort_custom(func(a, b): return a.human >= 0 and b.human < 0)
	for v: Voiture in ordre:
		var corps := String(livrees[v.livery].body) if v.livery < livrees.size() else "#ffffff"
		if prises.has(corps):
			corps = "#ffffff"
			for l in livrees:
				if not prises.has(String(l.body)): corps = String(l.body); break
		prises[corps] = true
		couleurs[c.cars.find(v)] = Color(corps)
	# Les caméras fixes : la ligne, puis les virages les plus serrés, assez loin les uns des autres.
	var T := c.track
	postes = [0.0]
	var virages := []
	for i in 160: virages.append(i * T.length / 160)
	virages.sort_custom(func(a, b): return absf(T.curvAt(a)) > absf(T.curvAt(b)))
	for s in virages:
		if postes.all(func(p): return absf(T.diff(p, s)) > T.length / 12): postes.append(s)
		if postes.size() == 8: break
	postes.sort()
	# le cadre du circuit, et la minicarte (320 × 180, comme le canevas du jeu web)
	var mini := Vector2(INF, INF)
	var maxi := Vector2(-INF, -INF)
	for i in T.n:
		mini = Vector2(minf(mini.x, T.xs[i]), minf(mini.y, T.ys[i]))
		maxi = Vector2(maxf(maxi.x, T.xs[i]), maxf(maxi.y, T.ys[i]))
	_bornes = Rect2(mini, maxi - mini)
	_miniEchelle = minf(296 / maxf(1, _bornes.size.x), 156 / maxf(1, _bornes.size.y))
	_miniOrigine = Vector2((320 - _bornes.size.x * _miniEchelle) / 2 - mini.x * _miniEchelle, (180 - _bornes.size.y * _miniEchelle) / 2 - mini.y * _miniEchelle)
	_trace = PackedVector2Array()
	for i in 201: _trace.append(_miniOrigine + T.pos(i / 200.0 * T.length, 0) * _miniEchelle)
	_depuis = 1.0


func suivie() -> Voiture:
	if index >= 0 and index < course.cars.size(): return course.cars[index]
	return course.standings()[0]


func choisit(i: int) -> void:
	index = i; mode = "follow"; menuOuvert = false


func pas(d: int) -> void:
	if mode == "fixed": fixe = (fixe + d + postes.size()) % postes.size()
	else:
		index = (index + d + course.cars.size()) % course.cars.size()
		if mode == "auto": mode = "follow"
	menuOuvert = false; _depuis = 1.0


func vueSuivante() -> void:
	mode = VUES[(VUES.find(mode) + 1) % VUES.size()]
	menuOuvert = false; _depuis = 1.0


func basculeChronos() -> void:
	if vue == "full" and not paysage: chronosCompacts = not chronosCompacts
	else: chronosOuverts = not chronosOuverts
	_depuis = 1.0


func quitte() -> void:
	if Reseau.net: Reseau.net.leave()
	App.enLigne = null
	App.aller("accueil")


## À chaque image, avant la caméra : le Réalisateur choisit son plan, la vue effective en découle.
func maj(dt: float) -> void:
	if course == null: return
	var ordre := course.standings()
	if mode == "auto" and course.time - _dernierPlan >= 8:
		_plan = (_plan + 1) % 3     # circuit complet, bataille suivie, duel : huit secondes chacun
		var cible: Voiture = null
		for c in ordre:
			if not c.finished and (c.herbe or c.engineStopped): cible = c; break
		if cible == null:
			var serre := INF
			for i in range(1, ordre.size()):
				var g := ordre[i - 1].progress() - ordre[i].progress()
				if g < serre and not ordre[i].finished: serre = g; cible = ordre[i]
		index = course.cars.find(cible if cible != null else ordre[0])
		_dernierPlan = course.time
		_depuis = 1.0
	vue = ["full", "follow", "duel"][maxi(0, _plan)] if mode == "auto" else mode
	var cle := "%s:%d:%d" % [vue, index, fixe]
	if cle != _cle:
		_cle = cle
		jeu.camInit = false
	_depuis += dt
	if _depuis >= 0.25:
		_depuis = 0.0
		_textes(ordre)
	_mise()
	queue_redraw()


## Ce que la caméra cadre hors du suivi : [centre, zoom] (pixels d'écran par mètre).
func cadre(vp: Vector2) -> Array:
	var ordre := course.standings()
	var c := suivie()
	if vue == "full":
		var b := _bornes
		var centre := b.get_center()
		var p: Rect2 = M.get("panneau", Rect2())
		var z: float
		if paysage:
			var reserve := (p.size.x + 24) * _k
			z = minf((vp.x - reserve - 24 * _k) / (b.size.x + 80), (vp.y - 32 * _k) / (b.size.y + 80))
			centre.x -= reserve / 2 / z
		else:
			var reserve := minf(vp.y * 0.5, (p.size.y + 20) * _k)
			z = minf(vp.x / (b.size.x + 80), (vp.y - reserve - 20 * _k) / (b.size.y + 80))
			centre.y -= reserve / 2 / z
		return [centre, maxf(0.02, z)]
	if vue == "fixed":
		return [course.track.pos(postes[fixe], 0), minf(vp.x, vp.y) / 140]
	# le duel : le pilote et celui qui le précède (le deuxième pour le leader)
	var n := ordre.find(c)
	var autre: Voiture = ordre[n - 1] if n > 0 else (ordre[1] if ordre.size() > 1 else c)
	var a := _ou(c)
	var b2 := _ou(autre)
	var z2 := minf(vp.x / (absf(a.x - b2.x) + 85), (vp.y - 160 * _k) / (absf(a.y - b2.y) + 85))
	return [(a + b2) / 2, maxf(0.02, z2)]


## Là où la voiture est dessinée (lissée, interpolée), sinon là où la course la place.
func _ou(c: Voiture) -> Vector2:
	var i := course.cars.find(c)
	if jeu and i >= 0 and i < jeu.vues.size(): return jeu.vues[i].position
	return Vector2(c.x, c.y)


func _ecart(a: Voiture, b: Voiture) -> String:
	if a == null or b == null: return "—"
	if a.finished and b.finished:
		return "+%.3f s" % maxf(0, (b.finishTime + Course.penalite(b)) - (a.finishTime + Course.penalite(a)))
	var d := maxf(0, a.progress() - b.progress())
	var L := course.track.length
	if d >= L:
		var n := floori(d / L)
		return Textes.t("lapsDownOne" if n == 1 else "lapsDownMany", n)
	var allure := a.bestLap if a.bestLap > 0 else b.bestLap
	return "+%s s" % Hud._fmtEcart(d / L * allure) if allure > 0 else "+%d m" % roundi(d)


static func _chrono(t: float) -> String:
	return Style.temps(t) if t > 0 else "—"


func _textes(ordre: Array[Voiture]) -> void:
	var c := suivie()
	var statut := ""
	if course.state == "finishing" and not is_nan(course.finishDeadline):
		statut = Textes.t("specEndsIn", maxi(0, ceili(course.finishDeadline - course.time))) + " · "
	statut += "%s · %d km/h · %s" % [str(c.nom).to_upper(), roundi(c.v * 3.6), Textes.t("specLap", maxi(1, c.lap))]
	var drapeaux := []
	if course.state != "countdown":
		var d := course.drapeauDe(c)
		if d != "": drapeaux.append(d)
		elif course.zones.size(): drapeaux.append("yellow")
		if course.chequered: drapeaux.append("chequered")
	# le classement : tout le monde sur le circuit complet ; ailleurs, six lignes autour du pilote suivi
	var rang := ordre.find(c)
	var liste: Array = []
	if vue == "full": liste = ordre.duplicate()
	elif rang >= 4:
		var debut := maxi(1, mini(ordre.size() - 5, rang - 2))
		liste = [ordre[0]]
		liste.append_array(ordre.slice(debut, debut + 5))
	else: liste = ordre.slice(0, 6)
	var lignes := []
	for v: Voiture in liste:
		var r := ordre.find(v)
		lignes.append({ i = course.cars.find(v), nom = "%d. %s" % [r + 1, str(v.nom).to_upper()], ecart = Textes.t("specLeader") if r == 0 else _ecart(ordre[0], v) })
	var table := []
	for r in ordre.size():
		var v := ordre[r]
		var dernier := "—"
		if v.lapTimes.size():
			dernier = Style.temps(v.lapTimes[-1])
			if v.lapOk.size() >= v.lapTimes.size() and not v.lapOk[v.lapTimes.size() - 1]: dernier += " ×"
		table.append({ i = course.cars.find(v), nom = "%d. %s" % [r + 1, str(v.nom).to_upper()],
			leader = "—" if r == 0 else _ecart(ordre[0], v), devant = "—" if r == 0 else _ecart(ordre[r - 1], v),
			dernier = dernier, meilleur = _chrono(v.bestLap),
			enCours = Style.temps(maxf(0, course.time - v.lapStart)) if v.started and not v.finished else "—" })
	var perdu: bool = Reseau.net != null and Reseau.net.silence() > 2
	# l'horloge : en course, le temps couru ; en séance (essais libres, qualifications), son nom et le temps
	# qui reste, comme le tableau de bord des pilotes (avant : « COURSE » et le temps écoulé, même en essais)
	var horloge := "%s %s" % [Textes.t(course.phase), Style.temps(maxf(0, course.dureeSession - course.time))] if course.dureeSession > 0 \
		else "%s %s" % [Textes.t("specRace"), Style.temps(maxf(0, course.time))]
	_texte = { statut = statut, perdu = perdu, drapeaux = drapeaux, horloge = horloge,
		lignes = lignes, table = table }


func _montreChronos() -> bool:
	return (vue == "full" and not paysage and not chronosCompacts) or chronosOuverts


## La mise en page du panneau, et ce qui s'y touche.
func _mise() -> void:
	var W := size.x
	var H := size.y
	paysage = W > H
	var pw: float
	if paysage: pw = minf(clampf(W * 0.28, 230, 320), W * 0.36)
	elif vue == "full" and _montreChronos(): pw = W - 16
	else: pw = minf(240, W - 16)
	var x := 16.0
	var iw := pw - 16
	var y := 16.0
	M = {}
	var zones := []
	M.titre = Vector2(x, y + 21)
	var tw := Style.largeur(Textes.t("specTitle"), 17) + 10
	M.vue = Rect2(x + tw, y, iw - tw, 30)
	y += 36
	M.prec = Rect2(x, y, 34, 30)
	M.suiv = Rect2(x + 38, y, 34, 30)
	var cw := Style.largeur(Textes.t("specTiming"), 15) + 22
	M.chronos = Rect2(x + 78, y, cw, 30)
	var qw := Style.largeur(Textes.t("specLeave"), 15) + 22
	M.quitter = Rect2(x + 84 + cw, y, qw, 30)
	y += 38
	M.statut = Vector2(x, y + 12)
	y += 19
	M.horloge = Vector2(x, y + 13)
	y += 22
	if vue != "full":
		var mw := minf(iw, 160.0 if H <= 480 else 250.0) if paysage else 160.0
		M.carte = Rect2(x + (iw - mw) / 2, y, mw, mw * 180 / 320)
		zones.append([M.carte, func(p: Vector2): _choisitSur(p, func(c: Voiture): return _surCarte(c), 18)])
		y += M.carte.size.y + 6
	var bas := H - 16
	M.lignes = []
	M.table = []
	if _montreChronos():
		var rh := 21.0
		var haut := minf(bas - y, maxf(H * 0.45, 140)) if not paysage else bas - y
		var t: Array = _texte.get("table", [])
		var n := mini(t.size(), maxi(0, floori((haut - rh - 30) / rh)))
		# les colonnes qui tiennent, dans l'ordre de leur importance ; le nom prend le reste
		var cols := [["leader", "specLeader", 52.0], ["meilleur", "specBest", 56.0], ["dernier", "specLast", 60.0], ["devant", "specAhead", 58.0], ["enCours", "specCurrent", 56.0]]
		var gardees := []
		var reste := iw - 96
		for col in cols:
			if reste >= col[2]: gardees.append(col); reste -= col[2]
		var ordreCols := ["leader", "devant", "dernier", "meilleur", "enCours"]
		gardees.sort_custom(func(a, b): return ordreCols.find(a[0]) < ordreCols.find(b[0]))
		M.cols = gardees
		M.nomL = iw - gardees.reduce(func(s, col): return s + col[2], 0.0)
		M.tableY = y
		y += rh
		for r in n:
			var rect := Rect2(x, y, iw, rh)
			M.table.append(rect)
			var i: int = t[r].i
			zones.append([rect, func(_p): choisit(i)])
			y += rh
		M.note = Vector2(x, y + 14)
		y += 20
	else:
		var rh := 26.0
		var l: Array = _texte.get("lignes", [])
		var n := mini(l.size(), maxi(0, floori((bas - y) / (rh + 2))))
		for r in n:
			var rect := Rect2(x, y, iw, rh)
			M.lignes.append(rect)
			var i: int = l[r].i
			zones.append([rect, func(_p): choisit(i)])
			y += rh + 2
	M.panneau = Rect2(8, 8, pw, y - 8 + 6)
	zones.push_front([M.quitter, func(_p): quitte()])
	zones.push_front([M.chronos, func(_p): basculeChronos()])
	zones.push_front([M.suiv, func(_p): pas(1)])
	zones.push_front([M.prec, func(_p): pas(-1)])
	zones.push_front([M.vue, func(_p): menuOuvert = not menuOuvert])
	if menuOuvert:
		M.menu = []
		for k in VUES.size():
			var r := Rect2(M.vue.position.x, M.vue.end.y + 2 + k * 32, M.vue.size.x, 32)
			M.menu.append(r)
			var m: String = VUES[k]
			zones.push_front([r, func(_p): mode = m; menuOuvert = false; _depuis = 1.0])
	_zones = zones


## Un repère du circuit complet, en points du panneau.
func _surEcran(c: Voiture) -> Vector2:
	return get_viewport().get_canvas_transform() * _ou(c) / _k


func _surCarte(c: Voiture) -> Vector2:
	var r: Rect2 = M.carte
	return r.position + (_miniOrigine + Vector2(c.x, c.y) * _miniEchelle) * (r.size.x / 320)


func _choisitSur(p: Vector2, ou: Callable, portee: float) -> void:
	var proche := -1
	var d := portee
	for i in course.cars.size():
		var e: float = (ou.call(course.cars[i]) as Vector2).distance_to(p)
		if e < d: d = e; proche = i
	if proche >= 0: choisit(proche)


func _gui_input(e: InputEvent) -> void:
	if course == null: return
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	var p: Vector2 = e.position
	var ouvert := menuOuvert
	for z in _zones:
		if (z[0] as Rect2).has_point(p):
			z[1].call(p)
			if ouvert and menuOuvert and not (z[0] == M.vue): menuOuvert = false
			_depuis = 1.0
			return
	menuOuvert = false
	# sur le circuit complet, un repère se touche
	if vue == "full" and not (M.panneau as Rect2).has_point(p):
		_choisitSur(p, func(c: Voiture): return _surEcran(c), 18)


# ---------------------------------------------------------------- le dessin

func _draw() -> void:
	if course == null or M.is_empty(): return
	var ordre := course.standings()
	if vue == "full": _reperes(ordre)
	var boite := StyleBoxFlat.new()
	boite.bg_color = FOND
	boite.border_color = OR
	boite.set_border_width_all(1)
	boite.set_corner_radius_all(8)
	draw_style_box(boite, M.panneau)
	Style.texte(self, Textes.t("specTitle"), M.titre, 17, Style.CREME)
	# la vue : une liste qui se déroule
	_case(M.vue, Style.CREME, 4)
	Style.texte(self, Textes.t(NOMS[mode]), M.vue.position + Vector2(9, 21), 15, Style.ENCRE, HORIZONTAL_ALIGNMENT_LEFT, M.vue.size.x - 30)
	var f: Vector2 = M.vue.position + Vector2(M.vue.size.x - 16, 13)
	draw_colored_polygon(PackedVector2Array([f, f + Vector2(9, 0), f + Vector2(4.5, 6)]), Style.ENCRE)
	for r: Rect2 in [M.prec, M.suiv]:
		_case(r, FLECHE, 4)
		var c := r.get_center()
		var s := -1.0 if r == M.prec else 1.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(6 * s, 0), c + Vector2(-5 * s, -7), c + Vector2(-5 * s, 7)]), Style.NUIT_PLEINE)
	_case(M.chronos, Color("#4f5f3c") if _montreChronos() else CASE_CLAIRE, 5)
	Style.texte(self, Textes.t("specTiming"), M.chronos.position + Vector2(0, 21), 15, Style.CREME, HORIZONTAL_ALIGNMENT_CENTER, M.chronos.size.x)
	_case(M.quitter, CASE_CLAIRE, 5)
	Style.texte(self, Textes.t("specLeave"), M.quitter.position + Vector2(0, 21), 15, Style.CREME, HORIZONTAL_ALIGNMENT_CENTER, M.quitter.size.x)
	var iw: float = M.panneau.size.x - 16
	if not _texte.is_empty():
		var st: String = _texte.statut
		if _texte.perdu:
			Style.texte(self, st, M.statut, 14, PALE, HORIZONTAL_ALIGNMENT_LEFT, iw * 0.58)
			Style.texte(self, Textes.t("specLinkLost"), M.statut + Vector2(iw * 0.6, 0), 14, Color("#ff8a75"), HORIZONTAL_ALIGNMENT_LEFT, iw * 0.4)
		else: Style.texte(self, st, M.statut, 14, PALE, HORIZONTAL_ALIGNMENT_LEFT, iw)
		var hx: float = M.horloge.x
		for d in _texte.drapeaux:
			_drapeau(d, Vector2(hx, M.horloge.y - 11), 12)
			hx += 16
		Style.texte(self, _texte.horloge, Vector2(hx, M.horloge.y), 16, Style.CREME)
	if M.has("carte"): _minicarte(ordre)
	if _montreChronos(): _table()
	else: _classement()
	if menuOuvert and M.has("menu"):
		var fond := Rect2(M.menu[0].position - Vector2(2, 2), Vector2(M.vue.size.x + 4, M.menu.size() * 32 + 4))
		_case(fond, Style.CREME, 4)
		for k in M.menu.size():
			var r: Rect2 = M.menu[k]
			if VUES[k] == mode: draw_rect(r.grow(-1), Color("#e8d6a8"))
			Style.texte(self, Textes.t(NOMS[VUES[k]]), r.position + Vector2(9, 22), 15, Style.ENCRE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12)


func _case(r: Rect2, c: Color, rayon: int) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(rayon)
	draw_style_box(b, r)


func _classement() -> void:
	var l: Array = _texte.get("lignes", [])
	for r in mini(l.size(), M.lignes.size()):
		var rect: Rect2 = M.lignes[r]
		var e: Dictionary = l[r]
		_case(rect, CASE, 4)
		if e.i == index: draw_rect(rect, CHOISI, false, 1)
		draw_circle(rect.position + Vector2(12, rect.size.y / 2), 5.5, couleurs[e.i])
		draw_arc(rect.position + Vector2(12, rect.size.y / 2), 5.5, 0, TAU, 16, Color("#dce1e6"), 1, true)
		var lE := 64.0
		Style.texte(self, e.nom, rect.position + Vector2(24, 18), 15, Style.CREME, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 32 - lE)
		Style.texte(self, e.ecart, Vector2(rect.end.x - 8 - lE, rect.position.y + 18), 13, PALE, HORIZONTAL_ALIGNMENT_RIGHT, lE)


func _table() -> void:
	var t: Array = _texte.get("table", [])
	var x: float = M.panneau.position.x + 8
	var y: float = M.tableY
	var nomL: float = M.nomL
	Style.texte(self, Textes.t("specDriver"), Vector2(x + 4, y + 15), 12, OR)
	var cx := x + nomL
	for col in M.cols:
		Style.texte(self, Textes.t(col[1]), Vector2(cx, y + 15), 12, OR, HORIZONTAL_ALIGNMENT_RIGHT, col[2] - 4)
		cx += col[2]
	for r in mini(t.size(), M.table.size()):
		var rect: Rect2 = M.table[r]
		var e: Dictionary = t[r]
		if r % 2 == 0: draw_rect(rect, Color(1, 1, 1, 0.04))
		if e.i == index: draw_rect(rect, CHOISI, false, 1)
		draw_circle(rect.position + Vector2(9, rect.size.y / 2), 4.5, couleurs[e.i])
		draw_arc(rect.position + Vector2(9, rect.size.y / 2), 4.5, 0, TAU, 14, Color("#dce1e6"), 1, true)
		Style.texte(self, e.nom, rect.position + Vector2(18, 15), 13, Style.CREME, HORIZONTAL_ALIGNMENT_LEFT, nomL - 22)
		cx = x + nomL
		for col in M.cols:
			Style.texte(self, str(e[col[0]]), Vector2(cx, rect.position.y + 15), 13, PALE, HORIZONTAL_ALIGNMENT_RIGHT, col[2] - 4)
			cx += col[2]
	var note := Textes.t("specVoid")
	if Input.get_connected_joypads().size(): note += "  ·  " + Textes.t("specPad")
	elif not Style.tactile(): note += "  ·  " + Textes.t("specKeys")
	Style.texte(self, note, M.note, 12, Color(PALE, 0.8), HORIZONTAL_ALIGNMENT_LEFT, M.panneau.size.x - 16)


func _minicarte(ordre: Array[Voiture]) -> void:
	var r: Rect2 = M.carte
	var k := r.size.x / 320
	_case(r, Color("#141c24"), 5)
	var pts := PackedVector2Array()
	for p in _trace: pts.append(r.position + p * k)
	draw_polyline(pts, Color("#6e7d87"), maxf(2.5, 6 * k), true)
	draw_polyline(pts, Color("#d6dfe2"), 1, true)
	var rayon := maxf(3.5, 5 * k * 1.2)
	for j in range(ordre.size() - 1, -1, -1):   # le leader en dernier : un peloton ne le cache pas
		var c := ordre[j]
		var i := course.cars.find(c)
		var q := _surCarte(c)
		draw_circle(q, rayon, couleurs[i])
		draw_arc(q, rayon, 0, TAU, 16, Color.WHITE, 1, true)
		if i == index: draw_arc(q, rayon + 2.5, 0, TAU, 20, ANNEAU, 1.5, true)


## Les repères du circuit complet : un rond aux couleurs du pilote, son rang dedans.
func _reperes(ordre: Array[Voiture]) -> void:
	for j in range(ordre.size() - 1, -1, -1):
		var c := ordre[j]
		var i := course.cars.find(c)
		var q := _surEcran(c)
		draw_circle(q, 9, couleurs[i])
		draw_arc(q, 9, 0, TAU, 24, Color.WHITE, 1.5, true)
		if i == index: draw_arc(q, 12, 0, TAU, 28, ANNEAU, 2, true)
		var n := str(j + 1)
		var police := ThemeDB.fallback_font
		var w := police.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string_outline(police, q + Vector2(-w / 2, 4), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color("#111111"))
		draw_string(police, q + Vector2(-w / 2, 4), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)


func _drapeau(type: String, p: Vector2, s: float) -> void:
	var c := Color("#3b82f6") if type == "blue" else (Color("#e9be37") if type == "yellow" else Color("#f5f3e8"))
	draw_rect(Rect2(p, Vector2(s, s)), c)
	if type == "penalty":
		Style.plein(self, PackedVector2Array([p, p + Vector2(s, 0), p + Vector2(0, s)]), Color("#171a1d"))
	elif type == "chequered":
		var k := s / 4
		for a in 4:
			for b in 4:
				if (a + b) % 2 == 0: draw_rect(Rect2(p + Vector2(b * k, a * k), Vector2(k, k)), Color("#171a1d"))
	draw_rect(Rect2(p, Vector2(s, s)), Color(1, 1, 1, .85), false, 1)
