## L'ARRIVÉE AU TÉLÉPHONE (maquette, simuleArrivee et podium) : la course (les premiers et ta place), puis,
## en championnat, le classement mis à jour avec les places gagnées ou perdues ; après la dernière
## course, le podium. Les séances d'essais et de qualifications enchaînent sur la suivante.
class_name ResultatsTel
extends EcranTel

var course: Course
var champ := false            # le championnat seul, au téléphone
var estCourse := true
var podium := false
var enLigne := false          # une course de table
var champTable := false       # … d'un championnat de la table
var avantTable := {}          # le championnat de la table avant cette séance


func _init(c: Course, avecPodium := false) -> void:
	course = c
	nom = "resultats"
	podium = avecPodium
	optionsNom = { podium = podium }


func _ready() -> void:
	enLigne = course.netDrive != null
	champ = not enLigne and String(App.reglages.get("modeTel", "")) == "champ" and not App.championnatResultats.is_empty()
	champTable = enLigne and not App.championnatResultats.is_empty()
	if champ: estCourse = ChampTel.apresSeance(course)
	elif champTable:
		avantTable = App.enLigne.get("championnat", {}) if App.enLigne != null else {}
		estCourse = Championnat.compte(avantTable, course.phase)
	else: estCourse = course.phase == "course"
	super()


## L'hôte continue d'envoyer le classement aux invités pendant que les résultats s'affichent.
func _process(_dt: float) -> void:
	var d = course.netDrive
	if d != null and d.host and Reseau.net.state == "playing": d.afterFrame(0.0, 0.0)
	# le spectateur suit l'hôte : l'hôte revenu à la table, ou déjà reparti, il y retourne de lui-même (et de
	# là dans la course suivante) ; avant, il restait sur les résultats jusqu'à ce qu'on le touche
	if course.spectator and Reseau.net.suitHote(): App.retourTable()


func retour() -> void:
	if enLigne: App.retourTable()
	else: _paddock()


## Le classement du championnat montré ici : le seul, ou celui de la table.
func _classement() -> Array:
	if champTable: return ChampTel.classement(App.championnatResultats, Reseau.net.pid)
	return ChampTel.classement()


func _avant() -> Dictionary:
	if not champTable: return ChampTel.etat().get("avant", {})
	var avant := {}
	if not (avantTable.get("points", {}) as Dictionary).is_empty():
		var cl := ChampTel.classement(avantTable, "")
		for i in cl.size(): avant[cl[i].cle] = i + 1
	return avant


func _fini() -> bool:
	if champTable: return not Championnat.suite(App.championnatResultats)
	return not ChampTel.enCours()


## Les courses (ou manches) courues après celle-ci, et leur nombre.
func _compte() -> Vector2i:
	if champTable: return Vector2i(ChampTel.numeroDe(avantTable), ChampTel.nombreDe(avantTable))
	return Vector2i(ChampTel.courues(), ChampTel.nombre())


func _paddock() -> void:
	App.aller("paddock", { mode = "champ" if champ else App.reglages.mode })


func construit(v: Control) -> void:
	var fond := Control.new()
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond.draw.connect(func():
		var fp := Style.tex("res://images/interface/paddock.webp")
		if fp: Style.couvre(fond, fp, Rect2(Vector2.ZERO, fond.size), 0.4)
		# le podium laisse voir le paddock (la maquette), le classement se lit sur un fond sombre
		fond.draw_rect(Rect2(Vector2.ZERO, fond.size), Color(0.08, 0.09, 0.1, 0.5) if podium else Color("#0f1211ee")))
	v.add_child(fond)
	if podium:
		_podium(v)
		return
	var defile := DefileTel.new(0, 12, 14, 12, 14)
	defile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_child(defile)
	var boite := Tel.boite(true, 6)
	var cadre := Tel.fond(Tel.marge(boite, 16, 14, 16, 16), Tel.PAPIER, Tel.ENCRE, 3)
	cadre.mouse_filter = Control.MOUSE_FILTER_PASS
	boite.mouse_filter = Control.MOUSE_FILTER_PASS
	var centre := CenterContainer.new()
	centre.custom_minimum_size.y = H - 28
	centre.mouse_filter = Control.MOUSE_FILTER_PASS
	cadre.custom_minimum_size.x = Tel.W - 24
	centre.add_child(cadre)
	defile.contenu.add_child(centre)
	_arrivee(boite)


func _arrivee(b: VBoxContainer) -> void:
	# le spectateur n'a pas de voiture : aucune ligne n'est la sienne
	var p: Voiture = null if course.spectator else course.player
	var circuit := String(course.track.nom)
	var cpt := _compte()
	var n := cpt.y
	var numero := cpt.x
	var seance := course.phase != "course"
	var clm: bool = course.mode == "timetrial" or (enLigne and App.enLigne != null and App.enLigne.get("mode") == "ghost")
	var mot := Tel.t("manchesMot") if clm and champTable else Tel.t("coursesMot")
	var mots := Tel.t("manchesMots") if clm and champTable else Tel.t("coursesMots")
	var unChamp := champ or champTable
	var titre := Tel.t("finSeance") if seance or clm else Tel.t("arrivee")
	var h2 := Tel.titre(titre, 34, Tel.ROUGE)
	b.add_child(h2)
	var sous := circuit
	if unChamp and estCourse: sous = Tel.t("simulee", [circuit, mot, numero, n])
	elif unChamp: sous = "%s · %s" % [circuit, Textes.t(course.phase)]
	# le rallye : le nom de la spéciale (Monte-Carlo, la neige…), « rallye »
	elif clm and not enLigne and App.reglages.mode == "rally":
		sous = "%s · %s" % [Textes.t("stage_" + Rallye.speciale(App.reglages)), Textes.t("rally")]
	elif clm and not enLigne: sous = "%s · %s" % [circuit, Textes.t("training" if course.entrainement else "timeTrial")]
	elif not seance and p != null: sous = "%s · %s" % [circuit, Textes.t("finishPos", [course.positionOf(p), course.cars.size()])]
	b.add_child(Tel.texte(sous, 15, Tel.ENCRE_DOUCE))
	# la course : les premiers, et ta ligne si tu es plus loin
	var liste := Tel.boite(true, 3)
	var lignes := []
	for res in course.results:
		var c: Voiture = res.car
		# la pénalité des sorties de piste (Course.penalite) : elle a fait le classement, elle se montre
		lignes.append({ cle = "", nom = String(c.nom), pts = float(res.get("points", 0)), moi = c == p,
			temps = float(res.meilleur) if (seance or clm) else 0.0, ecart = float(res.get("ecart", 0)), abandon = res.get("abandon", false),
			penalite = 0.0 if (seance or clm) else float(res.get("penalite", 0)), fautes = int(res.get("fautes", 0)) })
	var avecPoints := unChamp and lignes.any(func(l): return l.pts > 0)
	var montres := 3 if unChamp and estCourse else 6
	_tete(liste, lignes, montres, func(l, i):
		if avecPoints: return ChampionnatTel.ligneClassement(l, i, true, {}, true, l.temps)
		return _ligneSimple(l, i, seance or clm))
	b.add_child(liste)
	# ta pénalité, expliquée sous la liste (js/ui.js, penaltyWhy) : un classement qui ne suit pas
	# l'ordre d'arrivée, sans un mot, se lit comme un bogue
	var mienne: Dictionary = {}
	for l in lignes:
		if l.moi: mienne = l
	if not mienne.is_empty() and float(mienne.penalite) > 0.05:
		b.add_child(Tel.texte(Textes.t("penaltyWhy" + ("1" if int(mienne.fautes) <= 1 else "N"), [int(mienne.fautes), "%.1f" % float(mienne.penalite)]), 14, Tel.ROUGE))
	# le championnat : le classement mis à jour, avec les flèches
	if unChamp and estCourse:
		var fini := _fini()
		var courues := numero
		var compl := Tel.t("final") if fini else Tel.t("apresN", [courues, mots if courues > 1 else mot, n])
		b.add_child(Tel.sousTitre(Tel.t("championnat"), compl))
		var cl := _classement()
		var avant := _avant()
		var gen := Tel.boite(true, 3)
		_tete(gen, cl, 5, func(l, i): return ChampionnatTel.ligneClassement(l, i, false, avant if courues > 1 else {}, true))
		b.add_child(gen)
		if fini: b.add_child(Tel.gros(Tel.t("voirPodium"), func(): podium = true; optionsNom = { podium = true }; reconstruit()))
		elif champTable and Reseau.net.isHost(): b.add_child(Tel.gros(Tel.t("suivante", (Tel.t("manche") if clm else Tel.t("course"))), App.sessionSuivante))
		elif champTable: b.add_child(Tel.gros(Tel.t("retourTable"), App.retourTable, false))
		else: b.add_child(Tel.gros(Tel.t("suivante", Tel.t("course")), _paddock))
	elif champTable:
		b.add_child(Tel.gros(Tel.t("sessionSuivante") if Reseau.net.isHost() else Tel.t("retourTable"), App.sessionSuivante if Reseau.net.isHost() else App.retourTable, Reseau.net.isHost()))
	elif enLigne:
		b.add_child(Tel.gros(Tel.t("retourTable"), App.retourTable, false))
		b.add_child(_puce(Tel.t("quitterTableBtn"), func(): Reseau.net.leave(); App.enLigne = null; App.aller("accueil")))
	elif champ:
		b.add_child(Tel.gros(Tel.t("sessionSuivante"), ChampTel.seanceSuivante))
		b.add_child(_puce(Tel.t("paddock"), _paddock))
	else:
		_trophee(b)
		b.add_child(Tel.gros(Tel.t("recommencer"), func(): App.demarre(); App.aller("course")))
		# (le rallye n'a pas de paddock : on revient au choix des spéciales)
		b.add_child(_puce(Textes.t("stagesTitle") if App.reglages.mode == "rally" else Tel.t("paddock"), _paddock))


func _puce(t: String, action: Callable) -> ToucheTel:
	var c := Tel.puce(t, action)
	var l := c.get_child(0) as Label
	if l: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return c


## Les `n` premiers, puis « … » et ta ligne si tu es plus loin.
static func _tete(dans: VBoxContainer, lignes: Array, n: int, rendu: Callable) -> void:
	var moi := -1
	for i in lignes.size():
		if lignes[i].moi: moi = i
	for i in mini(n, lignes.size()): dans.add_child(rendu.call(lignes[i], i))
	if moi >= n:
		var saut := Tel.texte("…", 14, Tel.ENCRE_DOUCE, false)
		saut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dans.add_child(saut)
		dans.add_child(rendu.call(lignes[moi], moi))


func _ligneSimple(l: Dictionary, i: int, tour: bool) -> Control:
	var h := Tel.boite(false, 8)
	var pos := Tel.titre(str(i + 1), 18, Tel.PAPIER)
	pos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pos.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pf := Tel.fond(pos, Tel.ENCRE)
	pf.custom_minimum_size = Vector2(34, 34)
	h.add_child(pf)
	var nm := Tel.titre(Tel.t("toi") if l.moi else String(l.nom), 17)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(nm)
	var droite := ""
	if l.abandon: droite = Textes.t("abandonRes")
	elif tour: droite = Style.temps(float(l.temps)) if float(l.temps) > 0 else "—"
	elif i > 0: droite = "+%.3f" % float(l.ecart)
	if float(l.get("penalite", 0)) > 0.05: h.add_child(etiquettePenalite(float(l.penalite)))
	var d := Tel.titre(droite, 16, Tel.ROUGE if l.abandon else Tel.ENCRE)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(d)
	return Tel.fond(Tel.marge(h, 0, 0, 10, 0), Tel.CARTE, Tel.ROUGE if l.moi else Tel.FILET, 2 if l.moi else 1)


## La pénalité d'un pilote (la colonne « Pénalité » du jeu web) : en rouge, à côté de son écart.
static func etiquettePenalite(s: float) -> Label:
	var l := Tel.titre("", 14, Tel.ROUGE)
	l.text = "+%.1f s" % s          # le « s » des secondes reste en minuscule
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## Le palmarès (Resultats) : le trophée gagné, ou ce qui manquait.
func _trophee(b: VBoxContainer) -> void:
	var tr: Dictionary = App.dernierTrophee if App.derniereCourse == course else {}
	if tr.is_empty(): return
	if tr.raison == "tours":
		b.add_child(Tel.texte(Textes.t("tropheeTours", Palmares.TOURS_MIN), 14, Tel.ENCRE_DOUCE))
	elif tr.nouveau:
		var h := Tel.boite(false, 8)
		h.add_child(Tel.image(Palmares.texture(tr.rang, 44), Vector2(44, 44)))
		h.add_child(Tel.texte(Textes.t("tropheeNouveau", Palmares.nom(tr.rang)), 15, Tel.ENCRE))
		b.add_child(h)
	else:
		var h2 := Tel.boite(false, 8)
		h2.add_child(Tel.image(Palmares.texture(tr.ancien, 28), Vector2(28, 28)))
		h2.add_child(Tel.texte(Textes.t("tropheeAcquis", Palmares.nom(tr.ancien)), 14, Tel.ENCRE_DOUCE))
		b.add_child(h2)


## Le podium du championnat fini, en cartes (Podium, la maquette de Bruno) : le bandeau, P1 en grand, P2 et
## P3 dessous ; puis MENU et CLASSEMENT COMPLET (le classement de la course et du championnat). À la table,
## l'hôte y relance le même calendrier ou rend la table ; les autres y retournent.
func _podium(v: Control) -> void:
	# les images avant le dessin : chargées pendant, elles sortiraient blanches
	var cartes := Podium.donnees(_classement(), course)
	var dr := Podium.drapeau(course)
	var col := Tel.boite(true, 10)
	var toile := Control.new()
	toile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	toile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toile.draw.connect(func(): Podium.portrait(toile, Rect2(Vector2.ZERO, toile.size), cartes, dr))
	col.add_child(toile)
	if champTable and Reseau.net.isHost():
		col.add_child(Tel.gros(Tel.t("nouveauChamp"), App.sessionSuivante, false, Tel.ROUGE, 24))
	var rang := Tel.boite(false, 10)
	var complet := func(): podium = false; optionsNom = { podium = false }; reconstruit()
	if champTable and Reseau.net.isHost(): rang.add_child(_bouton(Tel.t("table"), func(): Reseau.net.setTable({ programme = {} }); App.sessionSuivante(), Podium.CREME, Podium.NOIR))
	elif champTable: rang.add_child(_bouton(Tel.t("retourTable"), App.retourTable, Podium.CREME, Podium.NOIR))
	else: rang.add_child(_bouton(Tel.t("menu"), func(): App.aller("accueil"), Podium.CREME, Podium.NOIR))
	rang.add_child(_bouton(Tel.t("classementComplet"), complet, Podium.ROUGE, Podium.CREME))
	col.add_child(rang)
	var m := Tel.marge(col, 12, 14, 12, 16)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_child(m)


## Un bouton du podium : un aplat, son texte au milieu.
func _bouton(t: String, action: Callable, f: Color, e: Color) -> ToucheTel:
	var b := ToucheTel.new(f)
	b.bord = Podium.NOIR
	b.epaisseur = 2
	b.custom_minimum_size.y = 54
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Tel.titre(t, 20, e)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.ajoute(l)
	b.pressed.connect(action)
	return b
