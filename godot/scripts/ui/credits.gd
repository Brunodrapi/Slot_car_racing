## LES CRÉDITS : tout ce que GRIP doit à d'autres, et sous quelle licence — la musique, le moteur sonore et
## les prises des moteurs, les tracés des circuits, la police, les drapeaux, le moteur du jeu (Godot) et les
## composants qu'il embarque, le multijoueur, la version Steam. Le détail, et ce que chaque licence exige :
## LICENCES.md, à la racine du dépôt.
##
## Il s'ouvre depuis les réglages (le bouton CRÉDITS), par-dessus eux : en course aussi, quand les réglages
## viennent de la pause. Au thème des réglages : la barre du titre, les cartes crème bordées d'encre, la police
## du jeu ; au téléphone sur le papier, sur ordinateur sur le paddock. La page défile (le doigt, la molette).
class_name Credits
extends Control

const TEXTE := Color("#20251f")
const MUET := Color("#5e594c")
const CARTE := Color("#fff0d2")
const ROUGE := Color("#c82520")
const FOND_TEL := Color("#efe2c4")

var cadre: Control
var retour: Bouton
var doigt: Doigt
var portrait := false
var defile := 0.0
var hauteur := 0.0
var fondPaddock: Texture2D
var _cartes := []           # [rect, titre, [[texte, taille, couleur, lignes]…]] : la mise en page, relue par le dessin


## Les crédits, section par section : [titre, [[ligne, discrète ?]…]].
static func sections() -> Array:
	var en := Textes.langue() == "en"
	var t := func(fr: String, an: String) -> String: return an if en else fr
	return [
		[t.call("MUSIQUE", "MUSIC"), [
			[t.call("« Too Cool », Kevin MacLeod (incompetech.com) — la musique des menus.", "“Too Cool”, Kevin MacLeod (incompetech.com) — the menu music."), false],
			[t.call("Licence Creative Commons Attribution 4.0 (creativecommons.org/licenses/by/4.0).", "Licensed under Creative Commons: By Attribution 4.0 (creativecommons.org/licenses/by/4.0)."), true]]],
		[t.call("MOTEUR SONORE", "ENGINE SOUND"), [
			[t.call("engine-audio, Mark Oosting (markeasting) — le son des moteurs et ses prises enregistrées (github.com/markeasting/engine-audio).",
				"engine-audio, Mark Oosting (markeasting) — the engine sound and its recordings (github.com/markeasting/engine-audio)."), false],
			[t.call("Licence MIT, © 2025 Mark Oosting.", "MIT License, © 2025 Mark Oosting."), true]]],
		[t.call("CIRCUITS", "TRACKS"), [
			[t.call("Les quatorze tracés sont relevés dans OpenStreetMap : © les contributeurs d'OpenStreetMap.",
				"The fourteen layouts are surveyed from OpenStreetMap: © OpenStreetMap contributors."), false],
			[t.call("Open Database License 1.0 (opendatacommons.org/licenses/odbl/1-0).", "Open Database License 1.0 (opendatacommons.org/licenses/odbl/1-0)."), true]]],
		[t.call("RALLYES", "RALLIES"), [
			[t.call("Les routes des spéciales sont relevées dans OpenStreetMap : © les contributeurs d'OpenStreetMap (Open Database License 1.0). Là où la route y manque, elle suit des cartes de fans des spéciales.",
				"The stage roads are surveyed from OpenStreetMap: © OpenStreetMap contributors (Open Database License 1.0). Where a road is missing there, it follows fan maps of the stages."), false],
			[t.call("Les altitudes viennent d'OpenTopoData (opentopodata.org) : EU-DEM (produit avec des données Copernicus financées par l'Union européenne), SRTM (NASA) et ASTER GDEM (METI et NASA).",
				"Elevations come from OpenTopoData (opentopodata.org): EU-DEM (produced using Copernicus data funded by the European Union), SRTM (NASA) and ASTER GDEM (METI and NASA)."), true]]],
		[t.call("POLICE", "FONT"), [
			[t.call("Barlow Condensed, © 2017 The Barlow Project Authors (github.com/jpt/barlow).", "Barlow Condensed, © 2017 The Barlow Project Authors (github.com/jpt/barlow)."), false],
			[t.call("SIL Open Font License 1.1.", "SIL Open Font License 1.1."), true]]],
		[t.call("DRAPEAUX", "FLAGS"), [
			[t.call("flag-icons, © 2013 Panayiotis Lipiridis (github.com/lipis/flag-icons).", "flag-icons, © 2013 Panayiotis Lipiridis (github.com/lipis/flag-icons)."), false],
			[t.call("Licence MIT.", "MIT License."), true]]],
		[t.call("MOTEUR DU JEU", "GAME ENGINE"), [
			[t.call("Godot Engine, © 2014-présent les contributeurs de Godot ; © 2007-2014 Juan Linietsky, Ariel Manzur (godotengine.org).",
				"Godot Engine, © 2014-present Godot Engine contributors; © 2007-2014 Juan Linietsky, Ariel Manzur (godotengine.org)."), false],
			[t.call("Licence MIT. La partie C++ du jeu (la physique, la course) s'appuie sur godot-cpp, sous la même licence.",
				"MIT License. The game's C++ part (physics, race) is built on godot-cpp, under the same license."), true]]],
		[t.call("MULTIJOUEUR", "MULTIPLAYER"), [
			[t.call("Les tables en ligne parlent le protocole de PeerJS (licence MIT, peerjs.com) et passent par son serveur de mise en relation.",
				"Online tables speak the PeerJS protocol (MIT License, peerjs.com) and meet through its signalling server."), false],
			[t.call("Versions à installer : l'extension webrtc-native de Godot (MIT), avec libdatachannel et libjuice (Mozilla Public License 2.0, sources sur github.com/paullouisageneau), libsrtp et usrsctp (BSD), Mbed TLS (Apache 2.0) et plog (MIT).",
				"Installed versions: Godot's webrtc-native extension (MIT), with libdatachannel and libjuice (Mozilla Public License 2.0, sources at github.com/paullouisageneau), libsrtp and usrsctp (BSD), Mbed TLS (Apache 2.0) and plog (MIT)."), true]]],
		["STEAM", [
			[t.call("GodotSteam, © 2015-présent GP Garcia, Chris Ridenour et contributeurs (godotsteam.com) — licence MIT.",
				"GodotSteam, © 2015-present GP Garcia, Chris Ridenour and contributors (godotsteam.com) — MIT License."), false],
			[t.call("Steamworks SDK, © Valve Corporation (version Steam).", "Steamworks SDK, © Valve Corporation (Steam version)."), true]]],
	]


## Les composants que Godot embarque, et leur licence (Engine.get_copyright_info) : « nom — licence ».
static func composantsGodot() -> PackedStringArray:
	var l := PackedStringArray()
	for c in Engine.get_copyright_info():
		if String(c.name) == "Godot Engine": continue
		var lic := []
		for p in c.parts:
			var n := String(p.license).replace("Expat", "MIT")
			if not n in lic: lic.append(n)
		l.append("%s — %s" % [c.name, ", ".join(lic)])
	return l


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	fondPaddock = load("res://images/interface/paddock.webp")
	cadre = Control.new()
	cadre.draw.connect(_dessine)
	add_child(cadre)
	doigt = Doigt.new(cadre, _defile)
	retour = Bouton.new("", Color(0, 0, 0, 0), Color("#fff1d5"), 14)
	retour.coupe = 0
	retour.set_meta("sansCadre", true)
	retour.pressed.connect(ferme)
	cadre.add_child(retour)
	resized.connect(_place)
	_place()
	if not Style.tactile(): retour.grab_focus.call_deferred()


func ferme() -> void:
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		ferme()


func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_DOWN or e.button_index == MOUSE_BUTTON_WHEEL_UP):
		_defile(60.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0)
		get_viewport().set_input_as_handled()
	elif portrait:
		doigt.entree(e)


func _process(dt: float) -> void:
	if portrait: doigt.avance(dt)


func _defile(d: float) -> void:
	var k := cadre.scale.y
	defile = clampf(defile + d, 0, maxf(0, hauteur - size.y / k))
	cadre.position.y = -defile * k


# ---------- la mise en page ----------
func _place() -> void:
	portrait = size.x < size.y
	var W := 390.0 if portrait else 1440.0
	var k := size.x / W if portrait else minf(size.x / 1440.0, size.y / 900.0)
	cadre.scale = Vector2(k, k)
	cadre.position.x = 0.0 if portrait else (size.x - 1440 * k) / 2
	var barre := Rect2(14, 12, 362, 64) if portrait else Rect2(20, 12, 1400, 65)
	retour.position = barre.position
	retour.size = Vector2(73, 64) if portrait else Vector2(119, 65)
	retour.dessinPlus = BarreTitre.retourTel.bind(retour) if portrait else BarreTitre.retourPC.bind(retour)
	# au téléphone, une colonne ; sur ordinateur, deux (les composants de Godot sur toute la largeur, dessous)
	var cols := 1 if portrait else 2
	var x0 := 14.0 if portrait else 20.0
	var larg := 362.0 if portrait else 1400.0
	var ecart := 16.0
	var wc := (larg - ecart * (cols - 1)) / cols
	var pad := 14.0 if portrait else 20.0
	var y := barre.end.y + (14.0 if portrait else 20.0)
	_cartes = []
	var secs := Credits.sections()
	var i := 0
	while i < secs.size():
		var hRang := 0.0
		var rang := []
		for c in cols:
			if i + c >= secs.size(): break
			var s: Array = secs[i + c]
			var blocs := []
			var h := pad + 30.0
			for ligne in s[1]:
				var taille := 14 if ligne[1] else 16
				var lh := 18.0 if ligne[1] else 21.0
				var lignes := Paddock._lignes(String(ligne[0]), taille, wc - 2 * pad)
				blocs.append([lignes, taille, MUET if ligne[1] else TEXTE, lh])
				h += lh * lignes.size() + 6
			h += pad - 6
			hRang = maxf(hRang, h)
			rang.append([x0 + c * (wc + ecart), s[0], blocs])
		for r in rang: _cartes.append([Rect2(r[0], y, wc, hRang), r[1], r[2]])
		y += hRang + ecart
		i += cols
	# les composants de Godot : une carte sur toute la largeur, en petit, sur une, deux ou trois colonnes
	var comp := Credits.composantsGodot()
	var cc := 1 if portrait else 3
	var wcol := (larg - 2 * pad - 20 * (cc - 1)) / cc
	var colonnes := []
	var parCol := ceili(comp.size() / float(cc))
	var hMax := 0.0
	for c in cc:
		var bloc := PackedStringArray()
		for j in range(c * parCol, mini(comp.size(), (c + 1) * parCol)):
			for l in Paddock._lignes(comp[j], 12, wcol): bloc.append(l)
		colonnes.append(bloc)
		hMax = maxf(hMax, 15.0 * bloc.size())
	var intro := Paddock._lignes(Textes.t("crComposants", comp.size()), 14, larg - 2 * pad)
	var hC := pad + 30.0 + 18.0 * intro.size() + 8 + hMax + pad
	_cartes.append([Rect2(x0, y, larg, hC), Textes.t("crGodotTitre"), [], intro, colonnes, wcol])
	y += hC + 24
	hauteur = y
	cadre.size = Vector2(W, hauteur)
	_defile(0)
	cadre.queue_redraw()
	queue_redraw()


# ---------- le dessin ----------
func _draw() -> void:
	if size.x < size.y:
		draw_rect(Rect2(Vector2.ZERO, size), FOND_TEL)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#202822"))
		if fondPaddock: Style.couvre(self, fondPaddock, Rect2(Vector2.ZERO, size), 0.5)


func _dessine() -> void:
	var ci := cadre
	var barre := Rect2(14, 12, 362, 64) if portrait else Rect2(20, 12, 1400, 65)
	if portrait: BarreTitre.tel(ci, barre, Textes.t("crTitre"))
	else: BarreTitre.pc(ci, barre, Textes.t("crTitre"))
	var pad := 14.0 if portrait else 20.0
	for c in _cartes:
		var r: Rect2 = c[0]
		if not portrait: ci.draw_rect(Rect2(r.position + Vector2(5, 6), r.size), Color(0.09, 0.106, 0.098, 0.33))
		ci.draw_rect(r, CARTE)
		ci.draw_rect(r.grow(-1), TEXTE, false, 2)
		# le titre de la carte, sur sa bande rouge penchée
		var tt := String(c[1])
		var wt := Style.largeur(tt, 20) + 34
		ci.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 2, r.position.y + 2), Vector2(r.position.x + 2 + wt, r.position.y + 2),
			Vector2(r.position.x + wt - 8, r.position.y + 32), Vector2(r.position.x + 2, r.position.y + 32)]), ROUGE)
		Style.texte(ci, tt, Vector2(r.position.x + pad, r.position.y + 25), 20, Color("#fff1d5"))
		var y := r.position.y + pad + 30.0
		for b in c[2]:
			var lignes: PackedStringArray = b[0]
			for j in lignes.size(): Style.texte(ci, lignes[j], Vector2(r.position.x + pad, y + b[3] * j + b[3] * 0.78), b[1], b[2])
			y += b[3] * lignes.size() + 6
		# la carte des composants de Godot : son introduction, puis ses colonnes
		if c.size() > 3:
			var intro: PackedStringArray = c[3]
			for j in intro.size(): Style.texte(ci, intro[j], Vector2(r.position.x + pad, y + 18 * j + 14), 14, MUET)
			y += 18.0 * intro.size() + 8
			var cols: Array = c[4]
			for k in cols.size():
				var bloc: PackedStringArray = cols[k]
				var x := r.position.x + pad + k * (float(c[5]) + 20)
				for j in bloc.size(): Style.texte(ci, bloc[j], Vector2(x, y + 15 * j + 12), 12, TEXTE)
