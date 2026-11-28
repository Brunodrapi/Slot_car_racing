## LA BOÎTE NOIRE (web/boite-noire.js) : savoir pourquoi la page s'est arrêtée sur un téléphone qu'on n'a
## pas sous la main. Le jeu dit à la page ce qu'il fait, toutes les deux secondes (journal) ; au lancement
## qui suit un arrêt net, il montre ce que la page avait noté (AvisArret) : à l'écran ou en arrière-plan,
## depuis quand, sur quel écran, avec quelle mémoire. Tout reste sur l'appareil.
class_name BoiteNoire
extends RefCounted


## Ce que fait le jeu, pour la page (window.gripJournal).
static func journal() -> void:
	if not OS.has_feature("web"): return
	var e = App.ecran
	var net: Net = Reseau.net
	var d := { ecran = e.get_script().resource_path.get_file().get_basename() if e and e.get_script() else "",
		textures = roundi(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0),
		video = roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		ips = roundi(Engine.get_frames_per_second()), son = "echantillons" if Son.echantillons() else "stream" }
	if net.state != "off": d.table = { code = net.code, hote = net.creator, joueurs = net.members().size() }
	if e and "course" in e and e.course is Course:
		var c: Course = e.course
		d.course = { etat = c.state, temps = roundi(c.time), tour = c.player.lap + 1, voitures = c.cars.size(), circuit = String(c.track.id) }
	JavaScriptBridge.eval("window.gripJournal = %s" % JSON.stringify(d), true)


## Le dernier arrêt net, s'il vient d'avoir lieu (au lancement qui le suit), sinon {}.
static func dernier() -> Dictionary:
	if not OS.has_feature("web"): return {}
	var brut = JavaScriptBridge.eval("JSON.stringify(window.GRIP_ARRET || null)", true)
	var a = JSON.parse_string(String(brut)) if brut != null else null
	return a if a is Dictionary else {}


## L'heure d'un instant de la page (millisecondes depuis 1970), à l'heure de l'appareil.
static func heure(ms: float) -> String:
	var t := Time.get_datetime_dict_from_unix_time(int(ms / 1000.0) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	return "%02d:%02d" % [t.hour, t.minute]


static func _duree(ms: float) -> String:
	var mn := roundi(ms / 60000.0)
	return Textes.t("bnMinutes", mn) if mn >= 1 else Textes.t("bnSecondes", roundi(ms / 1000.0))


## Le nom d'un écran (le fichier de son script), en mots.
static func _nomEcran(f: String) -> String:
	for k in [["course", "bnEcCourse"], ["salon", "bnEcSalon"], ["resultats", "bnEcResultats"], ["paddock", "bnEcPaddock"],
			["championnat", "bnEcPaddock"], ["accueil", "bnEcMenu"], ["titre", "bnEcTitre"], ["reglages", "bnEcReglages"]]:
		if f.begins_with(k[0]): return Textes.t(k[1])
	return f


## L'arrêt en clair : ce qui s'est passé, puis le contexte, puis les derniers événements.
static func explique(a: Dictionary) -> PackedStringArray:
	var l := PackedStringArray()
	var vu := float(a.get("vu", 0))
	var relance := float(a.get("relance", vu))
	if not bool(a.get("visible", true)):
		var cache := float(a.get("cache", vu))
		l.append(Textes.t("bnArrierePlan", [heure(cache), heure(relance)]))
	else:
		l.append(Textes.t("bnEcran", heure(vu)))
	var jeu: Dictionary = a.get("jeu", {}) if a.get("jeu") is Dictionary else {}
	var ctx := PackedStringArray()
	ctx.append(Textes.t("bnDepuis", _duree(vu - float(a.get("debut", vu)))))
	if jeu.get("ecran"): ctx.append(Textes.t("bnEcranJeu", _nomEcran(String(jeu.ecran))))
	if jeu.get("course") is Dictionary:
		var c: Dictionary = jeu.course
		ctx.append(Textes.t("bnCourse", [String(c.get("circuit", "")), int(c.get("tour", 1)), int(c.get("voitures", 0)), int(c.get("temps", 0))]))
	if jeu.get("table") is Dictionary:
		ctx.append(Textes.t("bnTable", [String(jeu.table.get("code", "")), Textes.t("hostTag") if jeu.table.get("hote") else Textes.t("bnInvite")]))
	l.append(" · ".join(ctx))
	var mem := PackedStringArray()
	if a.get("tas"): mem.append(Textes.t("bnTas", int(a.tas)))
	if jeu.get("textures") != null: mem.append(Textes.t("bnTextures", [int(jeu.textures), int(jeu.get("video", 0))]))
	if a.get("gl"): mem.append(Textes.t("bnGL", int(a.gl)))
	if jeu.get("son"): mem.append(Textes.t("bnSon", String(jeu.son)))
	if jeu.get("ips") != null: mem.append("%d i/s" % int(jeu.ips))
	if mem.size(): l.append(" · ".join(mem))
	var ev: Array = a.get("ev", []) if a.get("ev") is Array else []
	var dits := PackedStringArray()
	for x in ev.slice(-6):
		if x is Array and x.size() >= 2: dits.append("%s %s" % [heure(float(x[0])), String(x[1])])
	if dits.size(): l.append(Textes.t("bnEvenements", ", ".join(dits)))
	var ua := String(a.get("ua", ""))
	var ios := RegEx.create_from_string("OS (\\d+)_(\\d+)").search(ua)
	if ios: l.append("iOS %s.%s" % [ios.get_string(1), ios.get_string(2)])
	return l


## L'avis du lancement qui suit un arrêt net : par-dessus tout, jusqu'à ce qu'on le touche (le temps
## d'en faire une capture d'écran).
class AvisArret extends CanvasLayer:
	var lignes: PackedStringArray

	func _init(l: PackedStringArray) -> void:
		lignes = l
		layer = 90

	func _ready() -> void:
		var fond := Control.new()
		fond.set_anchors_preset(Control.PRESET_FULL_RECT)
		fond.mouse_filter = Control.MOUSE_FILTER_STOP
		fond.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed: queue_free())
		add_child(fond)
		var vp := get_viewport().get_visible_rect().size
		var k := Style.echelleTactile(vp) if Style.tactile() else 1.0
		var boite := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#171c21f2")
		sb.border_color = Color("#e9be37")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(14)
		boite.add_theme_stylebox_override("panel", sb)
		boite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var largeur := minf(vp.x / k - 24, 560)
		boite.custom_minimum_size.x = largeur
		boite.scale = Vector2(k, k)
		boite.position = Vector2((vp.x - largeur * k) / 2, 12 * k)
		fond.add_child(boite)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boite.add_child(col)
		var titre := Label.new()
		titre.text = Textes.t("bnTitre")
		titre.add_theme_font_size_override("font_size", 22)
		titre.add_theme_color_override("font_color", Color("#e9be37"))
		col.add_child(titre)
		for i in lignes.size():
			var l := Label.new()
			l.text = lignes[i]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = largeur - 28
			l.add_theme_font_override("font", ThemeDB.fallback_font)
			l.add_theme_font_size_override("font_size", 16 if i == 0 else 13)
			l.add_theme_color_override("font_color", Style.CREME if i == 0 else Color("#b9c2c9"))
			col.add_child(l)
		var fin := Label.new()
		fin.text = Textes.t("bnFermer")
		fin.add_theme_font_size_override("font_size", 14)
		fin.add_theme_color_override("font_color", Color("#e9be37"))
		fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		col.add_child(fin)
