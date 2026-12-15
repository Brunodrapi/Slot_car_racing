## SLOTLESS RALLY : LE MULTIJOUEUR, C'EST LE RALLYE (Bruno : « le multijoueur doit aussi être mis à jour
## vis-à-vis du rallye : soit rallye complet, soit un choix de spéciales dans divers rallyes, un peu comme
## l'option championnat qu'on a actuellement où on peut choisir si on fait la course de jour, de nuit, etc. »).
## La table d'un rallye en ligne (RallyeTable), dessinée comme le garage et le classement (garage_rallye.gd) :
## la barre du titre et son retour, le papier crème, les cartes, à l'échelle d'un téléphone de 390 points
## debout ou d'un écran de 720 de haut. App.aller("salon") y mène, au téléphone comme à l'ordinateur.
##
## L'ENTRÉE : ouvrir une table (son code de quatre lettres), ou rejoindre celle d'un ami avec le sien.
## LA TABLE : les pilotes (leur voiture, prêts ou non) ; ta voiture de rallye (‹ ›), ton frein et tes pneus
## (Bruno : « le salon en ligne doit offrir les mêmes options » : les boutons du garage, et les pneus de la
## spéciale qu'on va courir, comme à l'assistance — ReglagesRallye) ; l'épreuve — RALLYE
## COMPLET (un rallye : ‹ ›, ou toucher sa carte pour le choisir dans la liste des rallyes) ou SPÉCIALES AU
## CHOIX (prises dans n'importe quels rallyes, dans l'ordre où on les ajoute) — ; JOUR / NUIT, DÉGÂTS,
## ASSISTANCE. L'hôte règle, les autres voient. Un rallye en cours (Net.table.championnat) : où on en est et
## le classement aux temps cumulés ; l'épreuve et les voitures ne changent plus jusqu'à l'arrivée (l'hôte
## peut l'arrêter). En bas : PRÊT (les invités), DÉPART ! (l'hôte, quand tout le monde l'est).
## L'hôte retrouve sa dernière table (App.reglages.tableRallye).
class_name SalonRallye
extends Control

const MAX_SPECIALES := 12

var net: Net
var code: LineEdit
var voitures: Array = []
var k := 1.0
var W := 390.0
var H := 720.0
var hb := 64.0
var hBas := 0.0
var tel := false
var retour := Rect2()
var defile := 0.0
var defileMax := 0.0
var _doigt := {}
var _elan := 0.0
var zones: Array = []            # ce qu'on touche dans la page (qui défile) : [Rect2, Callable]
var fixes: Array = []            # ce qu'on touche hors de la page (la barre du bas) : [Rect2, Callable]
var _rectCode := Rect2()
var _aide := "pneus"             # le réglage expliqué sous FREIN et PNEUS : le dernier changé


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	set_process(false)
	net = Reseau.net
	App.choixTable = ""
	voitures = Catalogue.voituresDe("rally")
	code = LineEdit.new()
	code.max_length = 4
	code.placeholder_text = "A B C D"
	code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lu := StyleBoxFlat.new()
	lu.bg_color = Color("#fff6e2"); lu.border_color = Paddock.PC_BORD; lu.set_border_width_all(2)
	code.add_theme_stylebox_override("normal", lu)
	code.add_theme_stylebox_override("focus", lu)
	code.add_theme_color_override("font_color", Paddock.PC_ENCRE)
	code.add_theme_color_override("font_placeholder_color", Color(Paddock.PC_ENCRE, 0.4))
	code.add_theme_font_override("font", Style.racing())
	code.text_changed.connect(func(t): var p := code.caret_column; code.text = t.to_upper(); code.caret_column = p)
	code.text_submitted.connect(func(_t): _ouvre(false))
	code.visible = false
	add_child(code)
	net.onPeers = func() -> void: if is_inside_tree(): _maj()
	resized.connect(queue_redraw)
	_maj()
	grab_focus.call_deferred()


func _exit_tree() -> void:
	# la table continue sans cet écran (la course, le classement) : il ne doit plus être appelé
	net.onPeers = func() -> void: pass


# ---------- la table ----------

## Un rallye en cours : son programme est parti et n'est pas fini.
static func enCours(p: Dictionary) -> bool:
	return RallyeTable.du(p) and not RallyeTable.fini(p)


## L'hôte change l'épreuve (le format, le rallye, les spéciales, la nuit, les dégâts, l'assistance) : sur
## la table, et gardée pour la prochaine. Pas pendant un rallye.
static func regle(patch: Dictionary) -> void:
	var net := Reseau.net
	if net.state != "lobby" or not net.creator or not RallyeTable.est(net.table) or enCours(net.table.get("championnat", {})): return
	var r: Dictionary = (net.table.rallye as Dictionary).duplicate(true)
	for c in patch: r[c] = patch[c]
	App.reglages.tableRallye = r.duplicate(true)
	App.sauve()
	_pose(r)


static func _pose(r: Dictionary, plus := {}) -> void:
	var l := RallyeTable.speciales(r)
	var patch := { rallye = r, trackId = String(l[0]) if l.size() else "", degats = bool(r.get("degats", true)),
		timeOfDay = "night" if bool(r.get("nuit", false)) else "day" }
	for c in plus: patch[c] = plus[c]
	Reseau.net.setTable(patch)          # d'un coup : chaque setTable rappelle l'écran (Net.onPeers)


## La table d'un rallye : la formule « ghost » (tout le monde ensemble, sans contact), sans IA, les voitures
## de rallye ; l'épreuve, celle de la dernière fois.
func _tableNeuve() -> void:
	var r := RallyeTable.neuve()
	var garde = App.reglages.get("tableRallye")
	if garde is Dictionary:
		for c in r:
			if (garde as Dictionary).has(c): r[c] = garde[c]
		if Rallye.rallyes().all(func(x): return x.id != r.id): r.id = RallyeTable.neuve().id
	_pose(r, { mode = "ghost", aiCount = 0, cat = "rally", laps = 1, championnat = {} })


func _maj() -> void:
	if net.state == "lobby":
		var t := net.settings()
		# l'hôte : une table de rallye (une table de circuits rouverte devient un rallye), prêt d'office
		if net.creator and not RallyeTable.est(t):
			_tableNeuve()
			return
		if net.creator and not bool(net.mine.get("ready", false)):
			net.setMine({ ready = true })
			return
		# sa voiture de rallye, sur le fil (pas pendant un rallye : la grille du programme la garde)
		var car = net.mine.get("car")
		var id := Catalogue.rallyeChoisi(App.reglages)
		if not (car is Dictionary) or (String(car.get("modelId", "")) != id and not enCours(t.get("championnat", {}))):
			_voitureNet()
			return
	queue_redraw()


func _voitureNet() -> void:
	net.setMine({ car = { modelId = Catalogue.rallyeChoisi(App.reglages), livree = 0 } })


func _pilotes() -> Array:
	return net.members().filter(func(m): return not m.q.get("spectator", false)).slice(0, Net.NET_SEATS)


## Ceux qui regardent sans piloter (SpectateurRallye) : ils ne prennent pas de place sur la grille.
func _spectateurs() -> Array:
	return net.members().filter(func(m): return m.q.get("spectator", false))


func _regarde() -> bool:
	return bool(net.mine.get("spectator", false))


func _rallye() -> Dictionary:
	var r = net.settings().get("rallye")
	return r if r is Dictionary else {}


func _programme() -> Dictionary:
	var p = net.settings().get("championnat")
	return p if p is Dictionary else {}


## La spéciale que la table courra ensuite : [son numéro (1…), son id], ou [] (pas de spéciale). Pendant un
## rallye, la suivante de la sienne — même avant que l'hôte passe à la suite (ses propres résultats,
## App.championnatResultats, du même programme : sa graine) ; sinon, la première de l'épreuve.
func _prochaine() -> Array:
	var p := _programme()
	if enCours(p):
		var m: Array = p.get("manches", [])
		var i := int(p.get("index", 0))
		var fait: Dictionary = App.championnatResultats
		if RallyeTable.du(fait) and int(fait.get("graine", -1)) == int(p.get("graine", -2)): i = maxi(i, int(fait.get("faites", 0)))
		return [i + 1, String(m[i].get("circuit", ""))] if i < m.size() else []
	var l := RallyeTable.speciales(_rallye())
	return [1, String(l[0])] if l.size() else []


func _libre() -> bool:
	return net.state == "lobby" and net.creator and not enCours(_programme())


# ---------- les gestes ----------

func _ouvre(hote: bool) -> void:
	if net.busy or not net.available(): return
	queue_redraw()                                   # « Connexion… » dès l'image suivante (Net.busy)
	var ok := await net.open(str(App.reglages.nom), hote, code.text)
	if not is_inside_tree(): return
	if ok:
		if hote: _tableNeuve()
		_voitureNet()
		net.setMine({ ready = hote })
	queue_redraw()


## Rejoindre la table d'un ami (l'invitation de Steam donne son code).
func rejoins(c: String) -> void:
	code.text = c
	_ouvre(false)


func _retour() -> void:
	# pendant une reprise, revenir au menu l'abandonne (et oublie la table gardée)
	if net.state != "off" or not net.reprise.is_empty(): net.leave()
	net.onPeers = func() -> void: pass
	App.aller("accueil")


func _voiture(d: int) -> void:
	if net.state == "lobby" and enCours(_programme()): return
	var id := Catalogue.rallyeChoisi(App.reglages)
	var i := 0
	for j in voitures.size():
		if voitures[j].id == id: i = j
	App.reglages.voitureRallye = String(voitures[(i + d + voitures.size()) % voitures.size()].id)
	App.sauve()
	if net.state == "lobby": _voitureNet()
	queue_redraw()


## FREIN ou PNEUS (les boutons, F et P) : le suivant, gardé dans les réglages — la spéciale le prend
## (CourseEnLigne), comme seul.
func _changeReglage(quoi: String) -> void:
	if net.state != "lobby": return
	ReglagesRallye.change(quoi)
	_aide = quoi
	queue_redraw()


## Les pneus touchés dans la carte de la prochaine spéciale.
func _choisitPneus(p: String) -> void:
	if net.state != "lobby": return
	ReglagesRallye.choisit(p)
	_aide = "pneus"
	queue_redraw()


func _rallyeDecale(d: int) -> void:
	var l := Rallye.rallyes()
	var r := _rallye()
	var i := 0
	for j in l.size():
		if l[j].id == r.get("id", ""): i = j
	regle({ id = String(l[(i + d + l.size()) % l.size()].id) })


## Choisir dans la liste des rallyes (ChoixSpeciale) : le rallye de la table, ou une spéciale de plus.
func _ouvreChoix(quoi: String) -> void:
	if not _libre(): return
	App.choixTable = quoi
	App.aller("speciales")


func _retire(i: int) -> void:
	var l: Array = (_rallye().get("speciales", []) as Array).duplicate()
	if i < l.size(): l.remove_at(i)
	regle({ speciales = l })


func _bascule(cle: String) -> void:
	regle({ cle: not bool(_rallye().get(cle, false)) })


func _arrete() -> void:
	if net.creator and net.state == "lobby": net.setTable({ championnat = {} })


func _pret() -> void:
	if net.state != "lobby" or net.creator: return
	var v := not bool(net.mine.get("ready", false))
	if v: _voitureNet()
	net.setMine({ ready = v })


## REGARDER (un invité) : il quitte la grille et suivra la spéciale d'une voiture à l'autre — même celle qui
## roule déjà ; PILOTER l'y ramène, pas encore prêt.
func _basculeRegarde() -> void:
	if net.state != "lobby" or net.creator: return
	var v := not _regarde()
	if not v: _voitureNet()
	net.setMine({ spectator = v, ready = false })
	queue_redraw()


func _depart() -> void:
	if net.state == "lobby" and net.creator and net.canStart(): net.start()


# ---------- le dessin ----------

func _draw() -> void:
	tel = Tel.actif()
	k = size.x / 390.0 if tel else clampf(size.y / 720.0, 0.75, 2.0)
	W = size.x / k
	H = size.y / k
	hb = 64.0 if tel else 65.0
	zones.clear()
	fixes.clear()
	var aTable := net.state != "off"
	hBas = (112.0 if tel else 84.0) if aTable else 0.0
	draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	draw_rect(Rect2(0, 0, W, H), Paddock.PC_FEUILLE)
	draw_set_transform(Vector2(0, -defile * k), 0, Vector2(k, k))
	var bas := _table() if aTable else _entree()
	defileMax = maxf(0.0, bas - (H - hBas))
	if defile > defileMax:
		defile = defileMax
		queue_redraw.call_deferred()
	draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	if aTable: _bas()
	var titre := Textes.t("rallyTable", net.code) if aTable else Textes.t("multi")
	if tel: BarreTitre.tel(self, Rect2(0, 0, W, hb), titre)
	else: BarreTitre.pc(self, Rect2(0, 0, W, hb), titre)
	retour = Rect2(0, 0, 73 if tel else 119, hb)
	if tel:
		BarreTitre.fleche(self, Vector2(21.5, 33), Vector2(12.5, 33), BarreTitre.TEXTE, 1.4, 3.5)
		Style.texte(self, Textes.t("backWord").to_upper(), Vector2(24, 37.3), 14, BarreTitre.TEXTE)
	else:
		BarreTitre.fleche(self, Vector2(36, 34), Vector2(20, 34), BarreTitre.TEXTE, 2.0, 5.0)
		Style.texte(self, Textes.t("backWord").to_upper(), Vector2(40, 42), 22, BarreTitre.TEXTE)
	# l'ascenseur, quand la page défile
	if defileMax > 0:
		var hv := H - hb - hBas
		var hp := maxf(30.0, hv * hv / (hv + defileMax))
		draw_rect(Rect2(W - 5, hb + (hv - hp) * defile / defileMax, 3, hp), Color(Paddock.PC_ENCRE, 0.25))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# le code à taper, sur la page (il défile avec elle, et passe sous le titre)
	var rc := Rect2(_rectCode.position - Vector2(0, defile), _rectCode.size)
	code.visible = not aTable and net.reprise.is_empty() and _rectCode.size.x > 0 and rc.position.y >= hb
	if code.visible:
		code.position = rc.position * k
		code.size = rc.size * k
		if code.get_theme_font_size("font_size") != int(26 * k): code.add_theme_font_size_override("font_size", int(26 * k))


func _carte(r: Rect2, selection := false) -> void:
	draw_rect(r, Paddock.PC_CREME)
	draw_rect(r, Paddock.PC_ROUGE if selection else Paddock.PC_BORD, false, 3 if selection else 2)


## Un bouton plein, son texte centré (rapetissé s'il le faut) ; `fond` : rouge, sombre, vert, ou pâli.
func _bouton(r: Rect2, txt: String, fond: Color, encre := Paddock.PC_CREME, coche := false) -> void:
	Style.biseau(self, r, fond)
	var f := 18 if tel else 22
	var place := r.size.x - 24 - (30 if coche else 0)
	while f > 11 and Style.largeur(txt, f) > place: f -= 1
	var lw := Style.largeur(txt, f)
	var x := r.get_center().x - (lw + (30 if coche else 0)) / 2
	Style.texte(self, txt, Vector2(x, r.get_center().y + f * 0.36), f, encre)
	if coche: Tel.coche(self, Vector2(x + lw + 18, r.get_center().y), encre, f * 0.42)


## Le dessin d'une voiture de rallye (images/vignettes), au mieux dans `r`.
func _dessin(id: String, r: Rect2) -> void:
	var tex := Style.tex("res://images/vignettes/%s-0.png" % id)
	if tex == null: return
	var e := minf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
	var t := Vector2(tex.get_width(), tex.get_height()) * e
	draw_texture_rect(tex, Rect2(r.position + (r.size - t) / 2, t), false)


## ‹ (d = -1) ou › (d = 1), centré sur `c`.
func _chevron(c: Vector2, d: int, taille: float, couleur: Color) -> void:
	var a := taille * 0.45 * d
	draw_polyline(PackedVector2Array([c + Vector2(-a, -taille), c + Vector2(a, 0), c + Vector2(-a, taille)]), couleur, 3.0, true)


func _lignes(t: String, f: int, w: float) -> Array:
	var out := []
	var ligne := ""
	for mot in t.split(" "):
		var essai: String = mot if ligne == "" else ligne + " " + mot
		if Style.largeur(essai, f) > w and ligne != "":
			out.append(ligne)
			ligne = mot
		else: ligne = essai
	if ligne != "": out.append(ligne)
	return out


## Le texte en une ligne, rapetissé jusqu'à `fMin` s'il ne tient pas dans `w`.
func _ajuste(t: String, f: int, w: float, fMin := 11) -> int:
	while f > fMin and Style.largeur(t, f) > w: f -= 1
	return f


func _km(v: float) -> String:
	var t := "%.1f km" % v
	return t.replace(".", ",") if Textes.langue() == "fr" else t


## La case JOUR / NUIT, DÉGÂTS ou ASSISTANCE : son nom au-dessus, sa valeur dessous ; touchée, elle change.
func _case(r: Rect2, nom: String, valeur: String, fond: Color, encre: Color, action: Callable) -> void:
	draw_rect(r, fond)
	draw_rect(r, Paddock.PC_BORD, false, 1.5)
	var f1 := 11 if tel else 13
	var f2 := _ajuste(valeur, 17 if tel else 21, r.size.x - 12)
	Style.texte(self, nom, Vector2(r.position.x, r.position.y + 8 + f1), f1, Color(encre, 0.75), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	Style.texte(self, valeur, Vector2(r.position.x, r.end.y - 12), f2, encre, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	if _libre(): zones.append([r, action])


# ---------- l'entrée : ouvrir une table, ou rejoindre celle d'un ami ----------

func _entree() -> float:
	var marge := 14.0 if tel else 24.0
	var w := W - 2 * marge if tel else minf(640.0, W - 2 * marge)
	var x := (W - w) / 2
	var y := hb + (14.0 if tel else 26.0)
	var p := 16.0 if tel else 26.0                     # le retrait du texte dans la carte
	var fT := 22 if tel else 30
	var fI := 13 if tel else 16
	var hI := fI + 6.0
	var intro := _lignes(Textes.t("rallyNetIntro"), fI, w - 2 * p)
	var message := ""
	if not net.available(): message = Textes.t("netOff")
	elif net.busy: message = Textes.t("netWait")
	elif not net.reprise.is_empty(): message = net.messageReprise()
	elif net.error != "": message = Textes.netErreur(net.error)
	var lm := _lignes(message, fI, w - 2 * p)
	var hImg := 120.0 if tel else 150.0
	var hBtn := 54.0 if tel else 60.0
	var h := 10 + hImg + 8 + fT + 14 + intro.size() * hI + 18 + hBtn + 26 + 16 + hBtn + 14 + lm.size() * hI + 10
	var r := Rect2(x, y, w, h)
	_carte(r)
	_dessin(Catalogue.rallyeChoisi(App.reglages), Rect2(x + p, y + 10, w - 2 * p, hImg))
	var yy := y + 10 + hImg + 8 + fT
	Style.texte(self, Textes.t("rallyNetTitle"), Vector2(x, yy), _ajuste(Textes.t("rallyNetTitle"), fT, w - 2 * p), Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_CENTER, w)
	yy += 14
	for l in intro:
		yy += hI
		Style.texte(self, l, Vector2(x + p, yy - 5), fI, Paddock.PC_MUET)
	yy += 18
	var reprise := not net.reprise.is_empty()
	var actif := net.available() and not net.busy and not reprise
	var bo := Rect2(x + p, yy, w - 2 * p, hBtn)
	_bouton(bo, Textes.t("createTable"), Paddock.PC_ROUGE if actif else Color(Paddock.PC_ROUGE, 0.35))
	if actif: zones.append([bo, func(): _ouvre(true)])
	yy += hBtn + 26
	var fC := 12 if tel else 14
	Style.texte(self, Textes.t("tableCode"), Vector2(x + p, yy), fC, Paddock.PC_MUET)
	yy += 10
	var wCode := (w - 2 * p) * 0.48
	_rectCode = Rect2(x + p, yy, wCode, hBtn)
	var bj := Rect2(x + p + wCode + 10, yy, w - 2 * p - wCode - 10, hBtn)
	_bouton(bj, Textes.t("joinTable"), Style.NUIT_PLEINE if actif else Color(Style.NUIT_PLEINE, 0.35))
	if actif: zones.append([bj, func(): _ouvre(false)])
	yy += hBtn + 14
	var cm := Paddock.PC_ROUGE if net.error != "" and not net.busy and not reprise else Paddock.PC_MUET
	for l in lm:
		yy += hI
		Style.texte(self, l, Vector2(x + p, yy - 5), fI, cm)
	# pendant une reprise : l'abandonner
	if reprise:
		var ba := Rect2(x + p, r.end.y + 12, w - 2 * p, hBtn * 0.8)
		_bouton(ba, Textes.t("leaveTable"), Style.NUIT_PLEINE)
		zones.append([ba, func(): net.leave(); queue_redraw()])
		return ba.end.y + 16
	return r.end.y + 16


# ---------- la table ----------

func _table() -> float:
	_rectCode = Rect2()
	var marge := 14.0 if tel else 24.0
	var y0 := hb + (12.0 if tel else 20.0)
	var p := _programme()
	var avecClassement := enCours(p) or not (p.get("temps", {}) as Dictionary).is_empty()
	# (pendant un rallye, sa voiture ne change plus, mais son frein et ses pneus si : sa carte reste, sauf à
	# qui regarde ; les pneus de la prochaine spéciale dessous)
	var voiture := not enCours(p) or not _regarde()
	var pneus := not _regarde() and not _prochaine().is_empty()
	if tel:
		var w := W - 2 * marge
		var y := _carteEpreuve(marge, y0, w) + 12
		y = _carteOptions(marge, y, w) + 12
		if avecClassement: y = _carteClassement(marge, y, w) + 12
		y = _cartePilotes(marge, y, w) + 12
		if voiture: y = _carteVoiture(marge, y, w) + 12
		if pneus: y = _cartePneus(marge, y, w) + 12
		return y
	var wg := clampf((W - 3 * marge) * 0.4, 320.0, 480.0)
	var xd := 2 * marge + wg
	var wd := W - marge - xd
	var yg := _cartePilotes(marge, y0, wg) + 16
	if voiture: yg = _carteVoiture(marge, yg, wg) + 16
	if pneus: yg = _cartePneus(marge, yg, wg) + 16
	var yd := _carteEpreuve(xd, y0, wd) + 16
	yd = _carteOptions(xd, yd, wd) + 16
	if avecClassement:
		if yg <= yd: yg = _carteClassement(marge, yg, wg) + 16
		else: yd = _carteClassement(xd, yd, wd) + 16
	return maxf(yg, yd)


## Les pilotes : la voiture, le nom (toi en rouge), l'hôte, prêt ou non.
func _cartePilotes(x: float, y: float, w: float) -> float:
	var m := _pilotes()
	var hEnt := 40.0 if tel else 46.0
	var hl := 46.0 if tel else 54.0
	var seul := m.size() < 2
	var specs := _spectateurs()
	var h := hEnt + m.size() * hl + (36.0 if seul else 0.0) + (30.0 if specs.size() else 0.0) + 8
	var r := Rect2(x, y, w, h)
	_carte(r)
	var fE := 15 if tel else 19
	Style.texte(self, Textes.t("rallyDrivers", [m.size(), Net.NET_SEATS]), Vector2(x + 14, y + hEnt * 0.5 + fE * 0.36), fE, Paddock.PC_ENCRE)
	draw_line(Vector2(x + 6, y + hEnt), Vector2(x + w - 6, y + hEnt), Paddock.PC_BORD, 1.5)
	var fN := 15 if tel else 19
	var fP := 12 if tel else 14
	for i in m.size():
		var q: Dictionary = m[i]
		var yy := y + hEnt + i * hl
		var ligne := Rect2(x + 4, yy + 2, w - 8, hl - 4)
		if q.isMe: draw_rect(ligne, Color(Paddock.PC_ROUGE, 0.08))
		var modele := String(q.car.get("modelId", "")) if q.car is Dictionary else ""
		var wImg := hl * 1.45
		_dessin(modele, Rect2(x + 10, yy + 4, wImg, hl - 8))
		var xn := x + 10 + wImg + 10
		var pret := bool(q.ready)
		var txtPret := Textes.t("ready") if pret else Textes.t("notReady")
		var wPret := Style.largeur(txtPret, fP) + (22 if pret else 0)
		var place := x + w - 14 - wPret - 10 - xn
		var hote := String(q._label).begins_with("0-")
		var etiquettes := []
		if hote: etiquettes.append(Textes.t("hostTag"))
		if q.isMe: etiquettes.append(Textes.t("youTag"))
		var cy := ligne.get_center().y
		Style.texte(self, String(q.name), Vector2(xn, cy - (1 if tel else 2)), _ajuste(String(q.name), fN, place), Paddock.PC_ROUGE if q.isMe else Paddock.PC_ENCRE)
		var sous := String(Catalogue.voiture(modele).get("nom", "")) if modele != "" else ""
		if etiquettes.size(): sous = " · ".join(etiquettes) + ("  —  " + sous if sous != "" else "")
		Style.texte(self, sous, Vector2(xn, cy + (14 if tel else 18)), 11 if tel else 13, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT, place)
		var xp := x + w - 14 - wPret
		Style.texte(self, txtPret, Vector2(xp, cy + fP * 0.36), fP, Style.VERT if pret else Paddock.PC_MUET)
		if pret: Tel.coche(self, Vector2(x + w - 22, cy), Style.VERT, 6.0)
	var yb := r.end.y
	if specs.size():
		var noms := ", ".join(specs.map(func(q): return String(q.name) + (" (" + Textes.t("youTag") + ")" if q.isMe else "")))
		var t := Textes.t("rallySpectators", noms)
		Style.texte(self, t, Vector2(x + 14, yb - 16), _ajuste(t, 13 if tel else 15, w - 28), Paddock.PC_MUET)
		yb -= 30
	if seul:
		var t := Textes.t("rallyShareCode", net.code)
		Style.texte(self, t, Vector2(x + 14, yb - 16), _ajuste(t, 13 if tel else 15, w - 28), Paddock.PC_MUET)
	return r.end.y


## Ta voiture : son dessin, son nom, ‹ › pour en changer (pas pendant un rallye) ; dessous, FREIN et PNEUS,
## comme au garage (ReglagesRallye.boutons), et ce que fait le dernier changé.
func _carteVoiture(x: float, y: float, w: float) -> float:
	var bloque := enCours(_programme())
	# (à l'ordinateur, moins haute qu'avant les réglages : à deux pilotes, la carte des pneus tient encore
	# au-dessus de la barre du bas)
	var h := 132.0
	var fD := 11 if tel else 13
	var hR := ReglagesRallye.hauteur(fD, tel)
	var r := Rect2(x, y, w, h + hR + 10)
	_carte(r)
	var fE := 12 if tel else 14
	Style.texte(self, Textes.t("rallyYourCar"), Vector2(x + 14, y + 22), fE, Paddock.PC_MUET)
	if bloque: Style.texte(self, Textes.t("rallyCarKept"), Vector2(x + 14, y + 22), 11 if tel else 13, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_RIGHT, w - 28)
	var id := Catalogue.rallyeChoisi(App.reglages)
	var mine = net.mine.get("car")
	if bloque and mine is Dictionary: id = String(mine.get("modelId", id))
	# (sa catégorie, en haut à droite ; ‹ › passent d'une voiture à l'autre dans l'ordre du garage)
	if not bloque: Style.texte(self, Textes.t("rallyCat_" + String(Catalogue.voiture(id).get("categorie", "horsSerie"))), Vector2(x + 14, y + 22), 11 if tel else 13, Paddock.PC_ROUGE, HORIZONTAL_ALIGNMENT_RIGHT, w - 28)
	_dessin(id, Rect2(x + 56, y + 28, w - 112, h - 62))
	var nom := String(Catalogue.voiture(id).get("nom", id))
	var fN := _ajuste(nom, 16 if tel else 19, w - 112)
	Style.texte(self, nom, Vector2(x, y + h - 14), fN, Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_CENTER, w)
	if not bloque and net.state == "lobby":
		for d in [-1, 1]:
			var zr := Rect2(x if d < 0 else x + w - 52, y + 28, 52, h - 36)
			_chevron(zr.get_center(), d, 13.0, Paddock.PC_ROUGE)
			zones.append([zr, _voiture.bind(d)])
	for b in ReglagesRallye.boutons(self, Rect2(x + 14, y + h, w - 28, hR), fD, tel, _aide):
		if net.state == "lobby": zones.append([b[0], _changeReglage.bind(b[1])])
	return r.end.y


## LES PNEUS DE LA PROCHAINE SPÉCIALE, comme à l'assistance (ReglagesRallye.carte) : la part de chaque
## surface, sa bande, les trois pneus et leur adhérence sur elle ; toucher un pneu le choisit (P : le suivant).
func _cartePneus(x: float, y: float, w: float) -> float:
	var pr := _prochaine()
	var S := Rallye.infoSpeciale(String(pr[1]))
	var r := Rect2(x, y, w, ReglagesRallye.hauteurCarte(S, int(pr[0]), w, tel))
	for o in ReglagesRallye.carte(self, r, S, int(pr[0]), tel):
		if net.state == "lobby": zones.append([o[0], _choisitPneus.bind(o[1])])
	return r.end.y


## L'épreuve : RALLYE COMPLET ou SPÉCIALES AU CHOIX ; le rallye et ses spéciales, ou les spéciales choisies.
func _carteEpreuve(x: float, y: float, w: float) -> float:
	var r := _rallye()
	var p := _programme()
	var bloque := enCours(p)
	var libre := _libre()
	var complet := String(r.get("format", "complet")) == "complet"
	var ids := RallyeTable.speciales(r)
	var hEnt := 40.0 if tel else 46.0
	var hSeg := 42.0 if tel else 46.0
	var hl := 24.0 if tel else 28.0
	var hR := 96.0 if tel else 112.0
	var note := ""
	if bloque: note = Textes.t("rallyLocked")
	elif not net.creator: note = Textes.t("rallyHostPicks")
	var fNote := 11 if tel else 13
	var lignesNote := _lignes(note, fNote, w - 28) if note != "" else []
	var ajout := libre and not complet and ids.size() < MAX_SPECIALES
	var hCorps := 0.0
	if complet: hCorps = hR + 8 + ids.size() * hl
	else: hCorps = maxi(1, ids.size()) * hl + (48.0 if ajout else 0.0)
	var h := hEnt + 10 + hSeg + 10 + hCorps + 10 + lignesNote.size() * (fNote + 5) + (6 if note != "" else 0)
	var rc := Rect2(x, y, w, h)
	_carte(rc)
	var fE := 15 if tel else 19
	Style.texte(self, Textes.t("rallyEvent"), Vector2(x + 14, y + hEnt * 0.5 + fE * 0.36), fE, Paddock.PC_ENCRE)
	var droite := ""
	if bloque: droite = Textes.t("rallyInProgress", [int(p.get("index", 0)) + 1, (p.get("manches", []) as Array).size()])
	else: droite = (Textes.t("rallyStages", ids.size()) if ids.size() != 1 else Textes.t("rallyStage", 1)) + " · " + _km(RallyeTable.km(r))
	var fD := 12 if tel else 14
	Style.texte(self, droite, Vector2(x + 14, y + hEnt * 0.5 + fD * 0.36), fD, Paddock.PC_ROUGE if bloque else Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_RIGHT, w - 28)
	draw_line(Vector2(x + 6, y + hEnt), Vector2(x + w - 6, y + hEnt), Paddock.PC_BORD, 1.5)
	# le format, en deux boutons côte à côte
	var yy := y + hEnt + 10
	var ws := (w - 28 - 8) / 2
	for j in 2:
		var choisi := (j == 0) == complet
		var rs := Rect2(x + 14 + j * (ws + 8), yy, ws, hSeg)
		var txt := Textes.t("rallyFull") if j == 0 else Textes.t("rallyPick")
		if choisi: _bouton(rs, txt, Paddock.PC_ROUGE)
		else:
			draw_rect(rs, Color(0, 0, 0, 0.03))
			draw_rect(rs, Paddock.PC_BORD, false, 1.5)
			var f := _ajuste(txt, 16 if tel else 19, ws - 20)
			Style.texte(self, txt, Vector2(rs.position.x, rs.get_center().y + f * 0.36), f, Paddock.PC_ENCRE if libre else Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_CENTER, ws)
			var fmt := "complet" if j == 0 else "choix"
			if libre: zones.append([rs, func(): regle({ format = fmt })])
	yy += hSeg + 10
	var fL := 13 if tel else 15
	if complet:
		# le rallye : sa carte, son nom, son pays et sa route ; ‹ › et le toucher pour en changer
		var R := Rallye.rallyeDe(String(ids[0])) if ids.size() else {}
		var rr := Rect2(x + 14, yy, w - 28, hR)
		draw_rect(rr, Color(0, 0, 0, 0.03))
		draw_rect(rr, Paddock.PC_BORD, false, 1.5)
		if not R.is_empty():
			var c: Array = ChoixSpeciale.COULEURS.get(String(R.get("decor", "foret")), ChoixSpeciale.COULEURS["foret"])
			var carre := Rect2(rr.position + Vector2(6, 6), Vector2(hR - 12, hR - 12))
			draw_rect(carre, c[0])
			if bool(r.get("nuit", false)): draw_rect(carre, Color("#1a2238", 0.6))
			ChoixSpeciale.carteDesSpeciales(self, R, carre.grow(-6), c[1])
			var xt := carre.end.x + 12
			var wFl := 44.0 if libre else 0.0
			var place := rr.end.x - 8 - 2 * wFl - xt
			var nom := Rallye.nomRallye(R)
			Style.texte(self, nom, Vector2(xt, rr.position.y + (30 if tel else 36)), _ajuste(nom, 20 if tel else 26, place, 13), Paddock.PC_ENCRE)
			var pays := Rallye.paysRallye(R)
			var lieu := _lignes(Rallye.lieuRallye(R), 11 if tel else 13, place)
			if pays != "": Style.texte(self, pays.to_upper(), Vector2(xt, rr.position.y + (48 if tel else 58)), 11 if tel else 13, Paddock.PC_ROUGE, HORIZONTAL_ALIGNMENT_LEFT, place)
			for j in mini(2, lieu.size()):
				Style.texte(self, lieu[j], Vector2(xt, rr.position.y + (66 if tel else 80) + j * (14 if tel else 17)), 11 if tel else 13, Paddock.PC_MUET)
			if libre:
				for d in [-1, 1]:
					var zf := Rect2(rr.end.x - 2 * wFl + (0 if d < 0 else wFl), rr.position.y, wFl, hR)
					_chevron(zf.get_center(), d, 12.0, Paddock.PC_ROUGE)
					zones.append([zf, _rallyeDecale.bind(d)])
				zones.append([Rect2(rr.position, Vector2(rr.size.x - 2 * wFl, hR)), _ouvreChoix.bind("rallye")])
		yy += hR + 8
	# la liste des spéciales : ES n, le nom (et son rallye, au choix), les kilomètres ; ✕ pour en retirer une
	for j in ids.size():
		var id := String(ids[j])
		var rl := Rect2(x + 14, yy + j * hl, w - 28, hl)
		if j % 2 == 0: draw_rect(rl, Color(0, 0, 0, 0.035))
		var cy := rl.get_center().y + fL * 0.36
		var es := Textes.t("stageNum", j + 1)
		Style.texte(self, es, Vector2(rl.position.x + 6, cy), fL, Paddock.PC_ROUGE)
		var xn := rl.position.x + 6 + (44.0 if tel else 56.0)
		var wKm := Style.largeur("00,0 km", fL) + 6
		var wX := 30.0 if libre and not complet else 0.0
		var placeNom := rl.end.x - wX - wKm - 8 - xn
		var nom := Rallye.nomSpeciale(id)
		if not complet:
			var Rj := Rallye.rallyeDe(id)
			if not Rj.is_empty(): nom += "  ·  " + Rallye.nomRallye(Rj)
		Style.texte(self, nom, Vector2(xn, cy), _ajuste(nom, fL, placeNom, 10), Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_LEFT, placeNom)
		Style.texte(self, _km(float(Rallye.infoSpeciale(id).get("km", 0.0))), Vector2(rl.end.x - wX - wKm - 4, cy), fL, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_RIGHT, wKm)
		if wX > 0:
			var zx := Rect2(rl.end.x - wX, rl.position.y, wX, hl)
			var cx := zx.get_center()
			var e := 5.0
			draw_line(cx + Vector2(-e, -e), cx + Vector2(e, e), Paddock.PC_ROUGE, 2.5)
			draw_line(cx + Vector2(-e, e), cx + Vector2(e, -e), Paddock.PC_ROUGE, 2.5)
			zones.append([zx, _retire.bind(j)])
	if not complet:
		if ids.is_empty():
			Style.texte(self, Textes.t("rallyNoStage"), Vector2(x + 20, yy + hl * 0.5 + fL * 0.36), fL, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT, w - 40)
		if ajout:
			var ra := Rect2(x + 14, yy + maxi(1, ids.size()) * hl + 8, w - 28, 40)
			draw_rect(ra, Color(Paddock.PC_ROUGE, 0.08))
			draw_rect(ra, Paddock.PC_ROUGE, false, 2)
			var fa := 15 if tel else 18
			Style.texte(self, Textes.t("rallyAddStage"), Vector2(ra.position.x, ra.get_center().y + fa * 0.36), fa, Paddock.PC_ROUGE, HORIZONTAL_ALIGNMENT_CENTER, ra.size.x)
			zones.append([ra, _ouvreChoix.bind("speciale")])
	var yn := rc.end.y - 8 - (lignesNote.size() - 1) * (fNote + 5)
	for l in lignesNote:
		Style.texte(self, l, Vector2(x + 14, yn), fNote, Paddock.PC_ROUGE if bloque else Paddock.PC_MUET)
		yn += fNote + 5
	return rc.end.y


## JOUR / NUIT, DÉGÂTS, ASSISTANCE (l'assistance n'a lieu qu'avec les dégâts).
func _carteOptions(x: float, y: float, w: float) -> float:
	var r := _rallye()
	var h := 72.0 if tel else 80.0
	var rc := Rect2(x, y, w, h)
	_carte(rc)
	var wc := (w - 24 - 16) / 3
	var hc := h - 20
	var nuit := bool(r.get("nuit", false))
	var degats := bool(r.get("degats", true))
	var assistance := bool(r.get("assistance", true)) and degats
	var c0 := Rect2(x + 12, y + 10, wc, hc)
	_case(c0, Textes.t("rallyWhen"), Textes.t("rallyNight") if nuit else Textes.t("rallyDay"),
		Color("#1a2238") if nuit else Style.LIGNE_JAUNE, Paddock.PC_CREME if nuit else Color("#2a2200"), _bascule.bind("nuit"))
	var c1 := Rect2(c0.end.x + 8, y + 10, wc, hc)
	_case(c1, Textes.t("rallyDamage"), Textes.t("rallyYes") if degats else Textes.t("rallyNo"),
		Paddock.PC_ROUGE if degats else Color(0, 0, 0, 0.03), Paddock.PC_CREME if degats else Paddock.PC_MUET, _bascule.bind("degats"))
	var c2 := Rect2(c1.end.x + 8, y + 10, wc, hc)
	if degats:
		_case(c2, Textes.t("rallyService"), Textes.t("rallyYes") if assistance else Textes.t("rallyNo"),
			Paddock.PC_ROUGE if assistance else Color(0, 0, 0, 0.03), Paddock.PC_CREME if assistance else Paddock.PC_MUET, _bascule.bind("assistance"))
	else:
		draw_rect(c2, Color(0, 0, 0, 0.03))
		draw_rect(c2, Color(Paddock.PC_BORD, 0.5), false, 1.5)
		var f1 := 11 if tel else 13
		Style.texte(self, Textes.t("rallyService"), Vector2(c2.position.x, c2.position.y + 8 + f1), f1, Color(Paddock.PC_MUET, 0.6), HORIZONTAL_ALIGNMENT_CENTER, c2.size.x)
		Style.texte(self, "—", Vector2(c2.position.x, c2.end.y - 12), 17 if tel else 21, Color(Paddock.PC_MUET, 0.6), HORIZONTAL_ALIGNMENT_CENTER, c2.size.x)
	return rc.end.y


## Le rallye en cours (ou fini) : après quelle spéciale, le classement aux temps cumulés ; l'hôte peut
## l'arrêter.
func _carteClassement(x: float, y: float, w: float) -> float:
	var p := _programme()
	var l := RallyeTable.classe(p, net.pid)
	var fini := RallyeTable.fini(p)
	var arret := net.creator and enCours(p)
	var hEnt := 40.0 if tel else 46.0
	var hl := 30.0 if tel else 34.0
	var h := hEnt + maxi(1, l.size()) * hl + 10 + (48.0 if arret else 0.0)
	var rc := Rect2(x, y, w, h)
	_carte(rc)
	var n := (p.get("manches", []) as Array).size()
	var titre := Textes.t("rallyFinal") if fini else Textes.t("rallyAfter", [int(p.get("faites", 0)), n])
	var fE := 15 if tel else 19
	Style.texte(self, titre, Vector2(x + 14, y + hEnt * 0.5 + fE * 0.36), _ajuste(titre, fE, w - 28), Paddock.PC_ENCRE)
	draw_line(Vector2(x + 6, y + hEnt), Vector2(x + w - 6, y + hEnt), Paddock.PC_BORD, 1.5)
	var fL := 14 if tel else 17
	if l.is_empty():
		Style.texte(self, Textes.t("stageNoRecord"), Vector2(x + 14, y + hEnt + hl * 0.5 + fL * 0.36), fL, Paddock.PC_MUET)
	var tete := float(l[0].total) if l.size() else 0.0
	var wT := Style.largeur("00:00.000", fL) + 8
	for i in l.size():
		var q: Dictionary = l[i]
		var yy := y + hEnt + i * hl
		var ligne := Rect2(x + 4, yy + 2, w - 8, hl - 4)
		if q.joueur: draw_rect(ligne, Color(Paddock.PC_ROUGE, 0.08))
		var cy := ligne.get_center().y + fL * 0.36
		Style.texte(self, str(i + 1), Vector2(x + 12, cy), fL, Paddock.PC_ROUGE if i == 0 else Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_CENTER, 22)
		var place := w - 40 - 2 * wT - 20
		Style.texte(self, String(q.nom), Vector2(x + 42, cy), _ajuste(String(q.nom), fL, place), Paddock.PC_ROUGE if q.joueur else Paddock.PC_ENCRE)
		Style.texte(self, Style.temps(float(q.total)), Vector2(x + w - 14 - 2 * wT, cy), fL, Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_RIGHT, wT)
		if i > 0: Style.texte(self, "+" + Style.temps(float(q.total) - tete), Vector2(x + w - 14 - wT, cy), fL - 1, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_RIGHT, wT)
	if arret:
		var ra := Rect2(x + 14, rc.end.y - 48, w - 28, 38)
		_bouton(ra, Textes.t("rallyStop"), Style.NUIT_PLEINE)
		zones.append([ra, _arrete])
	return rc.end.y


## La barre du bas : où on en est, et PRÊT (les invités) ou DÉPART ! (l'hôte).
func _bas() -> void:
	var r := Rect2(0, H - hBas, W, hBas)
	draw_rect(r, Paddock.PC_CREME)
	draw_line(r.position, Vector2(W, r.position.y), Paddock.PC_BORD, 2)
	var statut := _statut()
	var bouton := Rect2()
	if tel: bouton = Rect2(14, H - 14 - 60, W - 28, 60)
	else: bouton = Rect2(W - 24 - 320, r.position.y + 14, 320, hBas - 28)
	if net.creator:
		var ok := net.state == "lobby" and net.canStart()
		_bouton(bouton, Textes.t("startRace"), Paddock.PC_ROUGE if ok else Color(Paddock.PC_ROUGE, 0.35))
		if ok: fixes.append([bouton, _depart])
	elif net.state == "lobby" and _regarde():
		# le spectateur : PILOTER, pour reprendre une place sur la grille
		_bouton(bouton, Textes.t("rallyDrive"), Paddock.PC_ROUGE)
		fixes.append([bouton, _basculeRegarde])
	elif net.state == "lobby":
		# REGARDER à gauche de PRÊT (debout : les deux sur la même ligne)
		var br := Rect2()
		if tel:
			br = Rect2(bouton.position, Vector2(bouton.size.x * 0.38 - 5, bouton.size.y))
			bouton = Rect2(bouton.position.x + bouton.size.x * 0.38 + 5, bouton.position.y, bouton.size.x * 0.62 - 5, bouton.size.y)
		else:
			br = Rect2(bouton.position.x - 14 - 200, bouton.position.y, 200, bouton.size.y)
		_bouton(br, Textes.t("rallyWatch"), Style.NUIT_PLEINE)
		fixes.append([br, _basculeRegarde])
		var pret := bool(net.mine.get("ready", false))
		_bouton(bouton, Textes.t("ready"), Style.VERT if pret else Paddock.PC_ROUGE, Paddock.PC_CREME, pret)
		fixes.append([bouton, _pret])
	var f := 12 if tel else 15
	if tel:
		Style.texte(self, statut, Vector2(14, r.position.y + 24), _ajuste(statut, f, W - 28, 10), Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_CENTER, W - 28)
	else:
		var place := bouton.position.x - 24 - 24 - (214.0 if not net.creator and net.state == "lobby" and not _regarde() else 0.0)
		var l := _lignes(statut, f, place)
		var y := r.get_center().y - (l.size() - 1) * (f + 5) * 0.5 + f * 0.36
		for t in l:
			Style.texte(self, t, Vector2(24, y), f, Paddock.PC_MUET)
			y += f + 5


func _statut() -> String:
	var rep := net.messageReprise()
	if rep != "": return rep
	var avis := net.messageAvis()
	if avis != "": return avis
	if net.state != "lobby": return Textes.t("netWait")
	var t := net.settings()
	var p := _programme()
	var m := _pilotes()
	if not net.creator:
		if _regarde(): return Textes.t("rallyWatching")
		# une spéciale court déjà sans lui : il peut la regarder, ou attendre la suivante
		if int(t.get("go", 0)) != 0: return Textes.t("rallyRunning")
		return Textes.t("rallyWaitHost") if bool(net.mine.get("ready", false)) else Textes.t("rallyGuestHint")
	if net.canStart(): return Textes.t("rallyGo")
	if m.size() < 2: return Textes.t("rallyShareCode", net.code)
	if RallyeTable.speciales(_rallye()).is_empty(): return Textes.t("rallyNoStage")
	if enCours(p) and p.get("pilotes", []) != m.map(func(x): return [x.pid, x.car]): return Textes.t("rallyGridChanged")
	if not net.grilleCompatible(t) or m.any(func(x): return int(x.q.get("protocol", 0)) != Net.DRIVE_PROTOCOL): return Textes.t("reloadAll")
	return Textes.t("startWhenReady")


# ---------- le doigt, la souris, le clavier ----------

func _touche(p: Vector2) -> void:
	if retour.has_point(p):
		_retour()
		return
	for z in fixes:
		if z[0].has_point(p):
			z[1].call()
			return
	if p.y < hb or p.y > H - hBas: return
	var q := p + Vector2(0, defile)
	for z in zones:
		if z[0].has_point(q):
			z[1].call()
			return


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_DOWN or e.button_index == MOUSE_BUTTON_WHEEL_UP):
		_elan = 0.0
		_defile(60.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0)
		accept_event()
	elif e is InputEventScreenTouch:
		accept_event()
		if e.pressed:
			_elan = 0.0
			_doigt = { depart = e.position, glisse = false, t = Time.get_ticks_usec(), v = 0.0 }
		elif not _doigt.is_empty():
			var d := _doigt
			_doigt = {}
			if d.glisse:
				_elan = float(d.v) if Time.get_ticks_usec() - int(d.t) < 100000 else 0.0
				set_process(_elan != 0.0)
			else:
				if code.has_focus(): code.release_focus()
				_touche(e.position / k)
	elif e is InputEventScreenDrag and not _doigt.is_empty():
		accept_event()
		if not _doigt.glisse and (e.position - _doigt.depart).length() < 8.0 * k: return
		_doigt.glisse = true
		var maintenant := Time.get_ticks_usec()
		var dt := maxf(0.004, (maintenant - int(_doigt.t)) / 1e6)
		_doigt.t = maintenant
		_doigt.v = lerpf(float(_doigt.v), -e.relative.y / k / dt, 0.6)
		_defile(-e.relative.y / k)


func _defile(d: float) -> void:
	var avant := defile
	defile = clampf(defile + d, 0.0, defileMax)
	if defile != avant: queue_redraw()
	elif d != 0.0: _elan = 0.0


func _process(dt: float) -> void:
	if _elan == 0.0:
		set_process(false)
		return
	_defile(_elan * dt)
	_elan *= pow(0.135, dt)
	if absf(_elan) < 20: _elan = 0.0


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_retour()
		return
	if net.state == "off":
		if e.is_action_pressed("ui_accept") and not code.has_focus():
			get_viewport().set_input_as_handled()
			_ouvre(true)
		return
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_F or e.keycode == KEY_P):
		_changeReglage("frein" if e.keycode == KEY_F else "pneus")
	elif e.is_action_pressed("ui_accept"):
		if net.creator: _depart()
		else: _pret()
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
		if _libre() and String(_rallye().get("format", "complet")) == "complet": _rallyeDecale(-1 if e.is_action_pressed("ui_left") else 1)
	elif e.is_action_pressed("ui_up") or e.is_action_pressed("ui_down"):
		_voiture(-1 if e.is_action_pressed("ui_up") else 1)
	else: return
	get_viewport().set_input_as_handled()
