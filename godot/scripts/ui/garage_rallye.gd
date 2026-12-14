## SLOTLESS RALLY : LE GARAGE, PUIS LE CLASSEMENT DU RALLYE COMPLET (Bruno : « tu m'amélioreras les menus
## comme avant »). Les deux écrans de Bruno, dessinés comme le choix des rallyes (ChoixSpeciale) : la barre
## du titre et son retour, le papier crème, les cartes au cadre rouge, à l'échelle d'un téléphone de 390
## points debout ou d'un écran de 720 de haut.
## LE GARAGE (App.aller("garageRallye")) : la voiture choisie en grand — sa catégorie, son dessin, son nom, sa
## transmission, son empattement, et quatre barres (vitesse, accélération, freinage, adhérence) qui la
## comparent aux autres voitures de rallye —, puis toutes les voitures en cartes, rangées par catégorie (Bruno :
## « tu peux me faire des catégories pour les voitures ? » ; Catalogue.CATEGORIES_RALLYE : les historiques, le
## groupe B, le groupe A et les World Rally Cars, les hors-série), chacune sous son bandeau. Toucher une carte la
## choisit ; la retoucher, ou le bouton rouge (Entrée), mène aux rallyes (rallye complet) ou aux spéciales
## (contre-la-montre). Au clavier, les flèches vont de carte en carte (haut et bas : la plus proche de la
## rangée voisine, d'une catégorie à l'autre).
## LE CLASSEMENT (App.aller("classementRallye"), après chaque spéciale d'un rallye complet,
## App.epreuveRallye) : le rallye, après quelle spéciale ; à l'arrivée, le vainqueur et sa voiture ; puis
## le tableau — la place, le pilote (toi en rouge), sa voiture, son temps de la dernière spéciale, son total,
## l'écart au premier. SPÉCIALE SUIVANTE (Entrée), MENU PRINCIPAL (Échap).
## L'ASSISTANCE (entre deux spéciales, les dégâts en marche ; EpreuveRallye.REPARATIONS) : l'état de la voiture,
## puis AUCUNE, PARTIELLE ou COMPLÈTE avec ce que chacune coûte et ce qu'elle laisse de dégâts, et le total
## (et la place) qu'on aurait après. Les flèches (ou le doigt) choisissent ; SPÉCIALE SUIVANTE la fait.
extends Control

const NUIT_FOND := Color("#1a2238")
const Epreuve := preload("res://scripts/rallye_complet.gd")

var classement := false
var k := 1.0
var W := 390.0
var H := 720.0
var hb := 64.0
var tel := false
var retour := Rect2()
var defile := 0.0
var defileMax := 0.0
var _doigt := {}
var _elan := 0.0
# le garage
var voitures: Array = []
var choix := 0
var cartes: Array[Rect2] = []
var entetes: Array = []           # les bandeaux des catégories : [catégorie, Rect2]
var reglages: Array = []          # les réglages de la fiche (à l'écran) : [Rect2, « frein » ou « pneus »]
var _aide := "pneus"              # le réglage expliqué sous les deux boutons : le dernier changé
var bouton := Rect2()            # CHOISIR LE RALLYE / LA SPÉCIALE
var _voirChoix := false          # au clavier : la page défile jusqu'à la carte choisie
var _bornes := {}                # pour chaque mesure : [le plus petit, le plus grand] des voitures de rallye
# le classement
var boutons: Array = []          # [Rect2, Callable]
var options: Array = []          # l'assistance : [Rect2, niveau]
var pneusOpts: Array = []        # les pneus de la spéciale suivante : [Rect2, pneus]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	set_process(false)
	classement = App.ecranNom == "classementRallye" and App.epreuveRallye != null
	if not classement:
		voitures = Catalogue.voituresDe("rally")
		var id := Catalogue.rallyeChoisi(App.reglages)
		for i in voitures.size():
			if voitures[i].id == id: choix = i
		for m in ["vmax", "accel", "brake", "grip"]:
			var vals := voitures.map(func(v): return float(v.get(m, 0.0)))
			_bornes[m] = [vals.min(), vals.max()]
	resized.connect(queue_redraw)
	grab_focus.call_deferred()


# ---------- le dessin ----------
func _draw() -> void:
	# (l'écran qu'on quitte se dessine parfois une dernière fois, quand l'épreuve est déjà rangée)
	if classement and App.epreuveRallye == null: return
	tel = Tel.actif()
	k = size.x / 390.0 if tel else clampf(size.y / 720.0, 0.75, 2.0)
	W = size.x / k
	H = size.y / k
	hb = 64.0 if tel else 65.0
	draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	draw_rect(Rect2(0, 0, W, H), Paddock.PC_FEUILLE)
	if classement: _classement()
	else: _garage()
	draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	var titre: String = Rallye.nomRallye(App.epreuveRallye.rallye) if classement else Textes.t("garageTitle")
	if tel: BarreTitre.tel(self, Rect2(0, 0, W, hb), titre)
	else: BarreTitre.pc(self, Rect2(0, 0, W, hb), titre)
	retour = Rect2(0, 0, 73 if tel else 119, hb)
	if tel:
		BarreTitre.fleche(self, Vector2(21.5, 33), Vector2(12.5, 33), BarreTitre.TEXTE, 1.4, 3.5)
		Style.texte(self, Textes.t("backWord").to_upper(), Vector2(24, 37.3), 14, BarreTitre.TEXTE)
	else:
		BarreTitre.fleche(self, Vector2(36, 34), Vector2(20, 34), BarreTitre.TEXTE, 2.0, 5.0)
		Style.texte(self, Textes.t("backWord").to_upper(), Vector2(40, 42), 22, BarreTitre.TEXTE)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _carte(r: Rect2, selection := false) -> void:
	draw_rect(r, Paddock.PC_CREME)
	draw_rect(r, Paddock.PC_ROUGE if selection else Paddock.PC_BORD, false, 3 if selection else 2)
	if selection: draw_rect(Rect2(r.position.x + 2, r.end.y - 6, r.size.x - 4, 4), Paddock.PC_ROUGE)


## Un bouton plein : rouge (le principal) ou sombre, son texte centré, une flèche au bout du principal.
func _bouton(r: Rect2, txt: String, principal: bool) -> void:
	Style.biseau(self, r, Paddock.PC_ROUGE if principal else Style.NUIT_PLEINE)
	var f := 18 if tel else 22
	while f > 11 and Style.largeur(txt, f) > r.size.x - (54 if principal else 24): f -= 1
	var lw := Style.largeur(txt, f)
	var x := r.get_center().x - (lw + (26 if principal else 0)) / 2
	Style.texte(self, txt, Vector2(x, r.get_center().y + f * 0.36), f, Paddock.PC_CREME)
	if principal:
		var y := r.get_center().y
		BarreTitre.fleche(self, Vector2(x + lw + 10, y), Vector2(x + lw + 26, y), Paddock.PC_CREME, 2.0, 5.0)


## Le dessin d'une voiture de rallye (images/vignettes : trois quarts avant), posé sur son ombre, au mieux
## dans `r`.
func _dessin(id: String, r: Rect2, ombre := true) -> void:
	var tex := Style.tex("res://images/vignettes/%s-0.png" % id)
	if tex == null: return
	var e := minf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
	var t := Vector2(tex.get_width(), tex.get_height()) * e
	var o := r.position + (r.size - t) / 2
	if ombre:
		var c := Vector2(o.x + t.x / 2, o.y + t.y * 0.86)
		var pts := PackedVector2Array()
		for j in 24:
			var a := j * TAU / 24
			pts.append(c + Vector2(cos(a) * t.x * 0.44, sin(a) * t.y * 0.08))
		draw_colored_polygon(pts, Color(0, 0, 0, 0.13))
	draw_texture_rect(tex, Rect2(o, t), false)


# ---------- le garage ----------
func _garage() -> void:
	var v: Dictionary = voitures[choix]
	var marge := 14.0 if tel else 24.0
	var groupes := _groupes()
	cartes.clear()
	entetes.clear()
	reglages.clear()
	cartes.resize(voitures.size())
	if tel:
		# debout : la voiture choisie, puis chaque catégorie (son bandeau, ses voitures sur deux colonnes ; la
		# page défile) ; le bouton reste en bas
		var hBas := 84.0
		var fiche := Rect2(marge, hb + marge, W - 2 * marge, 462)
		var cols := 2
		var ecart := 10.0
		var wc := (W - 2 * marge - ecart) / cols
		var hc := 112.0
		var hE := 26.0
		var y := fiche.end.y + 18
		for g in groupes:
			entetes.append([g[0], Rect2(marge, y, W - 2 * marge, hE)])
			y += hE + 8
			for j in g[1].size():
				cartes[g[1][j]] = Rect2(marge + (j % cols) * (wc + ecart), y + (j / cols) * (hc + ecart), wc, hc)
			y += ceili(g[1].size() / float(cols)) * (hc + ecart) + 10
		defileMax = maxf(0.0, y - 20 + marge - (H - hBas))
		_montreChoix(hBas)
		defile = clampf(defile, 0.0, defileMax)
		_fiche(v, Rect2(fiche.position - Vector2(0, defile), fiche.size))
		for e in entetes:
			var r: Rect2 = e[1]
			r.position.y -= defile
			if r.end.y < hb or r.position.y > H - hBas: continue
			_entete(e[0], r)
		for i in voitures.size():
			var r := Rect2(cartes[i].position - Vector2(0, defile), cartes[i].size)
			if r.end.y < hb or r.position.y > H - hBas: continue
			_carteVoiture(i, r)
		# le bas : le bouton
		draw_rect(Rect2(0, H - hBas, W, hBas), Paddock.PC_FEUILLE)
		draw_line(Vector2(0, H - hBas), Vector2(W, H - hBas), Paddock.PC_BORD, 2)
		bouton = Rect2(marge, H - hBas + 14, W - 2 * marge, 54)
		_bouton(bouton, Textes.t("garageToRally" if App.rallyeEntier else "garageToStage"), true)
		if defileMax > 0:
			var hv := H - hb - hBas
			var hp := maxf(30.0, hv * hv / (hv + defileMax))
			draw_rect(Rect2(W - 5, hb + (hv - hp) * defile / defileMax, 3, hp), Color(Paddock.PC_ENCRE, 0.25))
		return
	# à l'ordinateur : la fiche à gauche (son bouton dessous), les catégories à droite (chacune son bandeau et
	# ses cartes ; une colonne de plus si les cartes deviennent trop basses)
	defile = 0.0
	defileMax = 0.0
	var haut := hb + marge
	var lw := clampf(W * 0.42, 380.0, 620.0)
	var fiche := Rect2(marge, haut, lw, H - haut - marge - 70)
	_fiche(v, fiche)
	bouton = Rect2(marge, fiche.end.y + 12, lw, 58)
	_bouton(bouton, Textes.t("garageToRally" if App.rallyeEntier else "garageToStage"), true)
	var x0 := fiche.end.x + 18
	var place := W - marge - x0
	var ecart := 10.0
	var hE := 24.0
	var apresE := 6.0
	var entreG := 12.0
	var cols := clampi(int(place / 190.0), 2, 4)
	var hc := 0.0
	while true:
		var lignes := 0
		for g in groupes: lignes += ceili(g[1].size() / float(cols))
		hc = minf(170.0, (H - haut - marge - groupes.size() * (hE + apresE) - (groupes.size() - 1) * entreG
			- (lignes - groupes.size()) * ecart) / lignes)
		if hc >= 100.0 or cols >= 5: break
		cols += 1
	var wc := (place - (cols - 1) * ecart) / cols
	var y := haut
	for g in groupes:
		entetes.append([g[0], Rect2(x0, y, place, hE)])
		_entete(g[0], entetes[-1][1])
		y += hE + apresE
		for j in g[1].size():
			var r := Rect2(x0 + (j % cols) * (wc + ecart), y + (j / cols) * (hc + ecart), wc, hc)
			cartes[g[1][j]] = r
			_carteVoiture(g[1][j], r)
		y += ceili(g[1].size() / float(cols)) * (hc + ecart) - ecart + entreG


## Les voitures par catégorie (Catalogue.CATEGORIES_RALLYE ; `voitures` y est déjà rangée) : [[catégorie,
## [indices]]…], sans les catégories vides.
func _groupes() -> Array:
	var res := []
	for i in voitures.size():
		var c := String(voitures[i].get("categorie", "horsSerie"))
		if res.is_empty() or res[-1][0] != c: res.append([c, []])
		res[-1][1].append(i)
	return res


## Le bandeau d'une catégorie : son nom dans une pastille rouge, l'époque (ou ce qu'elle rassemble), un trait.
func _entete(cat: String, r: Rect2) -> void:
	var f := 13 if tel else 15
	var nom := Textes.t("rallyCat_" + cat)
	var wp := Style.largeur(nom, f) + 18
	var cy := r.get_center().y
	Style.biseau(self, Rect2(r.position.x, r.position.y, wp, r.size.y), Paddock.PC_ROUGE)
	Style.texte(self, nom, Vector2(r.position.x + 9, cy + f * 0.36), f, Paddock.PC_CREME)
	var fs := 11 if tel else 13
	var sous := Textes.t("rallyCat_" + cat + "_sous")
	var x := r.position.x + wp + 10
	if x + Style.largeur(sous, fs) <= r.end.x:
		Style.texte(self, sous, Vector2(x, cy + fs * 0.36), fs, Paddock.PC_MUET)
		x += Style.largeur(sous, fs) + 10
	if x < r.end.x - 10: draw_line(Vector2(x, cy), Vector2(r.end.x, cy), Paddock.PC_BORD, 1.5)


## La page défile juste assez pour montrer la carte choisie (au téléphone), une fois après un changement.
func _montreChoix(hBas: float) -> void:
	if not _voirChoix or choix >= cartes.size(): return
	_voirChoix = false
	var r := cartes[choix]
	if r.position.y - 10 < defile + hb: defile = r.position.y - 10 - hb
	elif r.end.y + 10 > defile + H - hBas: defile = r.end.y + 10 - (H - hBas)


## La fiche de la voiture choisie : son dessin, son nom, sa transmission et son empattement, ses barres.
func _fiche(v: Dictionary, r: Rect2) -> void:
	_carte(r)
	var m := 14.0 if tel else 20.0
	var hImg := clampf(r.size.y * 0.36, 130.0, 300.0) if not tel else 150.0
	# le sol du studio : une bande plus claire sous la voiture
	var studio := Rect2(r.position.x + 2, r.position.y + 2, r.size.x - 4, hImg)
	draw_rect(studio, Color("#f3e2bd"))
	draw_line(Vector2(studio.position.x, studio.end.y), Vector2(studio.end.x, studio.end.y), Paddock.PC_BORD, 1.5)
	_dessin(String(v.id), Rect2(studio.position + Vector2(m, 6), studio.size - Vector2(2 * m, 10)))
	var x := r.position.x + m
	var place := r.size.x - 2 * m
	var y := studio.end.y + 8
	# sa catégorie, au-dessus du nom
	var fK := 12 if tel else 15
	var kicker := Textes.t("rallyCat_" + String(v.get("categorie", "horsSerie"))) + " · " + Textes.t("rallyCat_" + String(v.get("categorie", "horsSerie")) + "_sous")
	while fK > 10 and Style.largeur(kicker, fK) > place: fK -= 1
	y += fK + 2
	Style.texte(self, kicker, Vector2(x, y), fK, Paddock.PC_ROUGE)
	var fN := 24 if tel else 34
	var nom := String(v.nom).to_upper()
	while fN > 14 and Style.largeur(nom, fN) > place: fN -= 1
	y += fN + 4
	Style.texte(self, nom, Vector2(x, y), fN, Paddock.PC_ENCRE)
	# la transmission, l'empattement
	var av := float(v.get("frontDrive", 0.0))
	var trans := Textes.t("carRwd") if av <= 0.0 else (Textes.t("carFwd") if av >= 1.0 else Textes.t("car4wd", roundi(av * 100)))
	var pastilles := [[trans, Paddock.PC_ENCRE, Paddock.PC_CREME]]
	if v.has("wheelbase"): pastilles.append([Textes.t("carWheelbase", ("%.2f" % float(v.wheelbase)).replace(".", "," if Textes.langue() != "en" else ".")), Color(0, 0, 0, 0.12), Paddock.PC_ENCRE])
	var hp := 22.0 if tel else 26.0
	var fP := 12 if tel else 15
	var xp := x
	y += 10
	for t in pastilles:
		var wp := Style.largeur(t[0], fP) + 16
		if xp + wp > x + place and xp > x:
			xp = x; y += hp + 6
		Style.biseau(self, Rect2(xp, y, wp, hp), t[1])
		Style.texte(self, t[0], Vector2(xp + 8, y + hp * 0.5 + fP * 0.36), fP, t[2])
		xp += wp + 6
	y += hp + (12 if tel else 18)
	# les barres : où elle se place parmi les voitures de rallye (un quart de barre pour la dernière) ; le freinage
	# et les pneus choisis (plus bas) y comptent : le frein, l'accélération
	var R := App.reglages
	# (l'accélération des pneus : là où ils la changent, Rallye.accelPneus)
	var facteurs := { brake = Rallye.frein(R), accel = float(Rallye.accelPneus(Rallye.pneusChoisis(R))[0]) }
	var mesures := [["statSpeed", "vmax"], ["statAccel", "accel"], ["statBrake", "brake"], ["statGrip", "grip"]]
	var fB := 13 if tel else 16
	var hB := 8.0 if tel else 10.0
	var fD := 11 if tel else 13
	var hR := (26.0 if tel else 30.0) + 8 + 2 * (fD + 4)
	var pas := minf((r.end.y - m - hR - y) / mesures.size(), 34.0 if tel else 46.0)
	var lLab := 0.0
	for me in mesures: lLab = maxf(lLab, Style.largeur(Textes.t(me[0]), fB))
	for me in mesures:
		var b: Array = _bornes[me[1]]
		var val := float(v.get(me[1], 0.0)) * float(facteurs.get(me[1], 1.0))
		var f := clampf(0.25 + 0.75 * (val - float(b[0])) / maxf(1e-6, float(b[1]) - float(b[0])), 0.05, 1.0)
		Style.texte(self, Textes.t(me[0]), Vector2(x, y + pas * 0.5 + fB * 0.36), fB, Paddock.PC_MUET)
		var bx := x + lLab + 14
		var barre := Rect2(bx, y + pas * 0.5 - hB / 2, x + place - bx, hB)
		draw_rect(barre, Color(0, 0, 0, 0.1))
		draw_rect(Rect2(barre.position, Vector2(barre.size.x * f, hB)), Paddock.PC_ROUGE)
		# les crans, comme une jauge
		for c in range(1, 10): draw_line(Vector2(bx + barre.size.x * c / 10.0, barre.position.y), Vector2(bx + barre.size.x * c / 10.0, barre.end.y), Paddock.PC_CREME, 1.5)
		y += pas
	_reglages(Rect2(x, r.end.y - m - hR, place, hR), fD)


## LE FREINAGE ET LES PNEUS (Rallye.FREINS, Rallye.PNEUS ; Bruno : « il faut que je puisse choisir mon niveau de
## freinage aussi en rally », « ce serait cool de pouvoir choisir le type de pneu ») : deux boutons qui passent
## au choix suivant (au clavier, F et P), pour toutes les voitures ; dessous, ce que fait le dernier changé.
func _reglages(r: Rect2, fD: int) -> void:
	var R := App.reglages
	var hp := 26.0 if tel else 30.0
	var fP := 12 if tel else 15
	var boutons_ := [["frein", Textes.t("rallyBrake"), Textes.t("rallyBrake_%d" % Rallye.freinChoisi(R))],
		["pneus", Textes.t("rallyTyres"), Textes.t("rallyTyre_" + Rallye.pneusChoisis(R))]]
	var xb := r.position.x
	var wb := (r.size.x - 8) / 2
	for b in boutons_:
		var rb := Rect2(xb, r.position.y, wb, hp)
		reglages.append([rb, b[0]])
		Style.biseau(self, rb, Paddock.PC_ENCRE if _aide != b[0] else Paddock.PC_ROUGE)
		var lab := String(b[1]) + " · "
		var fp := fP
		while fp > 9 and Style.largeur(lab + String(b[2]), fp) + 34 > wb: fp -= 1
		Style.texte(self, lab, Vector2(rb.position.x + 10, rb.get_center().y + fp * 0.36), fp, Color(Paddock.PC_CREME, 0.7))
		Style.texte(self, String(b[2]), Vector2(rb.position.x + 10 + Style.largeur(lab, fp), rb.get_center().y + fp * 0.36), fp, Paddock.PC_CREME)
		# la petite flèche : on passe au suivant
		var cx := rb.end.x - 14
		var cy := rb.get_center().y
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 3, cy - 5), Vector2(cx + 3, cy), Vector2(cx - 3, cy + 5)]), Paddock.PC_CREME)
		xb += wb + 8
	var aide := ""
	if _aide == "frein": aide = Textes.t("rallyBrake_sous", roundi(Rallye.frein(R) * 100))
	else: aide = _aidePneus(Rallye.pneusChoisis(R))
	var y := r.position.y + hp + 8 + fD
	for l in _lignes(aide, fD, r.size.x).slice(0, 2):
		Style.texte(self, l, Vector2(r.position.x, y), fD, Paddock.PC_MUET)
		y += fD + 4


## Ce que font ces pneus, surface par surface (sur les pneus terre), et sur l'accélération.
static func _aidePneus(p: String) -> String:
	if p == "terre": return Textes.t("rallyTyre_terre_sous")
	var d: Dictionary = Rallye.PNEUS[p]
	var noms := { Rallye.TERRE: "solTerre", Rallye.ASPHALTE: "solAsphalte", Rallye.NEIGE: "solNeige", Rallye.GLACE: "solGlace" }
	var morceaux := []
	var ordre := Rallye.SOLS.duplicate()
	ordre.sort_custom(func(a, b): return float(d.adh[a]) > float(d.adh[b]))
	for code in ordre:
		morceaux.append("%s %s" % [Textes.t(noms[code]), _pourcent(float(d.adh[code]))])
	# l'accélération, et les surfaces où elle change : « ACCÉLÉRATION +6 % SUR ASPHALTE »
	var ac := Rallye.accelPneus(p)
	if float(ac[0]) != 1.0:
		var ou: Array = ac[1].map(func(code): return Textes.t(noms[code]))
		morceaux.append("%s %s %s" % [Textes.t("rallyTyreAccel"), _pourcent(float(ac[0])), Textes.t("rallyTyreOn", " / ".join(ou))])
	return " · ".join(morceaux)


static func _pourcent(f: float) -> String:
	var p := roundi((f - 1.0) * 100)
	return ("+%d %%" % p) if p >= 0 else ("−%d %%" % -p)


func _changeReglage(quoi: String) -> void:
	var R := App.reglages
	if quoi == "frein": R.freinRallye = (Rallye.freinChoisi(R) + 1) % Rallye.FREINS.size()
	else: R.pneusRallye = Rallye.PNEUS_ORDRE[(Rallye.PNEUS_ORDRE.find(Rallye.pneusChoisis(R)) + 1) % Rallye.PNEUS_ORDRE.size()]
	_aide = quoi
	App.sauve()
	queue_redraw()


func _carteVoiture(i: int, r: Rect2) -> void:
	var v: Dictionary = voitures[i]
	_carte(r, i == choix)
	var fN := 12 if tel else 14
	var nom := String(v.nom)
	var lignes := _lignes(nom, fN, r.size.x - 16)
	var hTxt := lignes.size() * (fN + 3) + 8
	_dessin(String(v.id), Rect2(r.position.x + 8, r.position.y + 6, r.size.x - 16, r.size.y - hTxt - 14), false)
	var y := r.end.y - 10 - hTxt + fN + 4
	for l in lignes.slice(0, 2):
		Style.texte(self, l, Vector2(r.position.x, y), fN, Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		y += fN + 3
	if i == choix: Paddock._coche(self, r.position + Vector2(r.size.x - 14, 14))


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


# ---------- le classement ----------
func _classement() -> void:
	var e = App.epreuveRallye
	var R: Dictionary = e.rallye
	var sp: Array = R.speciales
	var marge := 14.0 if tel else 24.0
	boutons.clear()
	# le bandeau : quel classement, après quelle spéciale (et de nuit)
	var hj := 52.0 if tel else 58.0
	var nuit := bool(App.reglages.get("nuitRallye", false))
	draw_rect(Rect2(0, hb, W, hj), NUIT_FOND if nuit else Paddock.PC_FEUILLE)
	draw_line(Vector2(0, hb + hj - 1), Vector2(W, hb + hj - 1), Paddock.PC_BORD, 2)
	var encreB := Paddock.PC_CREME if nuit else Paddock.PC_ENCRE
	var fT := 16 if tel else 22
	var quoi := Textes.t("rallyFinal" if e.termine else "rallyStandings")
	Style.texte(self, quoi, Vector2(marge, hb + hj / 2 + fT * 0.36), fT, encreB)
	var apres := Textes.t("rallyAfter", [mini(e.etape, sp.size()), sp.size()]) + ((" · " + Textes.t("rallyAtNight")) if nuit else "")
	var fA := 12 if tel else 16
	Style.texte(self, apres, Vector2(W - marge - Style.largeur(apres, fA), hb + hj / 2 + fA * 0.36), fA, Color(encreB, 0.7))
	var haut := hb + hj + (12.0 if tel else 18.0)
	# les boutons, en bas
	var hBtn := 54.0 if tel else 58.0
	var basBoutons := H - marge
	var suivante := ""
	if not e.termine and e.etape < sp.size():
		suivante = Textes.t("stageNum", e.etape + 1) + " · " + Rallye.nomSpeciale(String(sp[e.etape].id))
	# les boutons : la spéciale suivante et le menu ; en ligne (la table d'un rallye), retour à la table —
	# l'hôte y donnera le départ de la suivante — et quitter la table
	var principal := Textes.t("rallyToTable") if e.table else (Textes.t("rallyNext") if suivante != "" else "")
	var second := [func(): Reseau.net.leave(); App.enLigne = null; App.aller("accueil"), Textes.t("rallyLeaveTable")] if e.table \
		else [func(): App.aller("accueil"), Textes.t("rallyMenu")]
	if tel:
		var y := basBoutons - hBtn
		boutons.append([Rect2(marge, y, W - 2 * marge, hBtn), second[0], false, second[1]])
		if principal != "":
			y -= hBtn + 10
			boutons.insert(0, [Rect2(marge, y, W - 2 * marge, hBtn), e.depart, true, principal])
	else:
		var wB := 300.0
		var x := W - marge - wB
		boutons.append([Rect2(x, basBoutons - hBtn, wB, hBtn), second[0], false, second[1]])
		if principal != "":
			boutons.insert(0, [Rect2(x - 12 - 380, basBoutons - hBtn, 380, hBtn), e.depart, true, principal])
	var basTableau: float = boutons[0][0].position.y - (12.0 if tel else 16.0)
	# (au-dessus des boutons, la prochaine spéciale)
	if suivante != "":
		var fS := 13 if tel else 17
		var ys: float = boutons[0][0].position.y - 10 if tel else boutons[0][0].get_center().y + fS * 0.36
		var xs := marge
		Style.texte(self, suivante, Vector2(xs, ys), fS, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT, (W - 2 * marge) if tel else (boutons[0][0].position.x - 16 - marge))
		if tel: basTableau -= fS + 8
	# entre deux spéciales : l'assistance (à gauche du tableau à l'ordinateur, au-dessus des boutons au téléphone)
	var x0 := marge
	var place := W - 2 * marge
	options.clear()
	if _service():
		if tel:
			var hs := 150.0 if e.etat() > 0.0 else 70.0
			var rs := Rect2(marge, basTableau - hs, W - 2 * marge, hs)
			_assistanceTel(rs)
			basTableau = rs.position.y - 12
		else:
			var rs := Rect2(x0, haut, clampf(W * 0.3, 300.0, 420.0), basTableau - haut)
			_assistancePc(rs)
			x0 = rs.end.x + 18
			place = W - marge - x0
	# entre deux spéciales : les pneus de la suivante (au-dessus de l'assistance au téléphone, sous le tableau à
	# l'ordinateur)
	pneusOpts.clear()
	if _entre():
		var hP := 118.0 if tel else 140.0
		var rp := Rect2(x0, basTableau - hP, place, hP)
		# (en ligne, la table ne garde que l'id de la spéciale : son aperçu vient de l'index, Rallye.infoSpeciale)
		var S: Dictionary = sp[e.etape]
		if not S.has("sols"): S = Rallye.infoSpeciale(String(S.get("id", "")))
		_pneus(rp, S)
		basTableau = rp.position.y - (12.0 if tel else 14.0)
	# à l'arrivée : le vainqueur, sa voiture
	if e.termine and not e.classe.is_empty() and not e.classe[0].abandon:
		var g: Dictionary = e.classe[0]
		var hv := 150.0 if tel else basTableau - haut
		var wv := place if tel else clampf(W * 0.3, 280.0, 420.0)
		var rv := Rect2(x0, haut, wv, hv)
		_carte(rv, bool(g.joueur))
		draw_rect(Rect2(rv.position + Vector2(2, 2), Vector2(rv.size.x - 4, 34 if tel else 44)), Style.LIGNE_JAUNE)
		var fW := 16 if tel else 22
		Style.texte(self, Textes.t("rallyWinner"), Vector2(rv.position.x, rv.position.y + (19 if tel else 24) + fW * 0.36), fW, Color("#2a2200"), HORIZONTAL_ALIGNMENT_CENTER, rv.size.x)
		var hNom := 56.0 if tel else 80.0
		var img := Rect2(rv.position.x + 10, rv.position.y + (40 if tel else 52), rv.size.x - 20, rv.size.y - (40 if tel else 52) - hNom)
		if tel:
			img = Rect2(rv.position.x + 10, rv.position.y + 38, rv.size.x * 0.48, rv.size.y - 44)
			var fN := 22
			var nx := img.end.x + 10
			Style.texte(self, String(g.nom), Vector2(nx, rv.position.y + 74), fN, Paddock.PC_ROUGE if g.joueur else Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_LEFT, rv.end.x - 10 - nx)
			Style.texte(self, Style.temps(float(g.total)), Vector2(nx, rv.position.y + 104), 18, Paddock.PC_ENCRE)
			Style.texte(self, Catalogue.voiture(String(g.voiture)).get("nom", ""), Vector2(nx, rv.position.y + 128), 11, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT, rv.end.x - 10 - nx)
		else:
			var fN := 30
			Style.texte(self, String(g.nom), Vector2(rv.position.x, rv.end.y - hNom + 34), fN, Paddock.PC_ROUGE if g.joueur else Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_CENTER, rv.size.x)
			Style.texte(self, Style.temps(float(g.total)) + "  ·  " + String(Catalogue.voiture(String(g.voiture)).get("nom", "")), Vector2(rv.position.x, rv.end.y - hNom + 62), 15, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_CENTER, rv.size.x)
		_dessin(String(g.voiture), img)
		if tel: haut = rv.end.y + 12
		else:
			x0 = rv.end.x + 18
			place = W - marge - x0
	_tableau(Rect2(x0, haut, place, basTableau - haut))
	for b in boutons: _bouton(b[0], b[3], b[2])


## Le tableau du classement : une ligne par pilote — la place, le nom, la voiture, le temps de la dernière
## spéciale, le total, l'écart au premier.
func _tableau(r: Rect2) -> void:
	var e = App.epreuveRallye
	var classe: Array = e.classe
	_carte(r)
	var n := classe.size()
	var hEnt := 26.0 if tel else 34.0
	var forfaits := classe.any(func(p): return bool(p.get("forfait", false)))
	var hNote := 20.0 if forfaits else 0.0
	var hl := minf((r.size.y - hEnt - 8 - hNote) / maxf(1, n), 58.0 if tel else 74.0)
	if forfaits:
		Style.texte(self, Textes.t("rallyForfaitNote", int(RallyeTable.FORFAIT_PLUS)), Vector2(r.position.x + 12, r.end.y - 8), 11 if tel else 13, Paddock.PC_ROUGE, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24)
	var fE := 11 if tel else 14
	var fN := 15 if tel else 21
	var fT := 13 if tel else 18
	# les colonnes : la place, la voiture (son dessin), le pilote, (au PC : sa voiture en mots), ES, total, écart
	var x := r.position.x
	var cPos := x + 10
	var wPos := 30.0 if tel else 44.0
	var cImg := cPos + wPos + 6
	var wImg := hl * 1.5
	var cNom := cImg + wImg + 8
	var cEcart := r.end.x - 12
	var wTemps := Style.largeur("00:00.000", fT) + (8 if tel else 18)
	var cTotal := cEcart - (0.0 if tel else wTemps)
	var cES := cTotal - wTemps
	var dernier := maxi(1, int(e.etape))
	# l'en-tête
	var yE := r.position.y + hEnt * 0.5 + fE * 0.36 + 2
	Style.texte(self, Textes.t("rallyColDriver"), Vector2(cNom, yE), fE, Paddock.PC_MUET)
	Style.texte(self, Textes.t("rallyColStage", dernier), Vector2(cES - wTemps, yE), fE, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_RIGHT, wTemps)
	Style.texte(self, Textes.t("rallyColTotal"), Vector2(cTotal - wTemps, yE), fE, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_RIGHT, wTemps)
	if not tel: Style.texte(self, Textes.t("rallyColGap"), Vector2(cEcart - wTemps, yE), fE, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_RIGHT, wTemps)
	draw_line(Vector2(r.position.x + 6, r.position.y + hEnt), Vector2(r.end.x - 6, r.position.y + hEnt), Paddock.PC_BORD, 1.5)
	var tete := float(classe[0].total) if not classe.is_empty() else 0.0
	for i in n:
		var p: Dictionary = classe[i]
		var y := r.position.y + hEnt + 4 + i * hl
		var ligne := Rect2(r.position.x + 4, y, r.size.x - 8, hl - 4)
		if p.joueur: draw_rect(ligne, Color(Paddock.PC_ROUGE, 0.1))
		elif i % 2 == 1: draw_rect(ligne, Color(0, 0, 0, 0.035))
		var cy := ligne.get_center().y
		# la place, dans sa case (le premier en jaune)
		var case_ := Rect2(cPos, cy - wPos * 0.5, wPos, wPos)
		Style.biseau(self, case_, Style.LIGNE_JAUNE if i == 0 and not p.abandon else (Paddock.PC_ROUGE if p.joueur else Paddock.PC_ENCRE))
		var fP := 16 if tel else 24
		Style.texte(self, str(i + 1), Vector2(case_.position.x, cy + fP * 0.36), fP, Color("#2a2200") if i == 0 and not p.abandon else Paddock.PC_CREME, HORIZONTAL_ALIGNMENT_CENTER, wPos)
		_dessin(String(p.voiture), Rect2(cImg, ligne.position.y + 2, wImg, ligne.size.y - 4), false)
		# le pilote (et, à l'ordinateur, sa voiture dessous)
		var nom := String(p.nom) + (("  · " + Textes.t("rallyYou")) if p.joueur and tel == false else "")
		var placeNom := cES - wTemps - 10 - cNom
		var couleur := Paddock.PC_ROUGE if p.joueur else Paddock.PC_ENCRE
		if tel:
			Style.texte(self, String(p.nom), Vector2(cNom, cy + fN * 0.36), fN, couleur, HORIZONTAL_ALIGNMENT_LEFT, placeNom)
		else:
			Style.texte(self, nom, Vector2(cNom, cy - 2), fN, couleur, HORIZONTAL_ALIGNMENT_LEFT, placeNom)
			var sous := String(Catalogue.voiture(String(p.voiture)).get("nom", ""))
			if float(p.get("assistance", 0.0)) > 0.0: sous += "  ·  " + Textes.t("rallyServiceDone", _secondes(float(p.assistance)))
			Style.texte(self, sous, Vector2(cNom, cy + 18), 13, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT, placeNom)
		if p.abandon:
			Style.texte(self, Textes.t("rallyDnf"), Vector2(cTotal - wTemps * 2, cy + fT * 0.36), fT, Paddock.PC_ROUGE, HORIZONTAL_ALIGNMENT_RIGHT, wTemps * 2)
			continue
		# (en ligne, qui n'est pas arrivé prend le temps forfaitaire : en rouge, marqué)
		var forfait := bool(p.get("forfait", false))
		Style.texte(self, Style.temps(float(p.temps)) + ("*" if forfait else ""), Vector2(cES - wTemps, cy + fT * 0.36), fT, Paddock.PC_ROUGE if forfait else Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_RIGHT, wTemps)
		Style.texte(self, Style.temps(float(p.total)), Vector2(cTotal - wTemps, cy + fT * 0.36), fT, Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_RIGHT, wTemps)
		if not tel and i > 0:
			Style.texte(self, "+" + Style.temps(float(p.total) - tete), Vector2(cEcart - wTemps, cy + fT * 0.36), fT, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_RIGHT, wTemps)


## LES PNEUS DE LA SPÉCIALE SUIVANTE (Bruno : choisir les pneus avant chaque spéciale « en voyant la part de
## neige et de glace de la spéciale suivante ») : sa bande des surfaces dans l'ordre de la route, leur part, et
## les trois pneus, chacun avec son adhérence moyenne sur elle (sur les pneus terre, à la longueur :
## Rallye.adherenceSur). Le choix va au réglage du garage (App.reglages.pneusRallye), que prend la spéciale —
## en ligne aussi (CourseEnLigne).
func _pneus(r: Rect2, S: Dictionary) -> void:
	var e = App.epreuveRallye
	_carte(r)
	var x := r.position.x + (12.0 if tel else 16.0)
	var w := r.size.x - (24.0 if tel else 32.0)
	var y := r.position.y + (22.0 if tel else 26.0)
	var fT := 16 if tel else 19
	Style.texte(self, Textes.t("rallyTyresFor", e.etape + 1), Vector2(x, y), fT, Paddock.PC_ENCRE)
	# la part de chaque surface, de la plus longue à la plus courte
	var parts := Rallye.partSols(S)
	var codes := parts.keys()
	codes.sort_custom(func(a, b): return float(parts[a]) > float(parts[b]))
	var txt := " · ".join(codes.map(func(c): return "%s %d %%" % [Textes.t(ChoixSpeciale.SOL_NOM[c]), roundi(float(parts[c]) * 100)]))
	var fS := 12 if tel else 15
	if tel: y += 20
	Style.texte(self, txt, Vector2(x, y), fS, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT if tel else HORIZONTAL_ALIGNMENT_RIGHT, w)
	# la bande : les surfaces dans l'ordre où la route les rencontre
	y += 8.0 if tel else 12.0
	var hBande := 6.0 if tel else 8.0
	var sols := String(S.get("sols", ""))
	var n := maxi(1, sols.length())
	for j in sols.length():
		draw_rect(Rect2(x + w * j / n, y, w / n + 0.6, hBande), ChoixSpeciale.SOL_COULEUR.get(int(sols[j]), ChoixSpeciale.SOL_COULEUR[Rallye.TERRE]))
	draw_rect(Rect2(x, y, w, hBande), Paddock.PC_BORD, false, 1.0)
	y += hBande + (6.0 if tel else 10.0)
	# les trois pneus, côte à côte
	var choisis := Rallye.pneusChoisis(App.reglages)
	var nP: int = Rallye.PNEUS_ORDRE.size()
	var wo := (w - 8.0 * (nP - 1)) / nP
	var ho := 46.0 if tel else 52.0
	for i in nP:
		var p: String = Rallye.PNEUS_ORDRE[i]
		var ro := Rect2(x + i * (wo + 8), y, wo, ho)
		var choisi := p == choisis
		draw_rect(ro, Paddock.PC_CREME if choisi else Color(0, 0, 0, 0.035))
		draw_rect(ro, Paddock.PC_ROUGE if choisi else Paddock.PC_BORD, false, 3 if choisi else 1.5)
		var fN := 14 if tel else 18
		Style.texte(self, Textes.t("rallyTyre_" + p), Vector2(ro.position.x, ro.position.y + (20 if tel else 23)), fN, Paddock.PC_ROUGE if choisi else Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_CENTER, ro.size.x)
		var grip := Textes.t("rallyTyreGrip", _pourcent(Rallye.adherenceSur(p, parts)))
		Style.texte(self, grip, Vector2(ro.position.x, ro.position.y + (38 if tel else 44)), 12 if tel else 14, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_CENTER, ro.size.x)
		pneusOpts.append([ro, p])
	if not tel:
		Style.texte(self, Textes.t("rallyTyreKey"), Vector2(x, y + ho + 18), 13, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT, w)


## Choisir les pneus de la spéciale suivante (Rallye.PNEUS_ORDRE ; « » : les suivants).
func _choisitPneus(p := "") -> void:
	if not _entre(): return
	var R := App.reglages
	if p == "": p = Rallye.PNEUS_ORDRE[(Rallye.PNEUS_ORDRE.find(Rallye.pneusChoisis(R)) + 1) % Rallye.PNEUS_ORDRE.size()]
	R.pneusRallye = p
	App.sauve()
	queue_redraw()


## Entre deux spéciales d'un rallye pas fini (les pneus de la suivante se choisissent).
func _entre() -> bool:
	var e = App.epreuveRallye
	return e != null and not e.termine and e.etape > 0 and e.etape < e.rallye.speciales.size()


## L'assistance a-t-elle lieu : entre deux spéciales d'un rallye pas fini, les dégâts en marche.
func _service() -> bool:
	var e = App.epreuveRallye
	return e != null and not e.termine and e.etape > 0 and e.etape < e.rallye.speciales.size() and e.enfoncement.size() > 0


func _voitureJoueur() -> String:
	for l in App.epreuveRallye.classe:
		if l.joueur: return String(l.voiture)
	return ""


## « +33,0 s » (rien : « 0 s »).
func _secondes(c: float) -> String:
	if c <= 0.0: return "0 s"
	var t := "%.1f" % c
	return "+" + (t.replace(".", ",") if Textes.langue() == "fr" else t) + " s"


## 1er, 2e… / 1st, 2nd…
func _rang(n: int) -> String:
	if Textes.langue() == "fr": return "1er" if n == 1 else "%de" % n
	var fin := "th"
	if n % 100 < 11 or n % 100 > 13: fin = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]
	return "%d%s" % [n, fin]


## La couleur de l'état (la part intacte) : vert, jaune, rouge.
func _couleurEtat(sain: float) -> Color:
	return Style.VERT if sain > 0.66 else (Style.LIGNE_JAUNE if sain > 0.33 else Paddock.PC_ROUGE)


## La barre de l'état : la part intacte en plein, celle que l'assistance choisie rendrait en clair.
func _barreEtat(r: Rect2) -> void:
	var e = App.epreuveRallye
	var sain := 1.0 - float(e.etat())
	var apres := 1.0 - float(e.resteApres(e.reparation))
	draw_rect(r, Color(Paddock.PC_BORD, 0.35))
	if apres > sain: draw_rect(Rect2(r.position, Vector2(r.size.x * apres, r.size.y)), Color(_couleurEtat(apres), 0.4))
	draw_rect(Rect2(r.position, Vector2(r.size.x * sain, r.size.y)), _couleurEtat(sain))
	draw_rect(r, Paddock.PC_BORD, false, 1.5)


## Ce qu'une option laisse : « reste 17 % de dégâts », « voiture remise à neuf ».
func _resteTexte(n: int) -> String:
	var e = App.epreuveRallye
	var reste: float = e.resteApres(n)
	if reste <= 0.0: return Textes.t("rallyRepairAll")
	return Textes.t("rallyRepairLeft", roundi(reste * 100))


## Le total et la place qu'on aurait après l'assistance choisie.
func _apresTexte() -> String:
	var e = App.epreuveRallye
	var total := 0.0
	for l in e.classe:
		if l.joueur: total = float(l.total) + float(e.cout(e.reparation))
	return Textes.t("rallyAfterService", [Style.temps(total), _rang(e.placeApres(e.reparation))])


## L'assistance à l'ordinateur : une carte haute — le titre, la voiture, son état, les trois niveaux.
func _assistancePc(r: Rect2) -> void:
	var e = App.epreuveRallye
	_carte(r)
	var bande := Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 44))
	draw_rect(bande, Style.NUIT_PLEINE)
	Style.texte(self, Textes.t("rallyService"), Vector2(bande.position.x, bande.get_center().y + 22 * 0.36), 22, Paddock.PC_CREME, HORIZONTAL_ALIGNMENT_CENTER, bande.size.x)
	var x := r.position.x + 16
	var w := r.size.x - 32
	var intacte: bool = e.etat() <= 0.0
	# la place qui reste pour le dessin, une fois l'état, les niveaux et le total posés
	var hOpt := 54.0
	var bas := 50.0 + (0.0 if intacte else 3 * (hOpt + 8))
	var hImg := clampf(r.size.y - 44 - 58 - bas - 24, 60.0, 150.0)
	var y := bande.end.y + 8
	_dessin(_voitureJoueur(), Rect2(x, y, w, hImg))
	y += hImg + 10
	var sain := 1.0 - float(e.etat())
	Style.texte(self, Textes.t("rallyCarState"), Vector2(x, y + 14), 14, Paddock.PC_MUET)
	var pc := "%d %%" % roundi(sain * 100)
	Style.texte(self, pc, Vector2(x, y + 15), 20, _couleurEtat(sain) if sain <= 0.66 else Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_RIGHT, w)
	_barreEtat(Rect2(x, y + 24, w, 12))
	y += 48
	if intacte:
		Style.texte(self, Textes.t("rallyIntact"), Vector2(x, y + 18), 16, Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_LEFT, w)
		return
	for n in Epreuve.REPARATIONS.size():
		var ro := Rect2(x, y, w, hOpt)
		var choisi: bool = n == e.reparation
		draw_rect(ro, Paddock.PC_CREME if choisi else Color(0, 0, 0, 0.035))
		draw_rect(ro, Paddock.PC_ROUGE if choisi else Paddock.PC_BORD, false, 3 if choisi else 1.5)
		Style.texte(self, Textes.t("rallyRepair%d" % n), Vector2(ro.position.x + 12, ro.position.y + 24), 19, Paddock.PC_ROUGE if choisi else Paddock.PC_ENCRE)
		Style.texte(self, _resteTexte(n), Vector2(ro.position.x + 12, ro.position.y + 44), 13, Paddock.PC_MUET)
		Style.texte(self, _secondes(e.cout(n)), Vector2(ro.position.x, ro.get_center().y + 19 * 0.36), 19, Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_RIGHT, ro.size.x - 12)
		options.append([ro, n])
		y += hOpt + 8
	Style.texte(self, Textes.t("rallyServiceHint"), Vector2(x, y + 12), 13, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT, w)
	Style.texte(self, _apresTexte(), Vector2(x, y + 34), 15, Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_LEFT, w)


## L'assistance au téléphone : une carte basse — le titre et l'état sur une ligne, les trois niveaux côte à
## côte, le total d'après.
func _assistanceTel(r: Rect2) -> void:
	var e = App.epreuveRallye
	_carte(r)
	var x := r.position.x + 12
	var w := r.size.x - 24
	var y := r.position.y + 22
	Style.texte(self, Textes.t("rallyService"), Vector2(x, y), 16, Paddock.PC_ENCRE)
	var sain := 1.0 - float(e.etat())
	var etat := Textes.t("rallyCarState") + "  " + "%d %%" % roundi(sain * 100)
	Style.texte(self, etat, Vector2(x, y), 12, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_RIGHT, w)
	_barreEtat(Rect2(x, y + 9, w, 9))
	y += 26
	if e.etat() <= 0.0:
		Style.texte(self, Textes.t("rallyIntact"), Vector2(x, y + 10), 13, Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_LEFT, w)
		return
	var n: int = Epreuve.REPARATIONS.size()
	var wo := (w - 8.0 * (n - 1)) / n
	for i in n:
		var ro := Rect2(x + i * (wo + 8), y, wo, 56)
		var choisi: bool = i == e.reparation
		draw_rect(ro, Paddock.PC_CREME if choisi else Color(0, 0, 0, 0.035))
		draw_rect(ro, Paddock.PC_ROUGE if choisi else Paddock.PC_BORD, false, 3 if choisi else 1.5)
		Style.texte(self, Textes.t("rallyRepair%d" % i), Vector2(ro.position.x, ro.position.y + 23), 14, Paddock.PC_ROUGE if choisi else Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_CENTER, ro.size.x)
		Style.texte(self, _secondes(e.cout(i)), Vector2(ro.position.x, ro.position.y + 44), 14, Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_CENTER, ro.size.x)
		options.append([ro, i])
	y += 56 + 22
	Style.texte(self, _apresTexte(), Vector2(x, y), 12, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT, w)


## Choisir le niveau de l'assistance.
func _repare(n: int) -> void:
	var e = App.epreuveRallye
	if not _service() or e.etat() <= 0.0: return
	e.reparation = clampi(n, 0, Epreuve.REPARATIONS.size() - 1)
	queue_redraw()


# ---------- les gestes ----------
func _recule() -> void:
	App.aller("accueil")


func _continue() -> void:
	App.reglages.voitureRallye = String(voitures[choix].id)
	App.sauve()
	App.aller("speciales")


func _choisitVoiture(i: int) -> void:
	if i == choix:
		_continue()
		return
	choix = i
	App.reglages.voitureRallye = String(voitures[choix].id)
	App.sauve()
	queue_redraw()


func _touche(p: Vector2) -> void:
	if retour.has_point(p):
		_recule()
		return
	if classement:
		if App.epreuveRallye == null: return
		for o in options:
			if o[0].has_point(p):
				_repare(o[1])
				return
		for o in pneusOpts:
			if o[0].has_point(p):
				_choisitPneus(o[1])
				return
		for b in boutons:
			if b[0].has_point(p):
				b[1].call()
				return
		return
	if bouton.has_point(p):
		_continue()
		return
	if p.y < hb: return
	for b in reglages:
		if b[0].has_point(p):
			_changeReglage(b[1])
			return
	var q := p + Vector2(0, defile if tel else 0.0)
	for i in cartes.size():
		if cartes[i].has_point(q):
			_choisitVoiture(i)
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
			else: _touche(e.position / k)
	elif e is InputEventScreenDrag and not _doigt.is_empty():
		accept_event()
		if not _doigt.glisse and (e.position - _doigt.depart).length() < 8.0 * k: return
		_doigt.glisse = true
		var maintenant := Time.get_ticks_usec()
		var dt := maxf(0.004, (maintenant - int(_doigt.t)) / 1e6)
		_doigt.t = maintenant
		_doigt.v = lerpf(float(_doigt.v), -e.relative.y / k / dt, 0.6)
		_defile(-e.relative.y / k)


## La carte de la rangée d'en dessous (`sens` 1) ou d'au-dessus (-1) la plus proche de la carte choisie en
## largeur (les catégories n'ont pas toutes autant de voitures) ; la choisie s'il n'y en a pas.
func _voisine(sens: int) -> int:
	if choix >= cartes.size(): return choix
	var c := cartes[choix].get_center()
	var ligne := INF
	for r in cartes:
		var dy := (r.get_center().y - c.y) * sens
		if dy > 1.0: ligne = minf(ligne, dy)
	if ligne == INF: return choix
	var res := choix
	var dx := INF
	for i in cartes.size():
		var r := cartes[i]
		if absf((r.get_center().y - c.y) * sens - ligne) < 1.0 and absf(r.get_center().x - c.x) < dx:
			dx = absf(r.get_center().x - c.x)
			res = i
	return res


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
	if classement and (App.epreuveRallye == null or boutons.is_empty()): return
	if classement:
		if e.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			boutons[0][1].call()
		elif e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			boutons[-1][1].call()          # MENU PRINCIPAL, ou QUITTER LA TABLE en ligne
		elif _entre() and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_P:
			get_viewport().set_input_as_handled()
			_choisitPneus()
		elif _service() and (e.is_action_pressed("ui_left") or e.is_action_pressed("ui_up")):
			get_viewport().set_input_as_handled()
			_repare(App.epreuveRallye.reparation - 1)
		elif _service() and (e.is_action_pressed("ui_right") or e.is_action_pressed("ui_down")):
			get_viewport().set_input_as_handled()
			_repare(App.epreuveRallye.reparation + 1)
		return
	if e.is_action_pressed("ui_cancel"):
		_recule()
	elif e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_continue()
		return
	elif e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_F or e.keycode == KEY_P):
		_changeReglage("frein" if e.keycode == KEY_F else "pneus")
		get_viewport().set_input_as_handled()
		return
	elif e.is_action_pressed("ui_down"):
		choix = _voisine(1)
	elif e.is_action_pressed("ui_up"):
		choix = _voisine(-1)
	elif e.is_action_pressed("ui_right"):
		choix = (choix + 1) % voitures.size()
	elif e.is_action_pressed("ui_left"):
		choix = (choix - 1 + voitures.size()) % voitures.size()
	else: return
	App.reglages.voitureRallye = String(voitures[choix].id)
	App.sauve()
	_voirChoix = true
	queue_redraw()
	get_viewport().set_input_as_handled()
