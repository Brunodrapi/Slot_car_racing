## L'écran de course : le décor, les voitures, la caméra du jeu web, les commandes, la pause.
##
## La course (Course) tourne à 120 pas par seconde dans _physics_process, comme le jeu web
## (race.dt) ; l'image se pose entre deux pas par interpolation, si bien que le mouvement reste
## régulier à 60, 120 ou 144 Hz.
extends Node2D

var piste: Piste
var course: Course
var decor: Decor
var terre: TerreVue = null      # GRIP RALLYE : la route de terre, et ses notes peintes
var vues: Array[VoitureVue] = []
var camera: Camera2D
var effets: Effets
var degatsVue: DegatsVue
var mecanos: Mecanos = null            # les équipes des stands, quand les stands servent
var mecanosDessous: Node2D
var mecanosDessus: Node2D
var guide: GuideVue
var nuit: Nuit
var son: Son
var secousse := 0.0
var hud: Hud
var pause: Pause
var surcouche: Control = null   # les réglages ou « Comment jouer », ouverts depuis la pause, par-dessus la course
var couche: CanvasLayer
var neigeEcran: NeigeEcran
var spectateur: Spectateur       # le panneau et les vues du spectateur d'une table (SpectateurRallye au rallye)
# le rallye en ligne : arrivé (ou abandonné), le pilote regarde ceux qui roulent encore (SpectateurRallye)
var regarde := false
var _arriveA := -1.0
var prec: Array[PackedFloat64Array] = []

# La caméra (js/render.js, updateCamera)
var tourne := false
var cam := Vector2.ZERO
var camOff := Vector2.ZERO
var camZoom := 10.0
var camAngle := 0.0
var camInit := false
const VMAX_ECRAN := 290 / 3.6

# Les commandes
var gaz := 0.0
var ligne := 0.0
var stand := false          # la coche des stands (main.js, input.pit) : une intention, pas une ligne
var doigtsGaz := {}
var doigtLevier := -1
var enPause := false
var finieDepuis := -1.0

# La mesure
var dureesImage: Array[float] = []
var pireImage := 0.0
var coutPas := 0.0


var chargement: Label
# En ligne : la course de la table (App.enLigne, donnée par Net.onStart), ou rien.
var enLigne = null
var lisses := {}        # en ligne : indice -> Vector3(x, y, cap) affichés des voitures des autres
var _bipVu := -1        # la dernière seconde bipée du compte à rebours d'arrivée
const LISSAGE := 0.1    # s : le temps où l'écart d'une correction s'efface
var circuitId := ""
var voitureId := ""
var _attenteAnnoncee := 0.0


## Le circuit, la voiture et l'heure : ceux de la table en ligne, sinon ceux des réglages.
# « Régler » au paddock : la course s'ouvre en mode réglage (App.aller, opts.reglage)
var reglageDemande := false
var doigtFrein := -1                 # le doigt (ou -2 : la souris) qui tient le levier du frein

func _choix() -> void:
	var R: Dictionary = App.reglages
	enLigne = App.enLigne
	circuitId = Championnat.manche(App.championnatSolo).get("circuit", R.circuit)
	# GRIP RALLYE : le contre-la-montre. « rally » sur la spéciale point à point choisie (Rallye.speciale),
	# « rallyold », l'ancienne conduite gardée pour comparer, sur Stand de frites (Rallye.CIRCUIT)
	if String(R.get("mode", "")) in RALLYES: circuitId = Rallye.speciale(R) if String(R.mode) == "rally" else Rallye.CIRCUIT
	voitureId = Catalogue.rallyeChoisi(R) if pointe() else String(R.voiture)
	if enLigne != null:
		circuitId = String(enLigne.trackId)
		voitureId = CourseEnLigne.voitureDe(enLigne, voitureId)


## GRIP RALLYE : le contre-la-montre sur la terre (Rallye). « rally » : la pointe aimantée
## (Voiture._pointe) ; « rallyold » : la première conduite, gardée pour comparer. En ligne : la table d'un
## rallye (RallyeTable), toujours la pointe aimantée.
const RALLYES := ["rally", "rallyold"]
func rallye() -> bool:
	if enLigne != null: return enLigne.get("rallye") is Dictionary and not (enLigne.rallye as Dictionary).is_empty()
	return String(App.reglages.get("mode", "")) in RALLYES


## LE RALLYE EN LIGNE, CHACUN SEUL SUR SA ROUTE (Bruno : « il n'y aura jamais plusieurs voitures sur une
## spéciale, chacun roulera en même temps mais de son côté, seul le partage des temps sera réalisé ») : on
## ne dessine que la voiture qu'on suit — la sienne, ou celle qu'on regarde ; les autres n'ont ni dessin,
## ni phares, ni poussière, ni débris, ni repère sur la carte.
func seulSurLaRoute() -> bool:
	return enLigne != null and rallye()


func pointe() -> bool:
	if enLigne != null: return rallye()
	return rallye() and String(App.reglages.get("mode", "")) == "rally"


func _nuit() -> bool:
	if enLigne != null: return enLigne.timeOfDay == "night"
	# le rallye a sa nuit à lui (ChoixSpeciale : JOUR / NUIT), sans toucher à celle des circuits
	if rallye(): return bool(App.reglages.get("nuitRallye", false))
	if App.reglages.mode == "race" and Catalogue.voiture(App.reglages.voiture).get("cat") == "f1": return false
	return bool(App.reglages.get("nuit", false))


func _ready() -> void:
	var R: Dictionary = App.reglages
	# les images des menus n'ont rien à faire en course : la carte graphique les rend (Style.libereMenus)
	Style.libereMenus()
	_actions()
	_choix()
	piste = Piste.charge("res://donnees/circuits/" + circuitId)
	# une spéciale n'a pas de décor capté du jeu web : Godot dessine son sol et sa forêt (ForetVue)
	var chemin := "" if piste.ouverte else Decor.cheminDe(circuitId)
	if chemin == "" and not piste.ouverte:
		# La version web ne porte pas les décors : celui du circuit se télécharge une fois.
		var couche0 := CanvasLayer.new()
		add_child(couche0)
		# Le texte prend tout l'écran et se centre dedans (ancré au centre par son coin, il grandissait
		# vers la droite et sortait de l'écran d'un téléphone) ; sa taille suit la largeur ; il passe à la ligne.
		chargement = Label.new()
		var cote := get_viewport().get_visible_rect().size
		chargement.add_theme_font_size_override("font_size", roundi(clampf(minf(cote.x, cote.y) / 16.0, 22, 40)))
		chargement.add_theme_color_override("font_color", Style.CREME)
		chargement.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.07))
		chargement.add_theme_constant_override("outline_size", 6)
		chargement.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		chargement.offset_left = 24
		chargement.offset_right = -24
		chargement.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chargement.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chargement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chargement.text = Textes.t("loading", 0)
		couche0.add_child(chargement)
		var ok: bool = await Decor.telecharge(circuitId, self, func(f): chargement.text = Textes.t("loading", roundi(f * 100)))
		if not ok:
			chargement.text = Textes.t("loadFailed")
			return
		couche0.queue_free()
		chemin = Decor.cheminDe(circuitId)
	decor = Decor.new()
	if piste.ouverte:
		decor.fond = ForetVue.fondDe(piste)
		decor.add_child(ForetVue.new(piste))
	else: decor.charge(chemin)
	add_child(decor)
	# GRIP RALLYE : la route de terre par-dessus celle du décor, sous les voitures
	if rallye():
		terre = TerreVue.new(piste)
		add_child(terre)
		# les arbres, rochers, troncs du bord de la route (leurs cimes passent par-dessus tout)
		add_child(ObjetsVue.new(piste))
	Nuit.eclaireGalerie(piste, decor)
	effets = Effets.new()
	effets.terre = rallye()
	if rallye(): effets.pays(piste.decor)
	add_child(effets)
	degatsVue = DegatsVue.new()
	degatsVue.jeu = self
	add_child(degatsVue)
	# les mécaniciens : au sol sous les voitures (les mains sous la caisse), ceux du scotch par-dessus
	mecanosDessous = Node2D.new()
	mecanosDessous.draw.connect(func(): if mecanos: mecanos.dessine(mecanosDessous, false))
	add_child(mecanosDessous)
	mecanosDessus = Node2D.new()
	mecanosDessus.z_index = 2
	mecanosDessus.draw.connect(func(): if mecanos: mecanos.dessine(mecanosDessus, true))
	add_child(mecanosDessus)
	guide = GuideVue.new()
	guide.jeu = self
	guide.visible = false
	add_child(guide)
	son = Son.new()
	add_child(son)
	son.voiture(voitureId)
	RenderingServer.set_default_clear_color(decor.fond)
	tourne = R.vue == "avance"
	camera = Camera2D.new()
	camera.ignore_rotation = false
	add_child(camera)
	camera.make_current()
	couche = CanvasLayer.new()
	add_child(couche)
	# la neige d'une congère jetée sur l'écran (sous le tableau de bord)
	neigeEcran = NeigeEcran.new()
	couche.add_child(neigeEcran)
	hud = Hud.new()
	hud.jeu = self
	couche.add_child(hud)
	pause = Pause.new()
	pause.jeu = self
	pause.visible = false
	couche.add_child(pause)
	spectateur = SpectateurRallye.new() if seulSurLaRoute() else Spectateur.new()
	spectateur.jeu = self
	spectateur.visible = false
	couche.add_child(spectateur)
	_depart()


func _exit_tree() -> void:
	RenderingServer.set_default_clear_color(Color("#17171c"))


func _depart() -> void:
	var R: Dictionary = App.reglages
	for v in vues: v.retire()
	vues.clear()
	var programme := App.championnatSolo
	var manche := Championnat.manche(programme)
	var h := Hasard.new()
	var modele := Catalogue.modele(voitureId)
	var cat: String = Catalogue.voiture(voitureId).cat
	# « Régler » : seul en piste, dans un contre-la-montre qui ne compte pas (ni record, ni tableau mondial) ;
	# avant, depuis la course rapide, il lançait une course avec l'IA
	var regler := reglageDemande and enLigne == null
	var n := int(R.adversaires) if R.mode == "race" and not regler else 1
	# Le moteur C++ quand il est là (ordinateur, téléphone) ; sinon Course, en GDScript (web).
	# (le rallye : la terre n'est que dans Course)
	var classe = CourseNative if piste.freinagesIA.is_empty() and programme.is_empty() and not rallye() and CourseNative.disponible() and App.reglages.get("natif", true) else Course
	if enLigne != null:
		course = _courseEnLigne(modele, cat, h)
	else: course = classe.new(piste, {
		modele = modele, difficulte = Catalogue.difficulte(R.difficulte), mode = "timetrial" if R.mode in ["training", "rally", "rallyold"] or regler else R.mode, laps = int(manche.get("tours", R.tours)), phase = manche.get("phase", "course"), dureeSession = manche.get("duree", 0),
		entrainement = R.mode == "training" and not regler, difficultes = Catalogue.donnees.difficultes,
		degats = bool(R.get("degats", true)), rallye = rallye(), pointe = pointe(),
		# le frein du couple circuit + voiture (la pastille FREINAGE), et le mode RÉGLER
		# (le rallye : le freinage et les pneus choisis au garage, Rallye.FREINS et Rallye.PNEUS)
		frein = Rallye.frein(App.reglages) if rallye() else ReglageFrein.frein(circuitId, voitureId), reglage = reglageDemande,
		pneus = Rallye.pneusChoisis(App.reglages) if rallye() else "",
		nCars = n, roster = Catalogue.roster(maxi(n, 2), 0, cat, HasardGraine.new(int(programme.graine)) if not programme.is_empty() else h), livree = 0 if pointe() else int(R.livree), nomJoueur = R.nom,
		modeleDe = func(id, i): return Catalogue.modele(id) if id != "" else Catalogue.modele(Catalogue.voituresDe(cat)[i % Catalogue.voituresDe(cat).size()].id),
	}, h)
	if enLigne == null and not programme.is_empty(): Championnat.grille(course, programme)
	# le rallye complet : la voiture repart avec la tôle de la spéciale d'avant (moins ce que l'assistance a réparé)
	if enLigne == null and App.epreuveRallye != null and rallye(): App.epreuveRallye.poseTole(course.player)
	# le rallye en ligne : la tôle de la spéciale d'avant, et le temps de l'assistance dans le chrono de celle-ci
	if enLigne != null and rallye() and not course.spectator: _toleTable()
	prec.clear()
	if nuit:
		nuit.queue_free()
		nuit = null
	# La nuit, ou un circuit à tunnel : la nuit y tombe de jour, sous le tunnel.
	if _nuit() or piste.tunnels.size():
		nuit = Nuit.new(self, _nuit())
		add_child(nuit)
	# en ligne sans contact : les voitures des autres se voient à travers, la sienne par-dessus (le rallye,
	# lui, ne les montre pas du tout : seulSurLaRoute)
	var traversees := enLigne != null and course.noContact and not course.spectator and not seulSurLaRoute()
	for car in course.cars:
		var vue := VoitureVue.new(Catalogue.dessin(car.cls.id, car.livree))
		vue.nuit = _nuit()
		# le rallye : la tôle se déforme moins, la voiture abîmée perd plus (DegatsVue.RALLYE_DOUCEUR)
		vue.douce = rallye()
		if car.fantome or (traversees and car != course.player):
			# Le fantôme se voit à travers (FANTOME_ALPHA), son ombre aussi.
			var a := 0.42 if car.fantome else 0.55
			vue.modulate = Color(1, 1, 1, a)
			vue.ombre.modulate.a *= a
		add_child(vue)
		vues.append(vue)
		if nuit: nuit.ajouteVoiture(vue, car)
		prec.append(PackedFloat64Array([car.x, car.y, car.th]))
	if traversees and vues.size() > 1:
		move_child(vues[course.cars.find(course.player)], vues[-1].get_index())
	camInit = false
	finieDepuis = -1.0
	enPause = false
	stand = false
	effets.vide()
	degatsVue.nouvelleCourse(course)
	mecanos = Mecanos.new(piste) if course.stands else null
	mecanosDessous.queue_redraw(); mecanosDessus.queue_redraw()
	if mecanos and OS.get_environment("GRIP_PLANCHE") != "0": _planche.call_deferred()
	son.silence()
	pause.visible = false
	hud.nouvelleCourse(course)
	if course.player.penaliteDepart > 0:
		hud.annonce(Textes.t("rallyServiceDone", "+%.1f s" % course.player.penaliteDepart).to_upper(), Color("#ffb4a2"))
	regarde = false
	_arriveA = -1.0
	spectateur.visible = course.spectator
	if course.spectator: spectateur.commence(course)


## LE RALLYE EN LIGNE : à la première spéciale, une voiture neuve ; ensuite celle qu'on a laissée (moins ce que
## l'assistance a réparé), et ce que l'assistance a coûté, compté dans le chrono de cette spéciale.
func _toleTable() -> void:
	var p := course.player
	if int(enLigne.get("championnat", {}).get("index", 0)) == 0:
		App.toleRallye = PackedFloat32Array()
		App.penaliteRallye = 0.0
	if App.toleRallye.size() == Voiture.ENFONCE_zones and not p.degats.is_empty():
		p.enfoncement = App.toleRallye.duplicate()
		var m := 0.0
		for z in p.enfoncement: m = maxf(m, z)
		p.damage = clampf(m / Voiture.ENFONCE_max, 0.0, 1.0)
	p.penaliteDepart = App.penaliteRallye
	App.penaliteRallye = 0.0


func _courseEnLigne(_modele: Voiture.Modele, _cat: String, h: Hasard) -> Course:
	var net: Net = Reseau.net
	var c := CourseEnLigne.cree(piste, enLigne, voitureId, net, h)
	# le spectateur en suivi ou en duel reçoit en détail les voitures autour de celle qu'il regarde
	# (le pilote arrivé qui regarde les autres aussi : la voiture qu'il suit, en détail)
	net.focus = func(): return spectateur.index if course != null and (course.spectator or regarde) and spectateur.vue in ["follow", "duel"] else null
	net.viewRadius = func(): return roundi(get_viewport().get_visible_rect().size.length() / maxf(.5, camZoom) / 2)
	return c


## La barrière de chargement, tenue pendant le décompte (main.js) : chacun annonce qu'il est prêt,
## l'hôte retient le départ tant qu'il en manque un.
func _barriere() -> void:
	var net: Net = Reseau.net
	if course.state == "countdown":
		net.setCharge(net.isHost() or net.link.ping(net.pid) != null)
		if net.isHost():
			var a := net.attendus()
			course.attente = a.reste > 0
			if course.attente and Time.get_ticks_msec() - _attenteAnnoncee > 1000:
				_attenteAnnoncee = Time.get_ticks_msec()
				hud.annonce(Textes.t("waitLoad", a.reste), Style.CREME)
		else:
			course.attente = false
	else:
		course.attente = false


func _actions() -> void:
	var ajoute := func(nom: String, evts: Array) -> void:
		if not InputMap.has_action(nom):
			InputMap.add_action(nom, 0.1)
			for e in evts: InputMap.action_add_event(nom, e)
	var touche := func(k: Key) -> InputEventKey:
		var e := InputEventKey.new(); e.physical_keycode = k; return e
	var bouton := func(b: JoyButton) -> InputEventJoypadButton:
		var e := InputEventJoypadButton.new(); e.button_index = b; return e
	ajoute.call("gaz", [touche.call(KEY_SPACE), bouton.call(JOY_BUTTON_A)])
	ajoute.call("ligne_haut", [touche.call(KEY_UP), bouton.call(JOY_BUTTON_DPAD_UP)])
	ajoute.call("ligne_bas", [touche.call(KEY_DOWN), bouton.call(JOY_BUTTON_DPAD_DOWN)])
	ajoute.call("vue", [touche.call(KEY_C), bouton.call(JOY_BUTTON_Y)])
	ajoute.call("pause", [touche.call(KEY_ESCAPE), touche.call(KEY_P), bouton.call(JOY_BUTTON_START)])
	ajoute.call("plein_ecran", [touche.call(KEY_F)])
	ajoute.call("piste", [touche.call(KEY_R), bouton.call(JOY_BUTTON_B)])


func basculePause() -> void:
	if course.state == "finished": return
	enPause = not enPause
	pause.visible = enPause
	if enPause:
		pause.ouvre()
		if enLigne == null: son.silence()


## LES RÉGLAGES ET « COMMENT JOUER » DEPUIS LA PAUSE : par-dessus la course, qui reste en pause (en ligne,
## elle continue sans nous, comme la pause elle-même). « Retour » revient à la pause ; ce qui a changé dans
## les réglages vaut tout de suite (le son, le recul, le côté du levier ; la vue, relue en fermant).
func ouvreReglages() -> void:
	var r := Reglages.new("pause")
	r.jeu = self
	_ouvreSurcouche(r)


func ouvreCommentJouer() -> void:
	var c := CommentJouer.new()
	c.jeu = self
	_ouvreSurcouche(c)


func _ouvreSurcouche(c: Control) -> void:
	if surcouche != null:
		c.free()
		return
	surcouche = c
	pause.visible = false
	couche.add_child(c)


func fermeSurcouche() -> void:
	if surcouche == null: return
	surcouche.queue_free()
	surcouche = null
	tourne = App.reglages.vue == "avance"; camInit = false
	pause.visible = enPause
	if enPause: pause.ouvre()


func fermeReglages() -> void:
	fermeSurcouche()


func recommence() -> void:
	if enLigne != null: return
	_depart()


func quitte() -> void:
	if enLigne != null:
		App.retourTable()
		return
	App.aller("paddock", { mode = App.reglages.mode })


func _unhandled_input(e: InputEvent) -> void:
	if course == null:
		if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"): App.aller("paddock", { mode = App.reglages.mode })
		return
	if course.spectator:
		_spectateurTouches(e)
		return
	# les réglages ou « Comment jouer » ouverts par-dessus : ils ont la main (Échap y revient à la pause)
	if surcouche != null: return
	if e.is_action_pressed("pause"):
		basculePause()
		get_viewport().set_input_as_handled()
		return
	if enPause: return
	# arrivé, il regarde les autres : les flèches changent de voiture (Échap garde sa pause)
	if regarde:
		_spectateurTouches(e)
		return
	# au clavier on descend d'un cran de plus quand les stands sont ouverts (main.js, stepLine)
	# le rallye n'a pas de levier : on reste sur la trajectoire idéale
	if rallye() and (e.is_action_pressed("ligne_haut") or e.is_action_pressed("ligne_bas")): pass
	elif e.is_action_pressed("ligne_haut"): _ligne(clampf((-2.0 if stand else roundf(ligne)) + 1, -2.0 if course.standOuvert() else -1.0, 1))
	elif e.is_action_pressed("ligne_bas"): _ligne(clampf((-2.0 if stand else roundf(ligne)) - 1, -2.0 if course.standOuvert() else -1.0, 1))
	elif e.is_action_pressed("vue"):
		tourne = not tourne; camInit = false
		App.reglages.vue = "avance" if tourne else "avanceFixe"; App.sauve()
	elif e.is_action_pressed("plein_ecran"):
		App.basculeAffichage()
	elif e.is_action_pressed("piste") and hud.pisteVisible():
		course.remetSurPiste(course.player)
	elif _leverFrein(e):
		pass
	elif e is InputEventScreenTouch:
		var p: Vector2 = hud.get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed and hud.toucheePause(p):
			basculePause()
		elif e.pressed and hud.toucheePiste(p):
			course.remetSurPiste(course.player)
		elif e.pressed and hud.dansLevier(p):
			doigtLevier = e.index; _ligne(hud.levierVers(p))
		elif e.pressed:
			doigtsGaz[e.index] = true
			hud.anchorPouce(p)                 # la pastille vient au pouce
		else:
			doigtsGaz.erase(e.index)
			if e.index == doigtLevier: doigtLevier = -1
	elif e is InputEventScreenDrag and e.index == doigtLevier:
		var p: Vector2 = hud.get_global_transform_with_canvas().affine_inverse() * e.position
		_ligne(hud.levierVers(p))
	elif e is InputEventScreenDrag and doigtsGaz.has(e.index):
		hud.anchorPouce(hud.get_global_transform_with_canvas().affine_inverse() * e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and hud.toucheePause(e.position):
		basculePause()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and hud.toucheePiste(e.position):
		course.remetSurPiste(course.player)


## Le spectateur au clavier et à la manette (js/spectator.js) : les flèches, LB/RB ou la croix
## changent de pilote ou de poste, A change de vue, X ou Échap montrent les chronos.
func _spectateurTouches(e: InputEvent) -> void:
	if e.is_action_pressed("pause"): spectateur.basculeChronos()
	elif e.is_action_pressed("plein_ecran"): App.basculeAffichage()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_LEFT, KEY_RIGHT]:
		spectateur.pas(1 if e.physical_keycode == KEY_RIGHT else -1)
	# le rallye : Entrée passe du Réalisateur (AUTO) au choix, et retour
	elif spectateur is SpectateurRallye and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		spectateur.vueSuivante()
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_LEFT: spectateur.pas(-1)
			JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_RIGHT: spectateur.pas(1)
			JOY_BUTTON_A: spectateur.vueSuivante()
			JOY_BUTTON_X: spectateur.basculeChronos()
		get_viewport().set_input_as_handled()


## LE LEVIER DU FREIN, en mode réglage (main.js, pointers.reglage) : il passe avant tout le reste et
## retient son doigt — on ne règle pas son frein en accélérant. La souris le prend aussi.
func _leverFrein(e: InputEvent) -> bool:
	if not course.reglage: return false
	var doigt := -1
	var appui := false
	var lache := false
	var pos := Vector2.ZERO
	if e is InputEventScreenTouch:
		doigt = e.index; appui = e.pressed; lache = not e.pressed; pos = e.position
	elif e is InputEventScreenDrag:
		doigt = e.index; pos = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		doigt = -2; appui = e.pressed; lache = not e.pressed; pos = e.position
	elif e is InputEventMouseMotion:
		doigt = -2; pos = e.position
	else:
		return false
	var p: Vector2 = hud.get_global_transform_with_canvas().affine_inverse() * pos
	if lache:
		if doigt == doigtFrein:
			doigtFrein = -1
			return true
		return false
	var v = hud.freinVers(p)
	if appui and v != null and doigtFrein == -1:
		doigtFrein = doigt
		course.poseFrein(v)
		return true
	if doigt == doigtFrein and not appui and not lache:
		var w = hud.freinVers(p, true)
		if w != null: course.poseFrein(w)
		return true
	return false


## Le levier change de cran : un clac (main.js, poseCran), vers le haut ou vers le bas. -2 : la
## coche des stands, sous le rail.
func _ligne(v: float) -> void:
	var avant := -2 if stand else roundi(ligne)
	stand = v <= -1.5
	ligne = clampf(v, -1, 1)
	var apres := -2 if stand else roundi(ligne)
	if apres != avant and course.state != "countdown": son.joue("clac+" if apres > avant else "clac-")


func _commandes() -> void:
	if Reseau.autopilote:
		gaz = 1.0 if PiloteAuto.gaz(course.player) else 0.0
		return
	var g := 1.0 if Input.is_action_pressed("gaz") or not doigtsGaz.is_empty() else 0.0
	var gachette := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT)
	if gachette > 0.05: g = maxf(g, gachette)
	gaz = g
	var stick := -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	if absf(stick) > 0.3 and not rallye(): _ligne(clampf(stick, -1, 1))


func _physics_process(_delta: float) -> void:
	if course == null: return
	# En ligne, la course ne s'arrête pas pendant la pause : les autres roulent.
	var drive = course.netDrive
	# la table s'est refermée sous la course (l'hôte perdu : l'écran part au salon)
	if drive != null and Reseau.net.state == "off": return
	if enPause and drive == null: return
	if enPause: gaz = 0.0
	else: _commandes()
	for i in course.cars.size():
		var c := course.cars[i]
		prec[i][0] = c.x; prec[i][1] = c.y; prec[i][2] = c.th
	var t0 := Time.get_ticks_usec()
	if drive != null:
		_barriere()
		drive.beforeFrame(course.dt)
	if not course.spectator:
		course.player.sel = ligne
		course.demandeStand(stand)
	var dejaAbandonne := course.player.abandon
	var tourAvant := course.player.lap
	if course.spectator:
		if drive != null and drive.link.synchronized and drive.epoch != null:
			course.time = maxf(0, (drive.link.now() - float(drive.epoch)) / 1000.0)
	else:
		var tp := Time.get_ticks_usec() if App.chronos.has("actif") else 0
		course.step(gaz)
		if tp: App.chronos.physique = App.chronos.get("physique", 0) + Time.get_ticks_usec() - tp; App.chronos.pas = App.chronos.get("pas", 0) + 1
	if drive != null:
		if Reseau.net.isHost(): course.broadcast.sample(course)
		drive.afterFrame(gaz, ligne)
		if Reseau.net.silence() > 2 and Time.get_ticks_msec() - _attenteAnnoncee > 600:
			_attenteAnnoncee = Time.get_ticks_msec()
			hud.annonce(Textes.t("netLost"), Color("#ffb4a2"))
	coutPas = coutPas * 0.98 + float(Time.get_ticks_usec() - t0) * 0.02
	hud.evenements(course.evenements)
	_sons(course.evenements)
	if not dejaAbandonne and course.player.abandon and not course.spectator:
		App.joueAbandon(course.player.grosChocFatal)
	if course.player.lap != tourAvant and enLigne == null: _record()
	if course.state == "finished" and finieDepuis < 0:
		finieDepuis = 0.0
		App.dernierTrophee = {}
		App.finSession(course)


## Les événements de la course, en sons et en secousse (main.js, _handleEvents).

func _sons(evts: Array) -> void:
	for e in evts:
		if e.type == "go": son.joue("go")
		# le spectateur n'a pas de voiture : ni choc, ni tour, ni arrivée à lui
		elif course.spectator: continue
		elif e.type == "crash" and e.car == course.player:
			if not e.get("doux", false): son.joue("thud"); secousse = 1.0
		elif e.type == "borne" and e.car == course.player:
			son.joue("borne"); secousse = maxf(secousse, 0.25)
		elif e.type == "neige" and e.car == course.player:
			son.joue("neige", 0.35 + 0.65 * float(e.force)); secousse = maxf(secousse, 0.1 + 0.6 * float(e.force))
			neigeEcran.jette(float(e.force))
		elif e.type == "lap" and e.car == course.player:
			var p := course.player
			if not course.spectator:
				if not App.reglages.has("toursCircuit"): App.reglages.toursCircuit = {}
				App.reglages.toursCircuit[circuitId] = int(App.reglages.toursCircuit.get(circuitId, 0)) + 1
				App.sauve()
			var lt: float = p.lapTimes[-1]
			var meilleur := p.bestLap == lt and p.lapTimes.size() > 1
			son.joue("record" if meilleur else "tour")
			if piste.ouverte: hud.annonce(Textes.t("stageDone", Style.temps(lt)), Color.WHITE)
			else: hud.annonce(Textes.t("lapDone", [p.lap, Style.temps(lt)]), Color("#b48cff") if meilleur else Color.WHITE)
		elif e.type == "inter" and e.car == course.player:
			# l'intermédiaire de la spéciale, et l'écart au record de la voiture (vert : en avance)
			son.joue("tour")
			var texte := Textes.t("stageSplitDone", [int(e.n), Style.temps(float(e.temps))])
			var couleur := Color.WHITE
			var ref: Array = App.reglages.get("intersRallye", {}).get(_cleRallye(), [])
			if ref.size() >= int(e.n):
				var ecart := float(e.temps) - float(ref[int(e.n) - 1])
				texte += "  %s%.2f" % ["+" if ecart >= 0 else "−", absf(ecart)]
				couleur = Color("#9be38a") if ecart < 0 else Color("#ffb4a2")
			hud.annonce(texte, couleur)
		elif e.type == "finish" and e.car == course.player: son.joue("arrivee")
		elif e.type == "atterrit" and e.car == course.player:
			# la retombée d'un saut : la caisse tape, d'autant plus fort qu'elle tombe vite
			var f := float(e.force)
			if f > Rallye.ATTERRIT_DOUX * 0.6:
				son.joue("thud")
				secousse = maxf(secousse, clampf(f / 7.0, 0.3, 1.0))
		elif e.type == "remise" and e.car == course.player:
			son.joue("clac-")
			hud.annonce(Textes.t("trackBackDone", int(e.penalite)), Color("#ffb4a2"))
		elif e.type == "chute" and e.car == course.player:
			# le ravin : la caisse tape en bas ; le lac : le « fouf » de l'eau
			son.joue("thud" if e.sorte == "ravin" else "neige")
			son.joue("clac-")
			secousse = maxf(secousse, 0.8)
			hud.annonce(Textes.t("rallyFall_" + String(e.sorte), int(e.penalite)), Color("#ffb4a2"))


## La clé des records du rallye : le circuit (ou la spéciale), la voiture, la conduite, et la nuit (ses
## temps à part : on y voit moins loin).
func _cleRallye() -> String:
	return circuitId + "/" + voitureId + ("/pointe" if course.player.pointe else "") + ("/nuit" if _nuit() else "")


## Le meilleur tour propre de l'appareil, par circuit et par voiture.
func _record() -> void:
	# le réglage du freinage ne compte pas : ses tours ne vont ni aux records, ni au tableau mondial
	if course.reglage: return
	var p := course.player
	if p.lapTimes.is_empty() or not p.lapOk[-1]: return
	var t: float = p.lapTimes[-1]
	var R: Dictionary = App.reglages
	# le rallye garde ses temps à part (recordsRallye), et ne va pas au tableau mondial des circuits
	if course.rallye:
		if not R.has("recordsRallye"): R.recordsRallye = {}
		# la pointe aimantée a ses propres temps ; l'ancienne conduite garde les premiers
		var cr := _cleRallye()
		if not R.recordsRallye.has(cr) or t < float(R.recordsRallye[cr]):
			R.recordsRallye[cr] = t
			# la spéciale : les intermédiaires du record, pour l'écart affiché à chaque intermédiaire
			if piste.ouverte:
				if not R.has("intersRallye"): R.intersRallye = {}
				R.intersRallye[cr] = Array(p.inters)
			App.sauve()
			hud.annonce(Textes.t("newRecord", Style.temps(t)), Style.LIGNE_JAUNE)
		return
	if not R.has("records"): R.records = {}
	var cle: String = R.circuit + "/" + R.voiture
	# le tableau mondial ne regarde que les tours nets : sans guide, hors entraînement (Mondial.tourNet)
	Mondial.tourNet(R.circuit, R.voiture, t, course.entrainement)
	if not R.records.has(cle) or t < float(R.records[cle]):
		R.records[cle] = t
		App.sauve()
		hud.annonce(Textes.t("newRecord", Style.temps(t)), Style.LIGNE_JAUNE)


## Les mécaniciens passent sur leur planche dès qu'elle est prête (Mecanos.preparePlanche) : en
## attendant, ils sont dessinés trait par trait.
func _planche() -> void:
	if not await Mecanos.preparePlanche(self) or not is_instance_valid(mecanosDessous): return
	for n: Node2D in [mecanosDessous, mecanosDessus]:
		n.material = Mecanos.materiau()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		n.queue_redraw()


func _process(dt: float) -> void:
	if course == null: return
	var a := 0.0 if enPause else Engine.get_physics_interpolation_fraction()
	_regardeLesAutres()
	if course.spectator or regarde:
		spectateur.maj(dt)
		tourne = App.reglages.vue == "avance" and spectateur.vue == "follow"
	# (le pilote qui regarde : sa pause, ses réglages passent par-dessus le panneau)
	if regarde: spectateur.visible = not enPause and surcouche == null
	var seul := seulSurLaRoute()
	var pont := piste.crossings
	var px := 0.0
	var py := 0.0
	var poses := []
	var suivie := _suivie()
	# les notes peintes que la voiture suivie a passées s'effacent (TerreVue.Marquages)
	if terre != null and suivie != null: terre.notes.passe(suivie.s)
	for i in course.cars.size():
		var c := course.cars[i]
		var q := prec[i]
		var x := q[0] + (c.x - q[0]) * a
		var y := q[1] + (c.y - q[1]) * a
		var th := q[2] + Voiture.wrapAngle(c.th - q[2]) * a
		# En ligne, la voiture d'un autre est portée à l'heure de l'écran depuis son dernier état reçu
		# (NetDrive.projectRemotes, comme le jeu web) : chaque état neuf la replace d'un coup, et ces petits
		# sauts se voient. L'affichage les absorbe : on part d'où on l'a montrée, avancée de sa vitesse,
		# et l'écart avec la position calculée s'efface en un dixième de seconde. Un vrai saut (plus de
		# 6 m : une sortie, un arrêt au stand) se montre tel quel. La physique, elle, n'en sait rien.
		if enLigne != null and course.netDrive != null and not course.netDrive.owns(c) and not enPause:
			var vu = lisses.get(i)
			if vu != null:
				var vx := c.v * cos(c.th) - c.vl * sin(c.th)
				var vy := c.v * sin(c.th) + c.vl * cos(c.th)
				var ex := float(vu.x) + vx * dt - x
				var ey := float(vu.y) + vy * dt - y
				var et := Voiture.wrapAngle(float(vu.z) + c.w * dt - th)
				if ex * ex + ey * ey < 36.0 and absf(et) < 0.8:
					var k := exp(-dt / LISSAGE)
					x += ex * k; y += ey * k; th += et * k
			lisses[i] = Vector3(x, y, th)
		# Une voiture sur le tablier d'un croisement passe par-dessus (js/render.js, dessus/dessous).
		var z := 1
		if pont.size():
			var k := piste.idx(c.s)
			for over in pont:
				if ((k - (int(over) - 16)) % piste.n + piste.n) % piste.n <= 36: z = 3
		vues[i].place(Vector2(x, y), th, c.delta, z, maxf(0.0, c.z - piste.altAt(c.s)) if c.enLair else 0.0)
		# une épave reste six secondes, fumante, puis s'efface en deux : les commissaires l'ont enlevée
		# (celle d'un autre écran : son temps compte ici, depuis que le réseau l'a dite)
		if c.abandon and c.netRemote and not enPause: c.abandonT += dt
		if c.abandon: vues[i].voile(clampf(1 - (c.abandonT - 6) / 2, 0, 1))
		# le rallye en ligne : seule la voiture suivie se dessine
		if seul and c != suivie: vues[i].montre(false)
		elif seul and not c.abandon: vues[i].montre(true)
		vues[i].freine(c.braking and not c.herbe and (nuit == null or nuit.force <= 0))
		poses.append([Vector2(x, y), th])
		if c == suivie: px = x; py = y
	if nuit: nuit.maj(poses)
	_camera(dt, px, py)
	guide.visible = course.entrainement or App.reglages.guide
	if guide.visible: guide.queue_redraw()
	else: hud.consigne = -1
	if not enPause:
		var ch: Dictionary = App.chronos
		var t0 := Time.get_ticks_usec() if ch.has("actif") else 0
		effets.ajoute(course, dt, suivie if seul else null)
		var t1 := Time.get_ticks_usec() if t0 else 0
		degatsVue.maj(course, vues, dt)
		var t2 := Time.get_ticks_usec() if t0 else 0
		if mecanos and mecanos.pas(course, vues, dt):
			mecanosDessous.queue_redraw(); mecanosDessus.queue_redraw()
		var t3 := Time.get_ticks_usec() if t0 else 0
		son.maj(suivie, course.state != "countdown", dt)
		if t0:
			var t4 := Time.get_ticks_usec()
			ch.effets = ch.get("effets", 0) + t1 - t0; ch.degats = ch.get("degats", 0) + t2 - t1
			ch.mecanos = ch.get("mecanos", 0) + t3 - t2; ch.son = ch.get("son", 0) + t4 - t3
	# les dix dernières secondes après l'arrivée du premier : un bip par seconde
	var reste := course.resteArrivee()
	if reste >= 0 and reste <= 10.0:
		var n := ceili(reste)
		if n >= 1 and n != _bipVu:
			_bipVu = n
			son.joue("decompte")
	elif reste < 0: _bipVu = -1
	if secousse > 0:
		secousse = maxf(0, secousse - dt * 2)
		camera.offset = Vector2((randf() - 0.5) * secousse * 8, (randf() - 0.5) * secousse * 8) / camZoom
	else:
		camera.offset = Vector2.ZERO
	dureesImage.append(dt)
	if dureesImage.size() > 120: dureesImage.pop_front()
	pireImage = 0.0
	for d in dureesImage: pireImage = maxf(pireImage, d)
	hud.queue_redraw()
	if finieDepuis >= 0:
		finieDepuis += dt
		if finieDepuis > 2.5:
			App.derniereCourse = course
			if App.epreuveRallye != null and not App.epreuveRallye.table: App.epreuveRallye.arrivee(course)
			App.aller("resultats")
			finieDepuis = -100.0


## La voiture que la caméra suit : la sienne, ou celle que le spectateur (ou le pilote arrivé) regarde.
func _suivie() -> Voiture:
	if course.spectator or regarde:
		return spectateur.suivie()
	return course.player


## LE RALLYE EN LIGNE : arrivé (trois secondes pour voir son temps) ou abandonné (cinq, pour l'épave), le
## pilote regarde ceux qui roulent encore, d'une voiture à l'autre, jusqu'à la fin de la spéciale.
func _regardeLesAutres() -> void:
	if regarde or course.spectator or not seulSurLaRoute() or course.state == "finished": return
	var p := course.player
	if not (p.finished or p.abandon):
		_arriveA = -1.0
		return
	if _arriveA < 0: _arriveA = course.time
	if course.time - _arriveA < (5.0 if p.abandon else 3.0): return
	if not course.cars.any(func(c): return c != p and not c.finished and not c.abandon): return
	regarde = true
	(spectateur as SpectateurRallye).commence(course, p)
	spectateur.visible = true
	camInit = false


func _surLigne(s: float) -> Vector2:
	var u := piste.wrap_(s)
	return piste.pos(u, piste.lineLat("racing", u))


## La caméra en avance de js/render.js : elle vise le barycentre de la ligne idéale à venir, lisse
## l'ÉCART voiture-caméra plutôt que la position, et ne laisse jamais la voiture sortir du cadre.
func _camera(dt: float, px: float, py: float) -> void:
	var car := _suivie()
	# le spectateur hors du suivi : le circuit entier, un poste fixe, ou deux voitures, cadrés net
	if course.spectator and spectateur.vue != "follow":
		var f := spectateur.cadre(get_viewport().get_visible_rect().size)
		cam = f[0]; camZoom = f[1]; camAngle = 0.0; camOff = Vector2.ZERO; camInit = true
		camera.position = cam
		camera.zoom = Vector2(camZoom, camZoom)
		camera.rotation = 0.0
		return
	# l'abandon du joueur : la caméra va se poser sur l'épave, et ondule autour (render.js)
	if not course.spectator and not regarde and car.abandon and camInit:
		_cameraEpave(dt, Vector2(px, py), car)
		return
	var ecran := get_viewport().get_visible_rect().size
	var W := ecran.x
	var H := ecran.y
	var vf := minf(1.0, car.v / minf(car.cls.vmax, VMAX_ECRAN))
	var near := 30.0 if tourne else 20.0
	var far := 75.0 if tourne else 50.0
	var metres := (near + (far - near) * vf) * float(App.reglages.recul) * 1.35
	var zoomCible := (H if tourne else minf(W, H)) / metres
	var D := metres * ((0.32 + 0.58 * vf) if tourne else (0.24 + 0.40 * vf))
	var somme := Vector2.ZERO
	for i in 13:
		somme += _surLigne(car.s + D * i / 12.0)
	var cible := somme / 13.0
	var a := _surLigne(car.s + D * 0.5 - metres * 0.22)
	var b := _surLigne(car.s + D * 0.5 + metres * 0.22)
	var voulu := atan2(b.y - a.y, b.x - a.x)
	var pos := Vector2(px, py)
	if not camInit:
		camAngle = voulu
		cam = cible; camZoom = zoomCible; camOff = cible - pos; camInit = true
	else:
		camAngle += Voiture.wrapAngle(voulu - camAngle) * minf(1, dt * 2)
		var k := minf(1, dt * 2)
		camOff += (cible - pos - camOff) * k
		cam = pos + camOff
		camZoom += (zoomCible - camZoom) * minf(1, dt * 1.5)
	var r := (-camAngle - PI / 2) if tourne else 0.0
	var c := cos(r)
	var si := sin(r)
	var d := cam - pos
	var ex := d.x * c - d.y * si
	var ey := d.x * si + d.y * c
	var demiL := (W / camZoom) / 2 * (0.72 if tourne else 0.56)
	var demi := (H / camZoom) / 2
	var avant := demi * (0.62 if tourne else 0.56)
	var arriere := demi * (0.30 if tourne else 0.56)
	ex = clampf(ex, -demiL, demiL)
	ey = clampf(ey, -avant, arriere)
	d = Vector2(ex * c + ey * si, -ex * si + ey * c)
	cam = pos + d
	camOff = d
	camera.position = cam
	camera.zoom = Vector2(camZoom, camZoom)
	camera.rotation = (camAngle + PI / 2) if tourne else 0.0



## LA CAMÉRA DE L'ABANDON : elle quitte l'avance, se recentre sur l'épave et s'en approche jusqu'à
## n'en montrer que seize mètres ; un roulis lent, un souffle de zoom, un léger flottement montent
## en une seconde, comme le WASTED de GTA (render.js, _cameraEpave et draw).
func _cameraEpave(dt: float, pos: Vector2, car: Voiture) -> void:
	var ecran := get_viewport().get_visible_rect().size
	var k := minf(1, dt * 3)
	var zoom := (ecran.y if tourne else minf(ecran.x, ecran.y)) / 16
	cam += (pos - cam) * k
	camZoom += (zoom - camZoom) * minf(1, dt * 1.6)
	camOff = cam - pos
	var ta := car.abandonT
	var fo := minf(1, ta / 1.2)
	var roulis := fo * (0.055 * sin(ta * 0.9) + 0.018 * sin(ta * 2.3 + 0.7))
	var ondZ := 1 + fo * 0.05 * sin(ta * 0.7)
	camera.position = cam + Vector2(fo * 0.8 * sin(ta * 0.6), fo * 0.6 * sin(ta * 0.85 + 1))
	camera.zoom = Vector2.ONE * camZoom * ondZ
	camera.rotation = ((camAngle + PI / 2) if tourne else 0.0) - roulis


## Le guide de freinage, sur la piste devant la voiture (js/render.js, _drawGuide) : rouge plein là
## où il faut lâcher, rouge en tirets là où il faut doser, des chevrons verts à la reprise des gaz.
class GuideVue extends Node2D:
	var jeu
	var etat := 0
	var vu := 0
	var depuis := 0.0

	func _draw() -> void:
		var course: Course = jeu.course
		var T := course.track
		var p := course.player
		var G := course.guide(p)
		var pas: int = G.pas
		var N: int = G.n
		var E: PackedByteArray = G.etats
		var pt := func(i: int) -> Vector3:
			var s: float = G.s0 + i * pas
			var k := T.idx(s)
			var lat := T.targetLat(s, p.selS)
			return Vector3(T.xs[k] + T.nx[k] * lat, T.ys[k] + T.ny[k] * lat, k)
		var plein := PackedVector2Array()
		var tirets := PackedVector2Array()
		var sorties := []
		var prev: Vector3 = pt.call(1)
		for i in range(1, N):
			var now: Vector3 = pt.call(i + 1)
			var e := E[i]
			if e == Course.GUIDE_LEVE:
				plein.append(Vector2(prev.x, prev.y)); plein.append(Vector2(now.x, now.y))
			elif e == Course.GUIDE_DOSE:
				if roundi((G.s0 + i * pas) / pas) % 2 == 0:
					tirets.append(Vector2(prev.x, prev.y)); tirets.append(Vector2(now.x, now.y))
			elif E[i - 1] != Course.GUIDE_GAZ:
				sorties.append(i)
			prev = now
		var faute: bool = G.maintenant == Course.GUIDE_LEVE and p.throttle > 0
		var bat := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 70.0) if faute else 0.62
		if plein.size():
			draw_multiline(plein, Color(Color("#ff3b30"), bat * 0.55), 2.6)
			draw_multiline(plein, Color(Color("#ff5a4a"), minf(1, bat + 0.25)), 0.6)
		if tirets.size():
			draw_multiline(tirets, Color(Color("#ff3b30"), 0.5), 1.5)
		var nChev := 3
		var ecart := maxi(1, roundi(Course.GUIDE.vert / float(pas) / nChev))
		for i0 in sorties:
			for c in nChev:
				var i: int = i0 + c * ecart
				if i >= N or E[i] != Course.GUIDE_GAZ: break
				var q: Vector3 = pt.call(i + 1)
				var th := T.th[int(q.z)]
				var o := Vector2(q.x, q.y)
				var r := func(v: Vector2) -> Vector2: return o + v.rotated(th)
				draw_polyline(PackedVector2Array([r.call(Vector2(-1.3, -1.25)), o, r.call(Vector2(-1.3, 1.25))]), Color(Color("#37d67a"), 0.95), 0.55)
		# La consigne qui s'affiche au tableau de bord, avec un quart de seconde de patience.
		var t := Time.get_ticks_msec()
		if G.zone != vu: vu = G.zone; depuis = t
		if not T.freinagesIA.is_empty() or G.zone > etat or t - depuis > 250: etat = G.zone
		jeu.hud.consigne = etat
