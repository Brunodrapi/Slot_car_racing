## Des photos de vraies courses, pour le devlog :
##
## - GRIP_SCENE=chicane : Parco Reale, douze voitures, dégâts ; le pilote automatique part en fond de
##   grille et passe la première chicane avec le peloton, un peu tard sur les freins ; photos de
##   l'approche à la sortie (chicane-1 à chicane-6), avec ce que chacun a pris ; GRIP_AUDACE règle le
##   retard au freinage (1,12 par défaut), GRIP_REPERES les photos, en mètres après la sortie (« -20,0,15 »),
##   GRIP_RECUL la distance de la caméra (0,6 : plus près que le réglage le plus proche, pour voir la tôle) ;
## - GRIP_SCENE=abime : pied au plancher, sans freiner ; une photo chaque fois que les dégâts du joueur
##   passent 35, 55 puis 75 % (abime-35, abime-55, abime-75), pour voir la tôle qui s'enfonce ;
## - GRIP_SCENE=mur : pied au plancher, sans jamais freiner, jusqu'au mur ; photos de l'écran DNF
##   (mur-1, mur-2). GRIP_CIRCUIT change de circuit (Parco Reale par défaut).
##
## - GRIP_SCENE=arrivee : une course de GRIP_TOURS tours (1 par défaut), freinée tard (GRIP_AUDACE),
##   jusqu'à l'écran des résultats (arrivee.png) : les pénalités des sorties de piste s'y lisent.
##
##   GRIP_SCENE=chicane xvfb-run -a godot --path godot --resolution 1280x720 tests/course_photo.tscn -- <dossier>
extends Node

var dossier := "user://"
var scene := "chicane"
var jeu
var course: Course                 # gardée : l'écran de course part quand les résultats arrivent
var depart := 0.0
var entree := 0.0          # la chicane, en mètres depuis la grille
var sortie := 0.0
var reperes: Array[float] = []
var photos := 0
var t := 0.0
var abandonVu := -1.0
var seuils := [0.35, 0.55, 0.75]
var pret := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size(): dossier = args[0]
	DirAccess.make_dir_recursive_absolute(dossier)
	if OS.get_environment("GRIP_SCENE") != "": scene = OS.get_environment("GRIP_SCENE")
	var R: Dictionary = App.reglages
	R.mode = "race"
	R.circuit = OS.get_environment("GRIP_CIRCUIT") if OS.get_environment("GRIP_CIRCUIT") != "" else "monza"
	R.voiture = "porsche991gt3r"
	R.adversaires = 11
	R.degats = OS.get_environment("GRIP_DEGATS") != "0"
	R.tours = int(OS.get_environment("GRIP_TOURS")) if OS.get_environment("GRIP_TOURS") != "" else (1 if scene == "arrivee" else 3)
	if OS.get_environment("GRIP_ADVERSAIRES") != "": R.adversaires = int(OS.get_environment("GRIP_ADVERSAIRES"))
	R.nuit = false
	R.difficulte = "normal"
	# GRIP_RECUL : la caméra du jeu, plus près (le réglage « Recul de la caméra » s'arrête à 1)
	if OS.get_environment("GRIP_RECUL") != "": R.recul = float(OS.get_environment("GRIP_RECUL"))
	await get_tree().create_timer(0.5).timeout
	App.aller("course")
	await get_tree().create_timer(2.0).timeout
	jeu = App.ecran
	course = jeu.course
	var c: Voiture = course.player
	depart = c.s
	_trouveChicane(c)
	reperes = [entree - 40, entree + 10, sortie - 10, sortie + 30, sortie + 80, sortie + 150]
	if OS.get_environment("GRIP_REPERES") != "":
		reperes = []
		for r in OS.get_environment("GRIP_REPERES").split(","): reperes.append(sortie + float(r))
	print("course lancée : %s, chicane de %.0f à %.0f m" % [R.circuit, entree, sortie])
	# l'arrivée : le temps du jeu va plus vite (le rendu sans carte graphique est lent)
	if scene == "arrivee": Engine.time_scale = float(OS.get_environment("GRIP_VITESSE")) if OS.get_environment("GRIP_VITESSE") != "" else 3.0
	pret = true


## La première chicane : la première zone serrée (rayon sous 60 m) après la grille, et sa sortie.
func _trouveChicane(c: Voiture) -> void:
	var dans := false
	var dernier := 0.0
	for i in 1500:
		var d := i * 2.0
		var k := absf(c.track.lineCurv(c.s + d, c.selS))
		if k > 1.0 / 60.0:
			if not dans: entree = d
			dans = true
			dernier = d
		elif dans and d - dernier > 50:
			sortie = dernier
			return
	sortie = entree + 120


func _parcouru(c: Voiture) -> float:
	return fposmod(c.s - depart, c.track.length)


## Le pilote automatique des essais (tests/tel_photo.gd), un peu tard sur les freins dans la chicane.
func _pilote(c: Voiture, audace: float) -> void:
	var lim := 1e9
	var d := 0.0
	while d < c.v * c.v / (2 * c.cls.brake * 0.88) + 40:
		var k := absf(c.track.lineCurv(c.s + d, c.selS))
		if k > 1e-4:
			var vc := Voiture.cornerSpeedFor(c.cls, k) * 0.95 * audace
			lim = minf(lim, sqrt(vc * vc + 2 * c.cls.brake * 0.88 * d))
		d += 3
	if c.v < lim - 0.3: Input.action_press("gaz")
	else: Input.action_release("gaz")


func _photo(nom: String) -> void:
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
	var abimees := []
	for v in course.cars:
		if v.damage > 0.02: abimees.append("%s %.0f %%" % [v.nom, v.damage * 100])
	print("photo %s : %.0f m, %d abîmées %s" % [nom, _parcouru(course.player), abimees.size(), str(abimees)])


func _process(dt: float) -> void:
	if not pret: return
	t += dt
	if scene == "arrivee":
		if not (App.ecran is Node2D):
			Engine.time_scale = 1.0
			if t - abandonVu > 2.0 and abandonVu > 0:
				_photo("arrivee")
				var res: Array = course.results
				for r in res: print("  %d %s +%.1f s (%d sorties)" % [r.pos, r.car.nom, float(r.penalite), int(r.fautes)])
				print("PHOTOS OK")
				get_tree().quit()
			elif abandonVu < 0: abandonVu = t
			return
		_pilote(course.player, float(OS.get_environment("GRIP_AUDACE")) if OS.get_environment("GRIP_AUDACE") != "" else 1.2)
		if t > 600:
			var pc := course.player
			print("pas d'arrivée : tour %d, %.0f m, fini %s, état %s, écran %s" % [pc.lap, _parcouru(pc), pc.finished, course.state, App.ecran.get_class()])
			get_tree().quit()
		return
	var c: Voiture = course.player
	if scene == "abime":
		Input.action_press("gaz")
		if not seuils.is_empty() and c.damage >= seuils[0] and not c.abandon:
			_photo("abime-%d" % roundi(seuils[0] * 100))
			seuils.pop_front()
		if seuils.is_empty() or c.abandon or t > 90:
			print("PHOTOS OK" if seuils.is_empty() else "arrêt : %d seuils manqués, abandon %s" % [seuils.size(), c.abandon])
			get_tree().quit()
		return
	if scene == "mur":
		Input.action_press("gaz")
		if c.abandon and abandonVu < 0:
			abandonVu = t
			print("abandon à %.1f s, %.0f m" % [t, _parcouru(c)])
		if abandonVu >= 0 and photos == 0 and t - abandonVu > 1.2:
			_photo("mur-1")
			photos = 1
		if abandonVu >= 0 and photos == 1 and t - abandonVu > 2.6:
			_photo("mur-2")
			print("PHOTOS OK")
			get_tree().quit()
		if t > 60:
			print("pas d'abandon en 60 s (%.0f m, dégâts %.0f %%)" % [_parcouru(c), c.damage * 100])
			_photo("mur-sans-abandon")
			get_tree().quit()
		return
	var p := _parcouru(c)
	var audace := float(OS.get_environment("GRIP_AUDACE")) if OS.get_environment("GRIP_AUDACE") != "" else 1.12
	# GRIP_AUDACE à 5 ou plus : pas de frein du tout dans la chicane (le choc franc dans le peloton)
	if audace >= 5 and p > entree - 120 and p < sortie + 5: Input.action_press("gaz")
	else: _pilote(c, audace if p > entree - 120 and p < sortie + 20 else 1.0)
	if photos < reperes.size() and p >= reperes[photos] and p < c.track.length * 0.9:
		photos += 1
		_photo("chicane-%d" % photos)
		if photos == reperes.size():
			print("PHOTOS OK")
			get_tree().quit()
	if t > 90:
		print("trop long (%.0f m)" % p)
		get_tree().quit()
