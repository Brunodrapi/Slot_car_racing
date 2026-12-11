## Les résultats : le classement, les temps, les écarts, les pénalités et les meilleurs tours.
class_name Resultats
extends Control

var course: Course
var fond: Texture2D
var boutons: Array[Bouton] = []
var podium := false               # le podium du championnat fini (ResultatsTel, au téléphone tenu debout)
var bPodium: Bouton = null
var cartes := []                  # les trois premiers du championnat, leurs voitures chargées (Podium.donnees)
var drapeauPodium: Texture2D


func _init(c: Course, avecPodium := false) -> void:
	course = c
	podium = avecPodium and _champFini()


## Le championnat vient de se terminer : il a un podium.
func _champFini() -> bool:
	return not App.championnatResultats.is_empty() and not Championnat.suite(App.championnatResultats)


func _classement() -> Array:
	return ChampTel.classement(App.championnatResultats, Reseau.net.pid if course.netDrive != null else "joueur")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond = load("res://images/interface/paddock.webp")
	var choix := [[Textes.t("retry"), Style.ROUGE, func(): App.aller("course")], [Textes.t("stagesTitle") if App.reglages.mode == "rally" else Textes.t("paddock"), Style.NUIT_PLEINE, func(): App.aller("paddock", { mode = App.reglages.mode })]]
	if course.netDrive != null:
		# en ligne : la table reste ouverte, et c'est l'hôte qui relance
		choix = [[Textes.t("backToTable"), Style.ROUGE, func(): App.retourTable()], [Textes.t("leaveTable"), Style.NUIT_PLEINE, func(): Reseau.net.leave(); App.enLigne = null; App.aller("accueil")]]
	# un championnat solo fini : le premier bouton mène déjà au paddock, le second au menu
	if _champFini() and course.netDrive == null: choix[1] = [Tel.t("menu"), Style.NUIT_PLEINE, func(): App.aller("accueil")]
	if not App.championnatResultats.is_empty():
		var suite := Championnat.suite(App.championnatResultats)
		var titre := Textes.t("mancheSuivante" if suite else ("backToTable" if course.netDrive != null else "paddock"))
		if course.netDrive != null and not course.netDrive.host: titre = Textes.t("backToTable")
		choix[0] = [titre, Style.ROUGE, App.sessionSuivante]
	for d in choix:
		var b := Bouton.new(d[0], d[1], Style.CREME, 26)
		b.centre = true
		b.pressed.connect(d[2])
		add_child(b)
		boutons.append(b)
	# le championnat fini : son podium, et le retour au classement de la course
	if _champFini():
		bPodium = Bouton.new(Tel.t("voirPodium"), Style.JAUNE, Style.ENCRE, 22)
		bPodium.centre = true
		bPodium.pressed.connect(func():
			podium = not podium
			_boutonsPodium())
		add_child(bPodium)
		# les images du podium avant son dessin : chargées pendant, elles sortiraient blanches
		cartes = Podium.donnees(_classement(), course)
		drapeauPodium = Podium.drapeau(course)
		_boutonsPodium()
	resized.connect(_place)
	_place()
	(boutons[0] if boutons[0].visible else boutons[1]).grab_focus.call_deferred()


## Les boutons du podium (la maquette) : CLASSEMENT COMPLET en rouge ; seul, MENU en crème, sans le PADDOCK
## (il revient avec le classement). Le classement : VOIR LE PODIUM, et les boutons de la course.
func _boutonsPodium() -> void:
	bPodium.libelle(Tel.t("classementComplet") if podium else Tel.t("voirPodium"))
	bPodium.fond = Podium.ROUGE if podium else Style.JAUNE
	bPodium.encre = Style.CREME if podium else Style.ENCRE
	if course.netDrive == null:
		boutons[0].visible = not podium
		boutons[1].fond = Podium.CREME if podium else Style.NUIT_PLEINE
		boutons[1].encre = Podium.NOIR if podium else Style.CREME
		boutons[1].queue_redraw()
		(boutons[1] if podium else boutons[0]).grab_focus.call_deferred()
	bPodium.queue_redraw()
	_place()


## Ce que l'écran montre, pour le refaire au téléphone remis debout (App._tourne) : le podium gardé.
func optionsEcran() -> Dictionary:
	return { podium = podium }


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if course.netDrive != null: App.retourTable()
		else: App.aller("paddock", { mode = App.reglages.mode })


## L'hôte continue d'envoyer le classement aux invités pendant que les résultats s'affichent.
func _process(_dt: float) -> void:
	var d = course.netDrive
	if d != null and d.host and Reseau.net.state == "playing": d.afterFrame(0.0, 0.0)
	# le spectateur suit l'hôte : l'hôte revenu à la table, ou déjà reparti, il y retourne de lui-même (et de
	# là dans la course suivante) ; avant, il restait sur les résultats jusqu'à ce qu'on le touche
	if course.spectator and Reseau.net.suitHote(): App.retourTable()


func _cadre() -> Rect2:
	var w := minf(900, size.x - 40)
	return Rect2((size.x - w) / 2, 20, w, size.y - 110)


func _place() -> void:
	var r := _cadre()
	var premier := minf(320, r.size.x * 0.56) if not App.championnatResultats.is_empty() else 220.0
	boutons[0].size = Vector2(premier, 56); boutons[0].position = Vector2(r.end.x - premier, size.y - 76)
	boutons[1].size = Vector2(200, 56); boutons[1].position = Vector2(r.end.x - premier - 220, size.y - 76)
	if bPodium:
		bPodium.size = Vector2(280, 56); bPodium.position = Vector2(boutons[1].position.x - 300, size.y - 76)
		# seul, au podium : MENU puis CLASSEMENT COMPLET, au bout à droite
		if podium and course.netDrive == null:
			bPodium.position.x = r.end.x - bPodium.size.x
			boutons[1].position.x = bPodium.position.x - 220
	queue_redraw()


func _draw() -> void:
	Style.couvre(self, fond, Rect2(Vector2.ZERO, size), 0.4)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.09, 0.1, 0.55))
	var r := _cadre()
	if podium:
		Podium.paysage(self, Rect2(r.position.x, r.position.y, r.size.x, r.size.y + 4), cartes, drapeauPodium)
		return
	Style.biseau(self, Rect2(r.position.x, r.position.y, r.size.x, 64), Style.NUIT_PLEINE, 0)
	Style.damier(self, Rect2(r.position.x + 4, r.position.y, 70, 64), 4, Style.CREME, Style.NUIT_PLEINE)
	# le spectateur n'a pas de voiture : le titre est « Résultats », aucune ligne n'est la sienne
	var p: Voiture = null if course.spectator else course.player
	var titre := Textes.t("rally" if course.rallye else ("training" if course.entrainement else "timeTrial")) if course.mode == "timetrial" else (Textes.t("resultsTitle") if p == null else Textes.t("finishPos", [course.positionOf(p), course.cars.size()]))
	Style.texte(self, titre, r.position + Vector2(90, 46), 38, Style.CREME)
	# le logo du jeu au bout du bandeau, comme la barre du titre des menus ; le circuit à sa gauche
	var logo := Style.tex(Style.LOGO)
	var lw := minf(150.0, r.size.x * 0.22)
	var lh := lw * logo.get_height() / logo.get_width()
	draw_texture_rect(logo, Rect2(r.end.x - 12 - lw, r.position.y + 32 - lh / 2, lw, lh), false)
	# (le rallye : le nom de la spéciale, dans la langue du jeu)
	var nomPiste := Textes.t("stage_" + Rallye.speciale(App.reglages)) if App.reglages.mode == "rally" else str(course.track.nom).to_upper()
	Style.texte(self, nomPiste, r.position + Vector2(90, 46), 22, Style.PAPIER, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 104 - lw - 16)
	if course.dureeSession > 0:
		draw_rect(Rect2(r.position.x + 74, r.position.y + 8, r.size.x * 0.54, 54), Style.NUIT_PLEINE)
		Style.texte(self, Textes.t(course.phase), r.position + Vector2(90, 46), 34, Style.CREME)
	var y := r.position.y + 80
	var cols := [0.0, 50.0, 400.0, 520.0, 630.0, 740.0]
	var tetes := ["", Textes.t("colDriver"), Textes.t("colTime"), Textes.t("colGap"), Textes.t("colPenalty"), Textes.t("colBest")]
	for i in tetes.size():
		Style.texte(self, tetes[i], Vector2(r.position.x + 14 + cols[i], y + 18), 16, Style.PAPIER)
	y += 28
	var programme := App.championnatResultats
	var totaux: Dictionary = programme.get("points", {})
	var espace := 86 if not totaux.is_empty() else 0
	if espace > 0:
		Style.texte(self, Textes.t("pointsSession"), Vector2(r.end.x - 65, y - 10), 14, Style.PAPIER)
	var h := minf(40, (r.end.y - y - espace) / maxf(1, course.results.size()))
	for res in course.results:
		var c: Voiture = res.car
		var moi := c == p
		Style.biseau(self, Rect2(r.position.x, y, r.size.x, h - 4), Style.PAPIER if moi else Color("#171b19e6"))
		var ink := Style.ENCRE if moi else Style.PAPIER
		var b := y + h / 2 + 6
		var sz := int(minf(22, h * 0.55))
		Style.texte(self, str(res.pos), Vector2(r.position.x + 18, b), sz, ink)
		draw_rect(Rect2(r.position.x + 50, y + h / 2 - 8, 12, 12), Color(Catalogue.donnees.livreries[c.livery].body))
		Style.texte(self, str(c.nom).to_upper(), Vector2(r.position.x + 70, b), sz, ink)
		Style.texte(self, str(c.cls.nom).to_upper(), Vector2(r.position.x + 70 + 130, b), int(sz * 0.75), Color(ink, 0.75), HORIZONTAL_ALIGNMENT_LEFT, 190)
		Style.texte(self, Textes.t("abandonRes") if res.get("abandon", false) else Style.temps(res.temps), Vector2(r.position.x + 14 + cols[2], b), sz, Color("#e2533f") if res.get("abandon", false) else ink)
		Style.texte(self, "+%.3f" % res.ecart if res.ecart > 0 else "", Vector2(r.position.x + 14 + cols[3], b), sz, ink)
		Style.texte(self, "+%.1f s" % res.penalite if res.penalite > 0.05 else "", Vector2(r.position.x + 14 + cols[4], b), sz, Color("#e2533f") if res.penalite > 0.05 else ink)
		Style.texte(self, Style.temps(res.meilleur), Vector2(r.position.x + 14 + cols[5], b), sz, ink)
		if espace > 0: Style.texte(self, Championnat.formatPoints(float(res.points)), Vector2(r.end.x - 58, b), sz, ink)
		y += h
	if not totaux.is_empty():
		# le même ordre que partout (ChampTel.classement : les égalités départagées de la même façon)
		var ordre := _classement().map(func(l): return { nom = l.nom, total = l.pts })
		Style.texte(self, Textes.t("championnat"), Vector2(r.position.x + 14, y + 22), 18, Style.CREME)
		var col := r.size.x / 3
		for i in mini(ordre.size(), 12):
			var score: Dictionary = ordre[i]
			Style.texte(self, "%d. %s   %s" % [i + 1, score.nom, Championnat.formatPoints(float(score.total))], Vector2(r.position.x + 14 + col * (i % 3), y + 42 + 14 * floori(i / 3.0)), 13, Style.PAPIER,
				HORIZONTAL_ALIGNMENT_LEFT, col - 18)
	# le palmarès (js/ui.js, tropheeResultat) : le trophée gagné, ou ce qui manquait
	var tr: Dictionary = App.dernierTrophee if App.derniereCourse == course else {}
	if not tr.is_empty():
		var yb := size.y - 76
		if tr.raison == "tours":
			Style.texte(self, Textes.t("tropheeTours", Palmares.TOURS_MIN), Vector2(r.position.x, yb + 34), 18, Style.PAPIER)
		elif tr.nouveau:
			draw_texture_rect(Palmares.texture(tr.rang, 56), Rect2(r.position.x, yb, 56, 56), false)
			Style.texte(self, Textes.t("tropheeNouveau", Palmares.nom(tr.rang)), Vector2(r.position.x + 64, yb + 26), 20, Style.CREME, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 520)
			var e := Mondial.nuage()
			draw_texture_rect(Palmares.nuage(e, 26), Rect2(r.position.x + 64, yb + 34, 26, 19), false)
			Style.texte(self, Textes.t("nuage_" + e), Vector2(r.position.x + 96, yb + 50), 15, Style.PAPIER)
		else:
			draw_texture_rect(Palmares.texture(tr.ancien, 28), Rect2(r.position.x, yb + 14, 28, 28), false)
			Style.texte(self, Textes.t("tropheeAcquis", Palmares.nom(tr.ancien)), Vector2(r.position.x + 34, yb + 34), 18, Style.PAPIER, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 480)
