## L'autoload Reseau : la table en ligne, gardée d'un écran à l'autre (app.net dans le jeu web).
##
## Il fait tourner la salle à chaque image, en menu comme en course : les messages WebRTC ne
## s'écoulent que si on les lit.
##
## Dans la version web, un banc d'essai peut piloter la table depuis la page : il pose des ordres
## dans `window.GRIP_ESSAI` (une liste), et lit l'état dans `window.gripEtat`. Rien ne se passe si
## la page ne définit pas `GRIP_ESSAI` — c'est le cas de toute page qui n'est pas un essai.
extends Node

var net := Net.new()
var autopilote := false        # le pilote automatique des bancs d'essai (PiloteAuto)
var _essai := false
var _depuis := 0.0
var _dossier := ""          # le banc hors navigateur (GRIP_ESSAI_DOSSIER)


func _ready() -> void:
	net.onStart = func(cfg: Dictionary) -> void: App.demarreEnLigne(cfg)
	net.onHotePerdu = func() -> void: App.hotePerdu()
	# La version Steam : Steam s'ouvre au démarrage, et l'invitation d'un ami mène à sa table.
	if SalleSteam.active() and SalleSteam.initialise():
		SalleSteam.singleton().join_requested.connect(func(lobby: int, _ami: int) -> void: _invite(lobby))
	if OS.has_feature("web"):
		# un booléen JavaScript revient en entier (0 ou 1)
		_essai = bool(JavaScriptBridge.eval("Array.isArray(window.GRIP_ESSAI)", true))
	elif OS.get_environment("GRIP_ESSAI_DOSSIER") != "":
		# Hors navigateur, le banc passe par un dossier : il y dépose ordres.json, on y écrit etat.json.
		_dossier = OS.get_environment("GRIP_ESSAI_DOSSIER")
		_essai = true


## Un ami nous invite dans son salon Steam : on quitte ce qu'on faisait et on s'assoit à sa table.
func _invite(lobby: int) -> void:
	var code := SalleSteam.new().codeDe(lobby)
	if code == "": return
	if net.state != "off": net.leave()
	App.enLigne = null
	App.aller("salon")
	await get_tree().process_frame
	if App.ecran is Salon or App.ecran is SalonTel: App.ecran.rejoins(code)


var _journal := 0.0

func _process(delta: float) -> void:
	net.poll(delta)
	# la boîte noire de la page (BoiteNoire) : ce que fait le jeu, toutes les deux secondes
	_journal += delta
	if _journal >= 2.0:
		_journal = 0.0
		BoiteNoire.journal()
	if _essai:
		_depuis += delta
		if _depuis >= 0.2:
			_depuis = 0.0
			_banc()


func _ordres() -> Array:
	var j = null
	if _dossier == "":
		j = JavaScriptBridge.eval("JSON.stringify(window.GRIP_ESSAI.splice(0))", true)
	else:
		var f := _dossier.path_join("ordres.json")
		if FileAccess.file_exists(f):
			j = FileAccess.get_file_as_string(f)
			DirAccess.remove_absolute(f)
	var ordres = JSON.parse_string(j) if j is String else []
	return ordres if ordres is Array else []


func _banc() -> void:
	for o in _ordres():
		match String(o.get("op", "")):
			"open": net.open(String(o.get("name", "Godot")), bool(o.get("host", false)), String(o.get("code", "")), bool(o.get("spectator", false)))
			"mine": net.setMine(o.get("patch", {}))
			"table": net.setTable(o.get("patch", {}))
			"start": net.start()
			"suivante": App.sessionSuivante()          # l'hôte passe à la manche suivante (résultats)
			# la tôle de sa propre voiture, pour les essais en ligne : un choc, ou l'abandon
			"choc":
				if App.ecran and "course" in App.ecran and App.ecran.course: App.ecran.course.player._enfonce(float(o.get("nx", 1)), float(o.get("ny", 0)), float(o.get("force", 8)))
			"abandon":
				if App.ecran and "course" in App.ecran and App.ecran.course: App.ecran.course.player._abandonne()
			"retourTable": App.retourTable()
			# la pause de la course, et les réglages ouverts depuis elle
			"pause": if App.ecran and App.ecran.has_method("basculePause"): App.ecran.basculePause()
			"reglagesPause": if App.ecran and App.ecran.has_method("ouvreReglages"): App.ecran.ouvreReglages()
			"leave": net.leave()
			"ecran": App.aller(String(o.get("nom", "accueil")), o.get("opts", {}))
			"auto": autopilote = bool(o.get("on", true))
			"natif": App.reglages.natif = bool(o.get("on", true))
			"nom": App.reglages.nom = String(o.get("nom", "Godot")); App.reglages.langue = String(o.get("langue", App.reglages.langue))
			"voiture": App.reglages.voiture = String(o.get("id", "porsche991gt3r")); App.reglages.livree = int(o.get("livree", 0))
			# un bouton de l'écran, par sa clé (meta « cle ») : comme un toucher
			"clic": _clic(App.ecran, String(o.get("cle", "")))
	var etat := { ecran = App.ecran.get_class() if App.ecran else "", script = App.ecran.get_script().resource_path.get_file() if App.ecran and App.ecran.get_script() else "",
		state = net.state, code = net.code, voiture = App.reglages.voiture, livree = App.reglages.livree, error = net.error, busy = net.busy, creator = net.creator,
		pid = net.pid, reprise = net.reprise, avis = net.avis, canStart = net.canStart(), completedGo = net.completedGo,
		# la mémoire du moteur (les bancs d'endurance : ce qui grossit au fil d'une partie)
		memoire = { statique = Performance.get_monitor(Performance.MEMORY_STATIC), textures = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
			video = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED), objets = Performance.get_monitor(Performance.OBJECT_COUNT),
			noeuds = Performance.get_monitor(Performance.OBJECT_NODE_COUNT), ressources = Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			orphelins = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), ips = Engine.get_frames_per_second() },
		seat = net.seat, settings = net.settings(), link = net.link.label() if net.link else "",
		members = net.members().map(func(m): return { pid = m.pid, name = m.name, ready = m.ready, car = m.car, isMe = m.isMe,
			protocol = m.q.get("protocol"), spectator = m.q.get("spectator", false) }) }
	if net.drive: etat.course = net.drive.resume()
	# l'horloge du spectateur, telle qu'il la lit
	if App.ecran and "spectateur" in App.ecran and App.ecran.spectateur and App.ecran.spectateur.visible:
		etat.horloge = String(App.ecran.spectateur._texte.get("horloge", ""))
	# le championnat de cet écran : la phase de la séance, et le classement dans l'ordre où il le montre
	if not App.championnatResultats.is_empty():
		etat.champ = { classement = ChampTel.classement(App.championnatResultats, net.pid).map(func(l): return [l.cle, l.pts]),
			phase = String(Championnat.manche(App.championnatResultats).get("phase", "")) }
	# une course seule : quel moteur la fait tourner (C++ ou GDScript), et ce que coûte un pas
	var jeu = App.ecran
	if jeu and "course" in jeu and jeu.course:
		var fini := func(x: float) -> float: return x if is_finite(x) else -1.0     # « inf » n'est pas du JSON
		etat.solo = { moteur = "C++" if jeu.course is CourseNative else "GDScript", coutPas = fini.call(jeu.coutPas), ips = Engine.get_frames_per_second(),
			etat = jeu.course.state, pireImage = fini.call(jeu.pireImage) }
	if _dossier == "":
		JavaScriptBridge.eval("window.gripEtat = %s" % JSON.stringify(etat), true)
	else:
		# écrit à côté puis renommé : le banc ne lit jamais un fichier à moitié écrit
		var tmp := _dossier.path_join("etat.json.tmp")
		var f := FileAccess.open(tmp, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(etat))
			f.close()
			DirAccess.rename_absolute(tmp, _dossier.path_join("etat.json"))


## Le bouton de clé `cle` sous `n`, pressé comme au doigt ; rien s'il n'y en a pas ou s'il est éteint.
func _clic(n: Node, cle: String) -> bool:
	if n == null: return false
	if n is BaseButton and String(n.get_meta("cle", "")) == cle and not n.disabled and n.is_visible_in_tree():
		n.pressed.emit()
		return true
	for f in n.get_children():
		if _clic(f, cle): return true
	return false
