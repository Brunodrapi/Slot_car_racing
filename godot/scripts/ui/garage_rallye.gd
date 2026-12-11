extends Control

var colonne := VBoxContainer.new()
var grille := GridContainer.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = Color("#192721") if App.ecranNom == "classementRallye" else Paddock.PC_FEUILLE
	add_child(fond)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	centre.size_flags_horizontal = SIZE_EXPAND_FILL
	centre.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.add_child(centre)
	centre.add_child(colonne)
	colonne.add_theme_constant_override("separation", 10)
	if App.ecranNom == "classementRallye": _classement()
	else:
		scroll.follow_focus = true
		_garage()

func _txt(fr: String, en: String) -> String:
	return en if Textes.langue() == "en" else fr

func _label(t: String, taille: int) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Style.racing())
	l.add_theme_font_size_override("font_size", taille)
	colonne.add_child(l)

func _bouton(t: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size.y = 44
	b.pressed.connect(action)
	colonne.add_child(b)
	return b

func _garage() -> void:
	var titre := Tel.titre(_txt("CHOIX DE LA VOITURE", "CHOOSE YOUR CAR"), 30, Paddock.PC_ENCRE)
	colonne.add_child(titre)
	colonne.add_child(grille)
	grille.add_theme_constant_override("h_separation", 6)
	grille.add_theme_constant_override("v_separation", 6)
	for v in Catalogue.voituresDe("rally"):
		var carte := Bouton.new(v.nom, Paddock.PC_CREME, Paddock.PC_ENCRE, 15)
		carte.custom_minimum_size = Vector2(165, 90)
		carte.centre = true
		carte.ligne = 74
		carte.coupe = 0
		carte.set_meta("voiture", v)
		var sel: bool = v.id == Catalogue.rallyeChoisi(App.reglages)
		carte.set_meta("sel", sel)
		carte.dessinPlus = Paddock._carteVoiturePC.bind(carte, false)
		carte.pressed.connect(_choisit.bind(v.id))
		grille.add_child(carte)
		if sel: carte.grab_focus.call_deferred()
	var retour := Bouton.new(Textes.t("backWord"), Style.NUIT_PLEINE, Style.CREME)
	retour.custom_minimum_size.y = 44
	retour.pressed.connect(func(): App.aller("accueil"))
	colonne.add_child(retour)
	resized.connect(_colonnes)
	_colonnes()

func _colonnes() -> void:
	grille.columns = clampi(int((size.x - 24) / 171), 1, 4)

func _choisit(id: String) -> void:
	App.reglages.voitureRallye = id
	App.sauve()
	App.aller("speciales")

func _classement() -> void:
	var r = App.epreuveRallye
	_label(Rallye.nomRallye(r.rallye), 30)
	_label(_txt("CLASSEMENT FINAL", "FINAL STANDINGS") if r.termine else _txt("CLASSEMENT GÉNÉRAL", "OVERALL STANDINGS"), 23)
	_label("ES %d / %d" % [r.etape, r.rallye.speciales.size()], 18)
	if r.termine:
		_label(_txt("VAINQUEUR", "WINNER") + " · " + String(r.classe[0].nom), 21)
	for i in r.classe.size():
		var p: Dictionary = r.classe[i]
		var nom := String(p.nom)
		var l := Label.new()
		l.text = "%d.  %s     %s" % [i + 1, nom, "DNF" if p.abandon else Style.temps(p.total)]
		if p.joueur: l.modulate = Style.LIGNE_JAUNE
		colonne.add_child(l)
	if not r.termine:
		_bouton(_txt("SPÉCIALE SUIVANTE", "NEXT STAGE"), r.depart).grab_focus.call_deferred()
	_bouton(_txt("MENU PRINCIPAL", "MAIN MENU"), func(): App.aller("accueil"))
