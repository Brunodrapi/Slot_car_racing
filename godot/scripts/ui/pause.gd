## La pause : reprendre, recommencer, les réglages, comment jouer, quitter (js/ui.js). Au doigt, tout se met à l'échelle du
## téléphone (un point de la maquette vaut un point de l'écran, Style.echelleTactile) : sans cela, les
## boutons faisaient le tiers de leur taille sur un iPhone, qui a trois pixels par point.
class_name Pause
extends Control

var jeu
var boutons: Array[Bouton] = []
# Le mode RÉGLER (js/ui.js, pauseScreen et enregistreReglage) : le nom de la configuration, et l'enregistrer
var regNom: LineEdit
var regEnreg: Bouton
var regMessage := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var reglages := [Textes.t("settings"), Style.NUIT_PLEINE, Style.CREME, func(): jeu.ouvreReglages()]
	var comment := [Textes.t("howto"), Style.NUIT_PLEINE, Style.CREME, func(): jeu.ouvreCommentJouer()]
	var choix := [[Textes.t("resume"), Color("#ffd400"), Style.ENCRE, func(): jeu.basculePause()],
			[Textes.t("restart"), Style.NUIT_PLEINE, Style.CREME, func(): jeu.recommence()], reglages, comment,
			[Textes.t("quit"), Style.NUIT_PLEINE, Style.CREME, func(): jeu.quitte()]]
	if jeu.enLigne != null:
		# en ligne, on ne recommence pas seul : on reprend, les réglages, comment jouer, ou la table
		choix = [choix[0], reglages, comment, [Textes.t("backToTable"), Style.NUIT_PLEINE, Style.CREME, func(): jeu.quitte()]]
	for d in choix:
		var b := Bouton.new(d[0], d[1], d[2], 24)
		b.centre = true
		b.pressed.connect(d[3])
		add_child(b)
		boutons.append(b)
	resized.connect(_place)
	_place()


func ouvre() -> void:
	regMessage = ""
	if jeu.course and jeu.course.reglage and regNom == null:
		regNom = LineEdit.new()
		regNom.max_length = 24
		regNom.placeholder_text = Textes.t("regDefaut")
		regNom.add_theme_font_size_override("font_size", 20)
		add_child(regNom)
		regEnreg = Bouton.new(Textes.t("regEnreg"), Style.ROUGE, Style.CREME, 20)
		regEnreg.centre = true
		regEnreg.pressed.connect(_enregistre)
		add_child(regEnreg)
	if regNom:
		var c := ReglageFrein.active(App.reglages.circuit, jeu.voitureId)
		regNom.text = String(c.get("nom", ""))
	_place()
	queue_redraw()
	# au clavier et à la manette, REPRENDRE a la main ; au doigt, rien n'est pris d'avance
	if not Style.tactile(): boutons[0].grab_focus()


## Enregistrer le réglage en cours sous un nom : sans nom, celui de la configuration active, sinon
## « Par défaut ». Le même nom complète la configuration (un circuit à la fois) au lieu de la remplacer.
func _enregistre() -> void:
	var c := ReglageFrein.active(App.reglages.circuit, jeu.voitureId)
	var nom := regNom.text.strip_edges()
	if nom == "": nom = String(c.get("nom", "")) if not c.is_empty() else Textes.t("regDefautNom")
	ReglageFrein.pose(nom, App.reglages.circuit, jeu.voitureId, jeu.course.frein)
	App.sauve()
	regNom.text = nom
	regMessage = Textes.t("regFait", nom)
	queue_redraw()


## L'échelle : au doigt, celle du téléphone ; sinon 1.
func _k() -> float:
	return Style.echelleTactile(size) if Style.tactile() else 1.0


## D'un bouton au suivant : au doigt 72 points, moins s'il le faut pour tenir (un téléphone couché est bas).
func _pas() -> float:
	var k := _k()
	if not Style.tactile(): return 58.0 * k
	return clampf((size.y - (96.0 + (220.0 if regNom else 0.0)) * k) / maxf(1, boutons.size()), 44.0 * k, 72.0 * k)


## Le haut des boutons : sous le titre, et le tout tient dans l'écran.
func _y0() -> float:
	var k := _k()
	var pas := _pas()
	var bloc := pas * boutons.size() + (220.0 * k if regNom else 0.0)
	return clampf(size.y * (0.24 if regNom else 0.38), 80.0 * k, maxf(80.0 * k, size.y - bloc - 12 * k))


func _place() -> void:
	var k := _k()
	var doigt := Style.tactile()
	var bw := (minf(320.0, size.x / k - 48) if doigt else 260.0) * k
	var pas := _pas()
	var bh := pas - (12.0 if doigt else 10.0) * k
	var y0 := _y0()
	for i in boutons.size():
		boutons[i].size = Vector2(bw, bh)
		boutons[i].taille = roundi((28.0 if doigt else 24.0) * k)
		boutons[i].position = Vector2((size.x - bw) / 2, y0 + i * pas)
	if regNom:
		var y := y0 + boutons.size() * pas + 62 * k
		var rw := minf(360.0, size.x / k - 32) * k
		regNom.size = Vector2(rw, 40 * k)
		regNom.add_theme_font_size_override("font_size", roundi(20 * k))
		regNom.position = Vector2((size.x - rw) / 2, y)
		regEnreg.size = Vector2(rw, 46 * k)
		regEnreg.taille = roundi(20 * k)
		regEnreg.position = Vector2((size.x - rw) / 2, y + 50 * k)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.09, 0.62))
	var k := _k()
	var y0 := _y0()
	# le logo du jeu (Style.LOGO), au-dessus du titre
	var logo := Style.tex(Style.LOGO)
	var lw := minf(300.0 * k, size.x * 0.6)
	var lh := lw * logo.get_height() / logo.get_width()
	if y0 - 74 * k - lh > 8: draw_texture_rect(logo, Rect2((size.x - lw) / 2, y0 - 74 * k - lh, lw, lh), false)
	Style.texte(self, Textes.t("pause"), Vector2(0, y0 - 26 * k), roundi(44 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if regNom and jeu.course:
		var pas := _pas()
		var y := y0 + boutons.size() * pas + 50 * k
		var f := ("%.2f" % jeu.course.frein).replace(".", "," if Textes.langue() == "fr" else ".")
		Style.texte(self, Textes.t("regTitre") + " — ×" + f, Vector2(0, y), roundi(24 * k), Color("#ffd400"), HORIZONTAL_ALIGNMENT_CENTER, size.x)
		var w := minf(560 * k, size.x - 40 * k)
		var x := (size.x - w) / 2
		Style.texte(self, regMessage if regMessage != "" else Textes.t("regAide"), Vector2(x, y + 132 * k), roundi(15 * k), Color("#5be07a") if regMessage != "" else Color("#cfd3dc"), HORIZONTAL_ALIGNMENT_CENTER, w)
		Style.texte(self, Textes.t("regPortee"), Vector2(x, y + 156 * k), roundi(13 * k), Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_CENTER, w)
