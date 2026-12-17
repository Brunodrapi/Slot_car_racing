## L'ÉCRAN DU NOM (js/ui.js, nomScreen), qu'on ne traverse qu'une fois : avant le premier menu, tant que le
## nom n'est pas choisi (App.aller). Le bouton reste éteint tant que le nom ne vaut rien : c'est lui qui
## porte la règle (lettres et chiffres, de 2 à 14), pas un message d'erreur après coup.
##
## Au clavier, un champ, qui se nettoie à la frappe. Au doigt dans la version web, la case ouvre la fenêtre
## de saisie du navigateur (App.demandeTexte) : c'est elle qui fait venir le clavier du téléphone.
##
## Au premier lancement, le nom d'office y est déjà : Pilot et son numéro (App.nomOffice), tout sélectionné
## au clavier pour qu'une frappe le remplace. Il arrive de la base en une fraction de seconde : tant qu'il
## n'est pas là, la case attend, vide ; il ne remplace jamais ce que le joueur a commencé à taper.
class_name EcranNom
extends Control

var cadre: Control
var boite: VBoxContainer
var saisi := ""
var champ: LineEdit
var lu: Label
var bouton: ToucheTel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var n := String(App.reglages.nom)
	saisi = "" if n in ["Pilote", "Driver"] else App.nomPropre(n)
	if saisi == "": saisi = App.nomOffice
	var fond := ColorRect.new()
	fond.color = Tel.PAPIER
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	cadre = Control.new()
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cadre)
	boite = Tel.boite(true, 14) as VBoxContainer
	boite.custom_minimum_size.x = 350
	cadre.add_child(boite)
	var logo := TextureRect.new()
	logo.texture = Style.tex(Style.LOGO)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(350, 110)
	boite.add_child(logo)
	boite.add_child(Tel.titre(Textes.t("nameTitle"), 30, Tel.ENCRE))
	boite.add_child(Tel.texte(Textes.t("nameWhy"), 16, Tel.ENCRE))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.border_color = Tel.ENCRE
	sb.set_border_width_all(2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	if App.saisieWeb():
		var case := ToucheTel.new(Color.WHITE)
		case.bord = Tel.ENCRE
		case.epaisseur = 2
		case.custom_minimum_size.y = 64
		case.marges(14, 0, 14, 0)
		lu = Tel.titre("", 32, Tel.ENCRE)
		lu.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		case.ajoute(lu)
		case.pressed.connect(_demande)
		boite.add_child(case)
	else:
		champ = LineEdit.new()
		champ.max_length = App.NOM_MAX
		champ.text = saisi
		champ.placeholder_text = "Pilot"
		champ.select_all_on_focus = true
		champ.custom_minimum_size.y = 64
		champ.add_theme_font_override("font", Style.racing())
		champ.add_theme_font_size_override("font_size", 32)
		champ.add_theme_color_override("font_color", Tel.ENCRE)
		champ.add_theme_color_override("caret_color", Tel.ENCRE)
		champ.add_theme_color_override("font_placeholder_color", Color(Tel.ENCRE, 0.35))
		# le nom d'office, sélectionné : lisible, dans les couleurs de l'écran
		champ.add_theme_color_override("selection_color", Color(Tel.ROUGE, 0.22))
		champ.add_theme_color_override("font_selected_color", Tel.ENCRE)
		champ.add_theme_stylebox_override("normal", sb)
		var sf := sb.duplicate() as StyleBoxFlat
		sf.border_color = Tel.ROUGE
		champ.add_theme_stylebox_override("focus", sf)
		champ.text_changed.connect(func(t: String):
			var propre := App.nomPropre(t)
			if propre != t:
				var c := champ.caret_column
				champ.text = propre
				champ.caret_column = mini(c, propre.length())
			saisi = propre
			_allume())
		champ.text_submitted.connect(func(_t): _valide())
		boite.add_child(champ)
		champ.grab_focus.call_deferred()
	boite.add_child(Tel.texte(Textes.t("nameRule", [App.NOM_MIN, App.NOM_MAX]), 13, Tel.ENCRE_DOUCE))
	bouton = Tel.gros(Textes.t("nameGo"), _valide, true, Tel.ROUGE, 28)
	boite.add_child(bouton)
	_allume()
	resized.connect(_place)
	_place.call_deferred()
	# (après l'écran : le numéro déjà gardé arrive tout de suite, et remplit la case)
	if saisi == "":
		App.nomOfficeChange.connect(_nomOffice, CONNECT_ONE_SHOT)
		App.demandeNomOffice()


## Un téléphone debout : 390 points de large ; un écran couché : la hauteur commande.
func _place() -> void:
	if size.x <= 0: return
	var k := size.x / 390.0 if size.x < size.y else size.y / 640.0
	cadre.scale = Vector2(k, k)
	var h := boite.get_combined_minimum_size().y
	boite.position = Vector2(20, 0)
	boite.size = Vector2(350, h)
	cadre.position = Vector2((size.x - 390 * k) / 2, maxf(0, (size.y - h * k) / 2))


func _allume() -> void:
	if lu:
		lu.text = saisi.to_upper() if saisi != "" else "PILOT"
		lu.add_theme_color_override("font_color", Tel.ENCRE if saisi != "" else Color(Tel.ENCRE, 0.3))
	bouton.eteint(not App.nomValide(saisi))


func _nomOffice() -> void:
	if saisi != "" or not is_inside_tree(): return
	saisi = App.nomOffice
	if champ:
		champ.text = saisi
		if champ.has_focus(): champ.select_all()
	_allume()


func _demande() -> void:
	var r = App.demandeTexte(Textes.t("namePrompt"), saisi)
	if r == null: return
	saisi = App.nomPropre(String(r).strip_edges())
	_allume()


func _valide() -> void:
	if not App.nomValide(saisi): return
	App.reglages.nom = saisi
	App.reglages.nomChoisi = true
	App.sauve()
	App.aller("accueil")
