## GRIP RALLYE en photos : le menu (la carte RALLYE), puis la spéciale, le pilote automatique au gaz jusqu'à
## la vitesse des virages ; une photo au départ, puis chaque fois que la voiture passe en travers
## (au-delà de 12°, 30° avec la pointe aimantée), espacées d'au moins GRIP_ECART s (4), jusqu'à GRIP_PHOTOS (6).
## GRIP_MODE=rallyold : l'ancienne conduite (la pointe aimantée sinon).
## GRIP_ARRIVEE=1 (la spéciale) : le départ, l'arrivée (sur la ligne, 2 s après, puis arrêtée au STOP), puis
## l'écran des résultats.
## GRIP_REMISE=1 : la voiture arrêtée net à 400 m de la spéciale, le bouton « retour piste » (remise-1), touché
## au doigt ou cliqué, puis la voiture reposée et le chrono à +30 s (remise-2).
## GRIP_NUIT=1 : de nuit (App.reglages.nuitRallye).
## GRIP_SPECIALE=montecarlo : une autre spéciale (Rallye.SPECIALES) ; GRIP_POINTS="s1,s2,…" : une photo en passant
## chacun de ces points (m), point-<s>.png, puis on s'arrête.
## GRIP_RECORD=80 : un record (son point rouge sur la ligne d'avancée).
## GRIP_TOLE=0.55 : la voiture abîmée d'un côté à ce point (tole.png) ; GRIP_DOUCE=0 : la tôle d'un circuit.
## GRIP_NOTES=1 : les notes peintes d'un virage (100, 50, au virage) en s'en approchant, et celle de 100 qui
## s'efface quand on passe dessus (point-*.png).
## GRIP_BORNE=1 (une spéciale à bornes : GRIP_SPECIALE=montecarlo-1) : la voiture posée sur la rangée de bornes,
## 10 m avant l'une d'elles ; une photo en la fauchant (borne-1), puis la borne couchée derrière (borne-2).
## GRIP_CONGERE=1 (GRIP_SPECIALE=neige) : la voiture lancée de biais dans la rangée de congères ; le splash
## (congere-1, à l'entrée), puis 0,4 s (congere-2) et 1 s après (congere-3) ; lancée à GRIP_KMH (90).
## GRIP_VOITURE=<id> : une autre voiture de rallye (donnees/rallye-voitures.json).
## GRIP_FILM="s0,s1" : au premier tour, une image tous les dixièmes de seconde entre s0 et s1 mètres (film-NNN.png).
##   xvfb-run -a godot --path godot --resolution 1280x720 tests/rallye_photo.tscn -- <dossier>
##   GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 1170x2532 tests/rallye_photo.tscn -- <dossier>
extends Node

var dossier := "user://"
var photos := 0
var derniere := -100.0
var t := 0.0
var maxi := 6
var ecart := 4.0
const Pilote := preload("res://tests/pointe.gd")
var film := []
var images := 0
var filmT := 0.0
var etapes := 0
var points := []
var R_pose := false


func _ready() -> void:
	if OS.get_cmdline_user_args().size(): dossier = OS.get_cmdline_user_args()[0]
	if OS.get_environment("GRIP_PHOTOS") != "": maxi = int(OS.get_environment("GRIP_PHOTOS"))
	if OS.get_environment("GRIP_ECART") != "": ecart = float(OS.get_environment("GRIP_ECART"))
	if OS.get_environment("GRIP_FILM") != "": film = Array(OS.get_environment("GRIP_FILM").split(",")).map(func(x): return float(x))
	var R: Dictionary = App.reglages
	R.nomChoisi = true; R.nuit = false; R.nuitRallye = OS.get_environment("GRIP_NUIT") == "1"; R.voiture = "porsche991gt3r"; R.livree = 0; R.tours = 3
	if OS.get_environment("GRIP_REMISE") != "": R.degats = true
	if OS.get_environment("GRIP_SPECIALE") != "": R.speciale = OS.get_environment("GRIP_SPECIALE")
	if OS.get_environment("GRIP_VOITURE") != "": R.voitureRallye = OS.get_environment("GRIP_VOITURE")
	if OS.get_environment("GRIP_POINTS") != "": points = Array(OS.get_environment("GRIP_POINTS").split(",")).map(func(x): return float(x))
	get_tree().create_timer(300.0, true, false, true).timeout.connect(func(): print("trop long"); get_tree().quit(1))
	await get_tree().create_timer(0.8).timeout
	App.aller("accueil")
	await get_tree().create_timer(2.0).timeout
	await _photo("menu")
	R.mode = OS.get_environment("GRIP_MODE") if OS.get_environment("GRIP_MODE") != "" else "rally"
	App.aller("course")


func _photo(nom: String) -> void:
	OS.low_processor_usage_mode = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
	print("photo ", nom)


func _process(dt: float) -> void:
	var jeu = App.ecran
	if etapes == 4 and not (jeu is Node2D):
		etapes = 5
		await get_tree().create_timer(1.5).timeout
		await _photo("resultats")
		get_tree().quit()
		return
	if not (jeu is Node2D) or not ("course" in jeu) or jeu.course == null: return
	var c: Course = jeu.course
	var p: Voiture = c.player
	t += dt
	var gaz := false
	if p.pointe: gaz = Pilote.pilote(p, float(OS.get_environment("GRIP_VISE")) if OS.get_environment("GRIP_VISE") != "" else 1.2)
	else:
		Course.aiThrottle(p, c.cars, c.dt, Catalogue.difficulte("hard"))
		gaz = p.v < p.aiAllow - 0.3
	if gaz: Input.action_press("gaz")
	else: Input.action_release("gaz")
	if OS.get_environment("GRIP_REMISE") != "":
		if etapes == 0 and p.started and p.s > 400: etapes = 1; derniere = t
		if etapes >= 1: Input.action_release("gaz")
		if etapes == 1:
			p.v = 0; p.vl = 0; p.w = 0
			p.damage = 0.35                  # (pour voir la barre des dégâts entamée)
			if t - derniere > 1.4:
				etapes = 2; derniere = t
				print("  bouton visible : %s, chrono %.2f" % [jeu.hud.pisteVisible(), c.time - p.lapStart])
				await _photo("remise-1")
				# (en pixels de la fenêtre, comme un vrai doigt : l'écran les ramène à ceux du jeu)
				var pos: Vector2 = get_viewport().get_final_transform() * (jeu.hud.get_global_transform_with_canvas() * jeu.hud._rectPiste().get_center())
				var ev: InputEvent
				if jeu.hud.tactile:
					ev = InputEventScreenTouch.new(); ev.index = 0; ev.pressed = true; ev.position = pos
				else:
					ev = InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = true; ev.position = pos
				Input.parse_input_event(ev)
		elif etapes == 2 and t - derniere > 0.6:
			etapes = 3
			print("  remise : chrono %.2f, s %.0f lat %+.1f, cap %+.0f°, bouton %s" % [c.time - p.lapStart, p.s, p.lat, rad_to_deg(Voiture.wrapAngle(p.th - c.track.headingAt(p.s))), jeu.hud.pisteVisible()])
			await _photo("remise-2")
			get_tree().quit()
		return
	if OS.get_environment("GRIP_ARRIVEE") != "":
		if etapes == 0 and c.state == "countdown" and t > 1.5: etapes = 1; _photo("depart")
		elif etapes == 1 and p.finished: etapes = 2; derniere = t; _photo("arrivee-1")
		elif etapes == 2 and t - derniere > 2.0: etapes = 3; _photo("arrivee-2")
		elif etapes == 3 and ((p.v < 0.3 and t - derniere > 3.0) or t - derniere > 25.0):
			etapes = 4
			print("  arrêtée à s %.0f (arrivée %.0f, fin de la route %.0f), %.0f km/h" % [p.s, c.track.arrivee, c.track.length, p.v * 3.6])
			_photo("arrivee-3")
		return
	# GRIP_RECORD=80 : un record de 80 s (intermédiaires au prorata) pour la spéciale : son point rouge
	if OS.get_environment("GRIP_RECORD") != "" and not R_pose:
		R_pose = true
		var fin := float(OS.get_environment("GRIP_RECORD"))
		var nI := c.track.intermediaires.size()
		App.reglages.recordsRallye = { jeu._cleRallye(): fin }
		App.reglages.intersRallye = { jeu._cleRallye(): range(1, nI + 1).map(func(k): return fin * k / (nI + 1)) }
	if c.state != "racing": return
	# GRIP_TOLE=0.55 : la voiture prend ces dégâts d'un côté (le nez et le flanc gauche) à 300 m, puis une
	# photo (tole.png) ; GRIP_DOUCE=0 : la tôle d'un circuit, pour comparer
	if OS.get_environment("GRIP_TOLE") != "":
		if etapes == 0 and p.s > 300:
			etapes = 1; derniere = t
			var k := float(OS.get_environment("GRIP_TOLE")) * Voiture.ENFONCE_max
			var vue: VoitureVue = jeu.vues[c.cars.find(p)]
			if OS.get_environment("GRIP_DOUCE") == "0": vue.douce = false
			p.enfoncement = PackedFloat32Array([k * 0.6, k, k * 0.7, 0.0, 0.0, 0.0, k * 0.2, k * 0.4])
			p.damage = float(OS.get_environment("GRIP_TOLE"))
		elif etapes == 1 and t - derniere > 1.2:
			etapes = 2
			print("  tôle : vie %d/100, %.0f km/h" % [roundi(100 * (1 - p.damage)), p.v * 3.6])
			await _photo("tole")
			get_tree().quit()
		return
	# GRIP_CONGERE=1 : plonger dans une congère, et voir la neige plein l'écran
	if OS.get_environment("GRIP_CONGERE") == "1":
		var O := c.track.objets
		var T := c.track
		if etapes == 0 and p.s > T.depart + 150:
			for k in O.x.size():
				if O.sorte[k] != ObjetsRallye.CONGERE or O.s[k] < p.s + 80: continue
				var droit := true
				for d in range(-30, 30, 4):
					if absf(T.lineCurv(O.s[k] + d, 0)) > 0.004: droit = false
				if not droit: continue
				var pr := T.project(O.x[k], O.y[k], O.s[k], 30)
				var cote := signf(pr[2])
				var v0 := float(OS.get_environment("GRIP_KMH")) / 3.6 if OS.get_environment("GRIP_KMH") != "" else 25.0
				var loin := 2.0 if v0 > 8.3 else 0.9
				var lat0: float = cote * (absf(pr[2]) - O.r[k] - p.cls.width / 2 - loin)
				var s0: float = pr[0] - loin / tan(deg_to_rad(25.0))
				p.place(s0, lat0, v0)
				p.posePointe()
				p.th = T.headingAt(s0) - cote * deg_to_rad(25.0)
				p.v = v0; p.vl = 0; p.w = 0
				p.decroche = 1e-3
				jeu.effets.fumee.clear()        # (la poussière d'avant le saut de la voiture : rien à voir ici)
				etapes = 1; derniere = t
				print("  congère %d à %.0f m" % [k, pr[0]])
				break
		elif etapes == 1 and p.neiges > 0:
			etapes = 2; derniere = t
			await get_tree().create_timer(0.06).timeout
			await _photo("congere-1")
		elif etapes == 2 and t - derniere > 0.4:
			etapes = 3
			await _photo("congere-2")
		elif etapes == 3 and t - derniere > 1.0:
			etapes = 4
			print("  après la congère : %.0f km/h, tôle %.0f %%, moteur %s" % [p.v * 3.6, p.damage * 100, "calé" if p.engineStopped else "tourne"])
			await _photo("congere-3")
			get_tree().quit()
		return
	# GRIP_BORNE=1 : faucher une borne, et la voir couchée
	if OS.get_environment("GRIP_BORNE") == "1":
		var O := c.track.objets
		if etapes == 0 and p.s > c.track.depart + 150:
			for k in O.x.size():
				if O.sorte[k] != ObjetsRallye.BORNE or O.s[k] < p.s + 60: continue
				var pr := c.track.project(O.x[k], O.y[k], O.s[k], 30)
				var droit := true
				for d in range(0, 40, 4):
					if absf(c.track.lineCurv(pr[0] - d, 0)) > 0.003: droit = false
				if not droit: continue
				p.place(pr[0] - 10, pr[2], 22.0)
				p.posePointe()
				p.ecartPointe = pr[2] - p._latLigne(p.s)
				etapes = 1; derniere = t
				print("  borne %d à %.0f m, lat %+.1f" % [k, pr[0], pr[2]])
				break
		elif etapes == 1 and p.bornesFauchees > 0:
			etapes = 2; derniere = t
			await _photo("borne-1")
		elif etapes == 2 and t - derniere > 0.7:
			etapes = 3
			print("  après la borne : %.0f km/h, tôle %.0f %%, moteur %s" % [p.v * 3.6, p.damage * 100, "calé" if p.engineStopped else "tourne"])
			await _photo("borne-2")
			get_tree().quit()
		return
	# GRIP_NOTES=1 : les notes peintes d'un virage qui a la place (100, 50, au virage), en s'en approchant,
	# puis en passant sur celle de 100 (elle s'efface)
	if OS.get_environment("GRIP_NOTES") == "1" and etapes == 0:
		etapes = 1
		var v: Array = Rallye.virages(c.track)
		for k in range(1, v.size()):
			if c.track.diff(v[k - 1].fin, v[k].debut) >= 115 and float(v[k].debut) > p.s + 200:
				var d := float(v[k].debut)
				points = [d - 135, d - 101, d - 98, d - 70, d - 25]
				print("  virage %d : entrée à %.0f m, photos à %s" % [k, d, str(points)])
				break
	if not points.is_empty():
		if p.s >= points[0]:
			var ici: float = points.pop_front()
			print("  point %.0f : %.0f km/h, dérive %.0f°, sol %d, adhérence %.2f" % [ici, p.v * 3.6, rad_to_deg(p.derive), c.track.solAt(p.s), c.track.adherenceAt(p.s)])
			await _photo("point-%04d" % int(ici))
			if points.is_empty(): get_tree().quit()
		return
	if film.size() == 2:
		if p.lap == 0 and p.s >= film[0] and p.s <= film[1] and t - filmT >= 0.1:
			filmT = t; images += 1
			_photo("film-%03d" % images)
		elif images > 0 and (p.s > film[1] or p.lap > 0): get_tree().quit()
		return
	if photos == 0 and p.v > 25:
		photos = 1; derniere = t
		_photo("rallye-1")
		return
	var angle := rad_to_deg(p.derive if p.pointe else p.beta)
	if photos >= 1 and photos < maxi and t - derniere > ecart and absf(angle) > (30 if p.pointe else 12):
		photos += 1; derniere = t
		print("  dérive %.0f° à %.0f km/h, %d m" % [angle, p.v * 3.6, p.s])
		_photo("rallye-%d" % photos)
		if photos >= maxi: get_tree().create_timer(0.5).timeout.connect(func(): get_tree().quit())
