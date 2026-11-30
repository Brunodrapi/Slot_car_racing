## Les réglages : la langue en deux boutons, puis le formulaire — un libellé à gauche, sa valeur à droite (le
## nom, le compte, le son, le volume, le recul de la caméra, le côté du levier, la vue, l'affichage de la
## version de bureau, le jeu hors ligne) —, le lien Discord, les boutons des statistiques et des crédits (Credits :
## toutes les licences du jeu), et le crédit de la musique.
## Au thème des autres écrans du jeu (« Comment jouer », le paddock) : la barre du titre noire, son damier,
## sa bande rouge et le logo, « ← RETOUR » à gauche ; le formulaire sur sa carte crème bordée d'encre, dans
## la police du jeu ; les valeurs sur leurs pastilles noires, le choix en rouge. Au téléphone, sur le
## papier ; sur ordinateur, sur le paddock. (Avant : le fond sombre et la police du système du jeu web.)
##
## Au téléphone, 390 de large, une colonne qui défile ; sur ordinateur, 1440 × 900, deux colonnes, l'aide
## du clavier au-dessus. Toucher une valeur passe à la suivante.
class_name Reglages
extends Control

const DISCORD_BUGS := "https://discord.gg/hbwAzncc32"        # DISCORD_BUGS_URL du jeu web
## Les statistiques publiques du jeu (analytics.html) : celles de la prod ; en recette, celles de la recette
## (la page au thème du jeu y est d'abord).
const STATISTIQUES := "https://grip-game.github.io/analytics.html"
const STATISTIQUES_RECETTE := "https://brunodrapi.github.io/Slot_car_racing/analytics.html"
const TEXTE := Color("#20251f")          # l'encre
const MUET := Color("#5e594c")
const CARTE := Color("#fff0d2")          # la carte crème (comme les fiches de « Comment jouer »)
const ACCENT := Color("#c82520")         # le rouge du jeu : le choix, les liens
const PASTILLE := Color("#171b19")       # le fond d'une valeur
const CREME := Color("#fff1d5")          # son texte
const FOND_TEL := Color("#efe2c4")       # le papier du téléphone (Paddock.T_FOND)
const RECULS := [[1.0, "rgReculNormal"], [1.3, "rgReculPeu"], [1.6, "rgReculLoin"]]

var lignes: Array = []           # [libellé, valeur (Callable -> String), action]
var boutons: Array[Bouton] = []
var nom: LineEdit
var cadre: Control
var portrait := false
var defile := 0.0
var hauteur := 0.0
var doigt: Doigt
var L := {}
var _police: Font                # la police du jeu (Style.racing)
var _gras: Font
var _systeme: Font               # celle du système, pour l'aide du clavier (↑ et ↓)
var fondPaddock: Texture2D
var _ticHL := -1
var retourVers := "accueil"        # où mène « Retour » (hors de la course : le menu)
var jeu = null                     # la course, quand les réglages s'ouvrent depuis sa pause (CourseVue)


func _init(depuis := "accueil") -> void:
	retourVers = depuis


## « Retour » : à la pause de la course, ou à l'écran d'où l'on vient.
func _retour() -> void:
	if jeu != null: jeu.fermeReglages()
	else: App.aller(retourVers)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# la police du jeu ; celle du système pour l'aide du clavier, qui porte ↑ et ↓
	_police = Style.racing()
	_gras = Style.racing()
	_systeme = ThemeDB.fallback_font
	fondPaddock = load("res://images/interface/paddock.webp")
	cadre = Control.new()
	cadre.draw.connect(_dessine)
	add_child(cadre)
	doigt = Doigt.new(cadre, _defile)
	var R: Dictionary = App.reglages
	# un recul d'avant (de 1 à 2 par quarts) va au plus proche des trois du jeu web
	var rc := 0
	for i in RECULS.size():
		if absf(float(R.recul) - RECULS[i][0]) < absf(float(R.recul) - RECULS[rc][0]): rc = i
	R.recul = RECULS[rc][0]
	lignes = []
	lignes.append(["rgSon", func(): return Textes.t("rgOui" if R.son else "rgNon"), func(): R.son = not R.son])
	lignes.append(["rgVolume", func(): return "%d %%" % roundi(float(R.volume) * 100), func(): R.volume = fmod(snappedf(float(R.volume) + 0.1, 0.1), 1.05) if float(R.volume) < 0.99 else 0.1])
	lignes.append(["rgRecul", func() -> String: return Textes.t(RECULS[Reglages._recul()][1]),
		func(): R.recul = RECULS[(Reglages._recul() + 1) % RECULS.size()][0]])
	lignes.append(["rgCote", func(): return Textes.t("rgGauche" if R.cote == "left" else "rgDroite"), func(): R.cote = "right" if R.cote == "left" else "left"])
	lignes.append(["rgVue", func(): return Textes.t("rgVueFixe" if R.vue == "avanceFixe" else "rgVueTourne"), func(): R.vue = "avance" if R.vue == "avanceFixe" else "avanceFixe"])
	# La version de bureau : plein écran ou fenêtre, et la taille de la fenêtre (App.appliqueAffichage)
	if App.bureau():
		lignes.append(["rgAffichage", func(): return Textes.t("rgFenetre" if R.affichage == "fenetre" else "rgPlein"), func(): App.basculeAffichage()])
		lignes.append(["rgResolution", Reglages._resolution, _resolutionSuivante])
	for l in lignes:
		var b := Bouton.new("", Color(0, 0, 0, 0), TEXTE, 16)
		b.coupe = 0
		b.set_meta("sansCadre", true)
		b.set_meta("valeur", l[1])
		b.dessinPlus = _liste.bind(b)
		b.pressed.connect(func(): l[2].call(); App.appliqueSon(); App.sauve(); _relibelle())
		cadre.add_child(b)
		boutons.append(b)
	# la langue : deux boutons, chacun dans sa langue (le jeu se refait dans la langue choisie)
	for lg in ["fr", "en"]:
		var b := Bouton.new("", Color(0, 0, 0, 0), TEXTE, 16)
		b.coupe = 0
		b.set_meta("sansCadre", true)
		b.set_meta("langue", lg)
		b.dessinPlus = _seg.bind(b, Textes.t("rgFr" if lg == "fr" else "rgEn"), Textes.langue() == lg)
		b.pressed.connect(func():
			if Textes.langue() == lg: return
			R.langue = lg; App.sauve()
			# le jeu se refait dans la langue choisie ; par-dessus la course, seuls les réglages se refont
			if jeu != null:
				var j = jeu
				j.fermeReglages(); j.ouvreReglages()
			else: App.aller("reglages", { retour = retourVers }))
		cadre.add_child(b)
		L["langue-" + lg] = b
	# le compte : se connecter avec Google, ou se déconnecter (le lien du jeu web)
	if Mondial.connexionPossible():
		var b := Bouton.new("", Color(0, 0, 0, 0), MUET, 13)
		b.coupe = 0
		b.dessinPlus = _lienCompte.bind(b)
		b.pressed.connect(func(): (Mondial.sortir() if Mondial.connecte() else (Mondial.annuler() if Mondial.enCours else Mondial.entrer())))
		cadre.add_child(b)
		L.compte = b
	# le jeu hors ligne (horsLigneLigne du jeu web) : ce qui est sur l'appareil, et le bouton pour le
	# télécharger ou le supprimer ; seul le bouton agit, pas la ligne (toucher le texte ne supprime rien)
	if OS.has_feature("web") or OS.get_environment("GRIP_HORS_LIGNE") != "":
		var hl := Control.new()
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hl.draw.connect(_dessineHorsLigne.bind(hl))
		var bh := Bouton.new("", Color(0, 0, 0, 0), ACCENT, 13)
		bh.coupe = 0
		bh.set_meta("sansCadre", true)
		bh.dessinPlus = _lienHorsLigne.bind(bh)
		bh.pressed.connect(func(): (HorsLigne.supprimer() if HorsLigne.etat == "pret" else HorsLigne.telecharger()))
		hl.add_child(bh)
		cadre.add_child(hl)
		L.horsLigne = hl
		L.horsLigneBouton = bh
		HorsLigne.verifier()
	var bd := Bouton.new("", Color("#5865f2"), Color.WHITE, 18)
	bd.dessinPlus = _discord.bind(bd)
	bd.pressed.connect(func(): OS.shell_open(DISCORD_BUGS))
	cadre.add_child(bd)
	L.discord = bd
	# le retour, au bout gauche de la barre du titre (comme « Comment jouer »)
	var retour := Bouton.new("", Color(0, 0, 0, 0), CREME, 14)
	retour.coupe = 0
	retour.set_meta("sansCadre", true)
	retour.pressed.connect(_retour)
	cadre.add_child(retour)
	L.retour = retour
	# les statistiques publiques, à côté du retour (le lien du jeu web)
	# les statistiques publiques : un bouton du jeu (noir, en crème, sa flèche), plus un lien souligné
	var stats := Bouton.new(Textes.t("statistiques").to_upper(), PASTILLE, CREME, 18)
	stats.centre = true
	stats.dessinPlus = _flecheStats.bind(stats)
	stats.pressed.connect(func(): OS.shell_open(STATISTIQUES_RECETTE if String(ProjectSettings.get_setting("grip/canal", "recette")) == "recette" else STATISTIQUES))
	cadre.add_child(stats)
	L.stats = stats
	# les crédits : toutes les licences du jeu (Credits), par-dessus les réglages
	var credits := Bouton.new(Textes.t("crTitre"), PASTILLE, CREME, 18)
	credits.centre = true
	credits.pressed.connect(ouvreCredits)
	cadre.add_child(credits)
	L.credits = credits
	nom = LineEdit.new()
	nom.text = R.nom
	nom.max_length = App.NOM_MAX
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fffaf0")
	sb.border_color = TEXTE
	sb.set_border_width_all(2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	nom.add_theme_stylebox_override("normal", sb)
	# dans la version web, au doigt, le champ ne s'écrit pas (la fenêtre du navigateur s'en charge) : même allure
	nom.add_theme_stylebox_override("read_only", sb)
	nom.add_theme_color_override("font_uneditable_color", TEXTE)
	var sf := sb.duplicate()
	sf.border_color = ACCENT
	nom.add_theme_stylebox_override("focus", sf)
	nom.add_theme_font_override("font", _police)
	nom.add_theme_font_size_override("font_size", 18)
	nom.add_theme_color_override("font_color", TEXTE)
	nom.add_theme_color_override("caret_color", TEXTE)
	# la règle du nom (lettres et chiffres, de 2 à 14) : le champ se nettoie à la frappe, comme le jeu web
	nom.text_changed.connect(func(t):
		var propre := App.nomPropre(t)
		if propre != t:
			var c := nom.caret_column
			nom.text = propre
			nom.caret_column = mini(c, propre.length())
		if App.nomValide(propre):
			R.nom = propre
			R.nomChoisi = true
			App.sauve())
	# au doigt dans la version web, la fenêtre du navigateur (le clavier de l'appareil)
	if App.saisieWeb():
		nom.editable = false
		nom.focus_mode = Control.FOCUS_NONE
		nom.gui_input.connect(func(e: InputEvent):
			# le doigt arrive aussi en clic (émulé) : on ne garde que le clic, une seule fenêtre
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
				var r = App.demandeTexte(Textes.t("namePrompt"), String(R.nom))
				if r != null:
					var propre := App.nomPropre(String(r).strip_edges())
					if App.nomValide(propre):
						R.nom = propre
						R.nomChoisi = true
						nom.text = propre
						App.sauve())
	cadre.add_child(nom)
	resized.connect(_place)
	# la connexion revient du navigateur pendant qu'on est là : la ligne du compte suit
	Mondial.change.connect(_relibelle)
	_place()
	if not Style.tactile(): (L["langue-" + Textes.langue()] as Control).grab_focus.call_deferred()


static func _recul() -> int:
	var r := float(App.reglages.recul)
	for i in RECULS.size():
		if absf(r - RECULS[i][0]) < 0.05: return i
	return 0


## La taille de la fenêtre : celle de l'écran (en plein écran, toujours), ou celle choisie.
static func _resolution() -> String:
	var R: Dictionary = App.reglages
	if R.affichage != "fenetre" or R.resolution == "" or not App.resolutions().has(R.resolution):
		var e := App.resolutionEcran()
		return Textes.t("rgEcran", [e.x, e.y])
	return String(R.resolution).replace("x", " × ")


## La taille suivante ; choisir une taille, c'est vouloir une fenêtre.
func _resolutionSuivante() -> void:
	var R: Dictionary = App.reglages
	var liste := App.resolutions()
	R.resolution = liste[(liste.find(R.resolution) + 1) % liste.size()] if R.affichage == "fenetre" else R.resolution
	R.affichage = "fenetre"
	App.appliqueAffichage()


func _relibelle() -> void:
	_place()


func _unhandled_input(e: InputEvent) -> void:
	if _creditsOuverts(): return
	if e.is_action_pressed("ui_cancel") or (jeu != null and e.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		_retour()


## Les crédits, par-dessus les réglages (leur « Retour » y revient).
func ouvreCredits() -> void:
	if L.has("ecranCredits") and is_instance_valid(L.ecranCredits): return
	var c := Credits.new()
	L.ecranCredits = c
	add_child(c)


func _creditsOuverts() -> bool:
	return L.has("ecranCredits") and is_instance_valid(L.ecranCredits)


func _input(e: InputEvent) -> void:
	if _creditsOuverts(): return
	if e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_DOWN or e.button_index == MOUSE_BUTTON_WHEEL_UP):
		_defile(60.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0)
	elif portrait:
		doigt.entree(e)


func _process(dt: float) -> void:
	if portrait: doigt.avance(dt)
	# le jeu hors ligne a changé (vérifié, téléchargé, en cours) : la ligne suit
	if L.has("horsLigne") and HorsLigne.tic != _ticHL:
		_ticHL = HorsLigne.tic
		_place()


func _defile(d: float) -> void:
	var k := cadre.scale.y
	defile = clampf(defile + d, 0, maxf(0, hauteur - size.y / k))
	cadre.position.y = -defile * k


func _largeur(t: String, taille: int) -> float:
	return _police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x


## La largeur d'une liste (select) : sa valeur, la place de la flèche, jamais moins de 180.
func _largeurListe(v: String) -> float:
	return maxf(180.0, _largeur(v, 16) + 20 + 30)


# ---------- la mise en page ----------
func _place() -> void:
	portrait = size.x < size.y
	var W := 390.0 if portrait else 1440.0
	var k := size.x / W if portrait else minf(size.x / 1440.0, size.y / 900.0)
	cadre.scale = Vector2(k, k)
	cadre.position.x = 0.0 if portrait else (size.x - 1440 * k) / 2
	# la barre du titre, et la carte du formulaire dessous (14 de marge dedans)
	L.barre = Rect2(14, 12, 362, 64) if portrait else Rect2(20, 12, 1400, 65)
	var r: Bouton = L.retour
	r.position = L.barre.position
	r.size = Vector2(73, 64) if portrait else Vector2(119, 65)
	r.dessinPlus = BarreTitre.retourTel.bind(r) if portrait else BarreTitre.retourPC.bind(r)
	var x0 := 30.0 if portrait else 60.0
	var larg := 330.0 if portrait else 1320.0
	L.x0 = x0
	L.larg = larg
	var y: float = (L.barre as Rect2).end.y + (14.0 if portrait else 20.0)
	L.carteY = y
	y += 18.0
	# la langue : au téléphone, les boutons passent sous le libellé
	L.langueY = y + (10.0 if portrait else 23.0)
	var xl := x0 if portrait else x0 + 160
	var yl := y + 32 if portrait else y
	for lg in ["fr", "en"]:
		var b: Bouton = L["langue-" + lg]
		b.position = Vector2(xl, yl)
		b.size = Vector2(120, 46)
		xl += 126
	y = yl + 46 + 28
	# l'aide du clavier, sur ordinateur
	L.aide = PackedStringArray()
	if not portrait and not Style.tactile():
		L.aide = _lignes(Textes.t("rgClavier"), 16, 624, _systeme)
		L.aideR = Rect2(x0, y + 16, 660, 28 + 20 * (L.aide as PackedStringArray).size())
		y = (L.aideR as Rect2).end.y + 30
	# le formulaire : au téléphone, une colonne ; sur ordinateur, deux (580 chacune, 40 d'écart)
	var cellules := []            # [libellé, contrôle, largeur, hauteur]
	cellules.append(["rgNom", nom, 244.0 if portrait else 270.0, 38.0])
	if L.has("compte"):
		var ec := _etatCompte()
		var wcpt := _largeur(String(ec[1]), 15) + 2
		if String(ec[0]) != "": wcpt += _largeur(String(ec[0]), 15) + 10
		cellules.append(["rgCompte", L.compte, wcpt, 32.0])
	for i in lignes.size():
		var v: String = (boutons[i].get_meta("valeur") as Callable).call()
		cellules.append([lignes[i][0], boutons[i], _largeurListe(v), 40.0])
	if L.has("horsLigne") and HorsLigne.etat != "dev":
		var wc0 := larg if portrait else (larg - 40) / 2
		var whl := wc0 - _largeur(Textes.t("hlTitre"), 16) - 16
		var lh := HorsLigne.ligneReglages()
		var lt := PackedStringArray()
		for morceau in String(lh.texte).split("\n"): lt.append_array(_lignes(morceau, 13, whl))
		L.horsLigneLignes = lt
		L.horsLigneAction = String(lh.bouton)
		var hh := 18.0 * lt.size() + (26.0 if L.horsLigneAction != "" else 0.0) + 4
		var bh: Bouton = L.horsLigneBouton
		bh.visible = L.horsLigneAction != ""
		var tb := Textes.t("hlSupprimer" if L.horsLigneAction == "supprimer" else "hlTelecharger")
		bh.size = Vector2(_largeur(tb, 13) + 6, 24)
		bh.position = Vector2(whl - bh.size.x, hh - 26)
		cellules.append(["hlTitre", L.horsLigne, whl, hh])
	var cols := 1 if portrait else 2
	var wc := larg if portrait else (larg - 40) / 2
	L.libelles = []
	var i := 0
	while i < cellules.size():
		var h := 0.0
		for c in cols:
			if i + c < cellules.size(): h = maxf(h, cellules[i + c][3])
		for c in cols:
			if i + c >= cellules.size(): break
			var cel: Array = cellules[i + c]
			var cx := x0 + c * (wc + 40)
			var ctl: Control = cel[1]
			ctl.size = Vector2(cel[2], cel[3])
			# un libellé trop long pour la place que lui laisse sa valeur passe à la ligne (« Nom du pilote »)
			var lib := _lignes(Textes.t(cel[0]), 18, wc - cel[2] - 12)
			var hl := 21.0 * lib.size()
			h = maxf(h, hl)
			L.libelles.append([lib, cx, y, cel])
		for c in cols:
			if i + c >= cellules.size(): break
			var cel: Array = cellules[i + c]
			var ctl: Control = cel[1]
			var cx := x0 + c * (wc + 40)
			ctl.position = Vector2(cx + wc - cel[2], y + (h - cel[3]) / 2)
		for e in L.libelles:
			if e[2] == y: e.append(h)
		y += h + 14
		i += cols
	y += 10
	# le lien Discord : au téléphone, toute la largeur (le texte sur deux lignes)
	var td := Textes.t("discordBug").to_upper()
	var wd := 16 + 28 + 10 + Style.largeur(td, 18) + 22
	if portrait and wd > larg: wd = larg
	L.discordLignes = Paddock._lignes(td, 18, wd - 76)
	var hd := 20 + 20.7 * (L.discordLignes as PackedStringArray).size()
	(L.discord as Bouton).position = Vector2(x0, y)
	(L.discord as Bouton).size = Vector2(wd, maxf(48.0, hd))
	(L.discord as Bouton).coupe = wd * 0.04
	# le bouton des statistiques : au téléphone dessous, sur toute la largeur ; sur ordinateur, à côté
	var st: Bouton = L.stats
	var cr: Bouton = L.credits
	var ws := Style.largeur(Textes.t("statistiques").to_upper(), 18) + 130
	var wcr := Style.largeur(Textes.t("crTitre"), 18) + 80
	if portrait:
		y += maxf(48.0, hd) + 12
		st.position = Vector2(x0, y)
		st.size = Vector2(larg, 48)
		y += 48 + 12
		cr.position = Vector2(x0, y)
		cr.size = Vector2(larg, 48)
		y += 48 + 30
	else:
		st.position = Vector2(x0 + wd + 16, y)
		st.size = Vector2(ws, maxf(48.0, hd))
		cr.position = Vector2(st.position.x + ws + 16, y)
		cr.size = Vector2(wcr, maxf(48.0, hd))
		y += maxf(48.0, hd) + 30
	st.coupe = st.size.x * 0.04
	cr.coupe = minf(14.0, cr.size.x * 0.04)
	# le crédit de la musique
	L.credit = _lignes(Textes.t("creditMusique"), 15, larg)
	L.creditY = y
	y += 19 * (L.credit as PackedStringArray).size() + 12
	# la carte porte tout, jusqu'au crédit
	L.carte = Rect2(x0 - 16, float(L.carteY), larg + 32, y - float(L.carteY))
	y += 20
	hauteur = y
	cadre.size = Vector2(W, hauteur)
	_defile(0)
	for b in boutons: b.queue_redraw()
	if L.has("compte"): (L.compte as Control).queue_redraw()
	if L.has("horsLigne"):
		(L.horsLigne as Control).visible = HorsLigne.etat != "dev"
		(L.horsLigne as Control).queue_redraw()
		(L.horsLigneBouton as Control).queue_redraw()
	cadre.queue_redraw()
	queue_redraw()


func _lignes(t: String, taille: int, largeur: float, police: Font = null) -> PackedStringArray:
	var p := police if police else _police
	var out := PackedStringArray()
	var ligne := ""
	for mot in t.split(" ", false):
		var essai: String = mot if ligne == "" else ligne + " " + mot
		if ligne != "" and p.get_string_size(essai, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > largeur:
			out.append(ligne)
			ligne = mot
		else:
			ligne = essai
	if ligne != "": out.append(ligne)
	return out


## Le compte (.compte du jeu web) : où l'on en est, puis ce qu'on peut faire. « Annuler » seul ne disait
## pas qu'une connexion attendait (Bruno : « pas très lisible »).
## [état, action, couleur de l'état]
func _etatCompte() -> Array:
	if Mondial.connecte(): return [Textes.t("rgConnecteGoogle"), Textes.t("rgSortir"), Color("#1f8a4c")]
	if Mondial.enCours: return [Textes.t("rgEnCours"), Textes.t("rgAnnuler"), MUET]
	if Mondial.erreurConnexion != "": return [Textes.t("rgEchec"), Textes.t("rgReessayer"), Color("#b25a00")]
	return ["", Textes.t("rgGoogle"), MUET]


# ---------- le dessin ----------
## Le fond : le papier au téléphone ; sur ordinateur, le paddock (comme « Comment jouer »).
func _draw() -> void:
	if size.x < size.y:
		draw_rect(Rect2(Vector2.ZERO, size), FOND_TEL)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#202822"))
		if fondPaddock: Style.couvre(self, fondPaddock, Rect2(Vector2.ZERO, size), 0.5)


func _dessine() -> void:
	var ci := cadre
	var x0: float = L.x0
	# la barre du titre
	if portrait: BarreTitre.tel(ci, L.barre, Textes.t("rgTitre").to_upper())
	else: BarreTitre.pc(ci, L.barre, Textes.t("rgTitre").to_upper())
	# la carte du formulaire : crème, bordée d'encre, son ombre sur ordinateur
	var c0: Rect2 = L.carte
	if not portrait: ci.draw_rect(Rect2(c0.position + Vector2(5, 6), c0.size), Color(0.09, 0.106, 0.098, 0.33))
	ci.draw_rect(c0, CARTE)
	ci.draw_rect(c0.grow(-1), TEXTE, false, 2)
	Style.texte(ci, "LANGUE · LANGUAGE", Vector2(x0, float(L.langueY) + 6.5), 18, TEXTE)
	if (L.aide as PackedStringArray).size():
		var r: Rect2 = L.aideR
		ci.draw_rect(r, Color("#f5e6c4"))
		ci.draw_rect(r.grow(-1), Color(TEXTE, 0.35), false, 1.5)
		var a: PackedStringArray = L.aide
		for i in a.size(): _texte(ci, a[i], Vector2(r.position.x + 18, r.position.y + 14 + 20 * i + 15), MUET)
	for l in L.libelles:
		var lib: PackedStringArray = l[0]
		var h: float = l[4]
		var y0: float = float(l[2]) + (h - 21.0 * lib.size()) / 2
		for j in lib.size(): Style.texte(ci, lib[j], Vector2(l[1], y0 + 21 * j + 16), 18, TEXTE)
	var c: PackedStringArray = L.credit
	for i in c.size(): Style.texte(ci, c[i], Vector2(x0, float(L.creditY) + 19 * i + 14), 15, MUET)


## Un texte qui peut porter ↑ et ↓ : la police du système les a.
func _texte(ci: CanvasItem, t: String, p: Vector2, c: Color) -> void:
	ci.draw_string(_systeme, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)


## Une valeur (le select du jeu web) : sa pastille noire penchée, la valeur en crème, sa flèche ; au clavier,
## le focus en rouge.
func _liste(b: Bouton) -> void:
	var r := Rect2(Vector2.ZERO, b.size)
	Style.biseau(b, r, PASTILLE.lightened(0.12) if b.is_hovered() and not Style.tactile() else PASTILLE, 8.0)
	if b.has_focus() and not Style.tactile():
		b.draw_polyline(PackedVector2Array([Vector2(8, 1), Vector2(b.size.x - 1, 1), Vector2(b.size.x - 8, b.size.y - 1), Vector2(1, b.size.y - 1), Vector2(8, 1)]), ACCENT, 3, true)
	var v: String = (b.get_meta("valeur") as Callable).call()
	Style.texte(b, v, Vector2(16, b.size.y / 2 + 6), 17, CREME, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44)
	var cx := b.size.x - 22
	var cy := b.size.y / 2
	b.draw_polyline(PackedVector2Array([Vector2(cx - 4.5, cy - 2), Vector2(cx, cy + 2.5), Vector2(cx + 4.5, cy - 2)]), CREME, 2.0, true)


## Un bouton à choisir (la langue) : penché, rouge et crème quand il est choisi, sinon crème bordé d'encre.
func _seg(b: Bouton, t: String, choisi: bool) -> void:
	var r := Rect2(Vector2.ZERO, b.size)
	var cut := 9.0
	var forme := PackedVector2Array([Vector2(cut, 0), Vector2(b.size.x, 0), Vector2(b.size.x - cut, b.size.y), Vector2(0, b.size.y)])
	if choisi: Style.biseau(b, r, ACCENT, cut)
	else:
		b.draw_colored_polygon(forme, Color("#fffaf0") if not (b.is_hovered() and not Style.tactile()) else Color("#f5e6c4"))
		var bord := forme.duplicate()
		bord.append(forme[0])
		b.draw_polyline(bord, TEXTE, 2.0, true)
	if b.has_focus() and not Style.tactile():
		var f := forme.duplicate()
		f.append(forme[0])
		b.draw_polyline(f, Color("#ffd400"), 3, true)
	Style.texte(b, t.to_upper(), Vector2(0, b.size.y / 2 + 7), 19, CREME if choisi else TEXTE, HORIZONTAL_ALIGNMENT_CENTER, b.size.x)


## La flèche du bouton des statistiques, au bout à droite (la police ne l'a pas) : la page s'ouvre à côté.
func _flecheStats(b: Bouton) -> void:
	var cy := b.size.y / 2
	BarreTitre.fleche(b, Vector2(b.size.x - 40, cy), Vector2(b.size.x - 22, cy), CREME, 2.0, 5.0)


## La ligne du jeu hors ligne : l'état en petit, gris, collé à droite, sur une ou plusieurs lignes.
func _dessineHorsLigne(c: Control) -> void:
	var lt: PackedStringArray = L.get("horsLigneLignes", PackedStringArray())
	for i in lt.size():
		var w := _largeur(lt[i], 13)
		c.draw_string(_police, Vector2(c.size.x - w, 2 + 18 * i + 13), lt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MUET)


## Son bouton (.link, .link.danger) : souligné, jaune pour télécharger, rouge pour supprimer.
func _lienHorsLigne(b: Bouton) -> void:
	var sup := String(L.get("horsLigneAction", "")) == "supprimer"
	var t := Textes.t("hlSupprimer" if sup else "hlTelecharger")
	var c := Color("#8a1c17") if sup else ACCENT
	var w := _largeur(t, 13)
	var x := b.size.x - w - 1
	b.draw_string(_police, Vector2(x, b.size.y / 2 + 4.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, c)
	b.draw_line(Vector2(x, b.size.y / 2 + 6.5), Vector2(x + w, b.size.y / 2 + 6.5), c, 1.0)


## La ligne du compte, collée à droite : l'état dans sa couleur, puis l'action, soulignée, en jaune.
func _lienCompte(b: Bouton) -> void:
	var ec := _etatCompte()
	var a := String(ec[1])
	var wa := _largeur(a, 15)
	var x := b.size.x - wa - 1
	var y := b.size.y / 2 + 5.5
	b.draw_string(_police, Vector2(x, y), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ACCENT)
	b.draw_line(Vector2(x, y + 2.5), Vector2(x + wa, y + 2.5), ACCENT, 1.0)
	var e := String(ec[0])
	if e != "":
		var we := _largeur(e, 15)
		b.draw_string(_police, Vector2(x - 10 - we, y), e, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ec[2])


## Le lien Discord (.lien-discord) : la bulle, puis le texte en capitales, sur une ou deux lignes.
func _discord(b: Bouton) -> void:
	var cy := b.size.y / 2
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.set_corner_radius_all(4)
	b.draw_style_box(sb, Rect2(19, cy - 9, 22, 15))
	b.draw_colored_polygon(PackedVector2Array([Vector2(22, cy + 5), Vector2(29, cy + 5), Vector2(22, cy + 10)]), Color.WHITE)
	for x in [25.0, 30.0, 35.0]: b.draw_circle(Vector2(x, cy - 1.5), 1.9, Color("#5865f2"))
	var l: PackedStringArray = L.discordLignes
	var y0 := cy - 20.7 * l.size() / 2
	for i in l.size(): Style.texte(b, l[i], Vector2(54, y0 + 20.7 * i + 10.35 + 6.75), 18, Color.WHITE)
