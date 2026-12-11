extends Control

var colonne := VBoxContainer.new()
var image := TextureRect.new()
var selecteur := OptionButton.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = Color("#192721")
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
	else: _garage()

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
	_label(_txt("CHOIX DE LA VOITURE", "CHOOSE YOUR CAR"), 31)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2(280, 158)
	colonne.add_child(image)
	for v in Catalogue.voituresDe("rally"):
		selecteur.add_item(v.nom)
		var i := selecteur.item_count - 1
		selecteur.set_item_metadata(i, v.id)
		if v.id == Catalogue.rallyeChoisi(App.reglages): selecteur.select(i)
	colonne.add_child(selecteur)
	selecteur.custom_minimum_size.y = 44
	selecteur.item_selected.connect(_affiche)
	_affiche(selecteur.selected)
	_bouton(Textes.t("rallyesTitle"), func():
		App.reglages.voitureRallye = selecteur.get_item_metadata(selecteur.selected)
		App.sauve()
		App.aller("speciales"))
	_bouton(Textes.t("backWord"), func(): App.aller("accueil"))
	selecteur.grab_focus.call_deferred()

func _affiche(i: int) -> void:
	image.texture = load("res://images/vignettes/%s-0.png" % selecteur.get_item_metadata(i))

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
