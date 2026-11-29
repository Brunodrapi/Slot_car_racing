## La fin d'une course solo (le moteur C++) : le premier arrivé lance trente secondes au damier ; les
## voitures arrivées roulent au ralenti ; la course finie, elles roulent encore ; puis les résultats.
##   GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 390x844 tests/fin_photo.tscn -- <dossier>
extends Node

var dossier := "user://"


func _ready() -> void:
	if OS.get_cmdline_user_args().size(): dossier = OS.get_cmdline_user_args()[0]
	var R: Dictionary = App.reglages
	R.mode = "race"; R.circuit = "redbullring"; R.voiture = "porsche991gt3r"; R.adversaires = 4; R.tours = 1; R.nuit = false
	R.difficulte = "hard"
	await get_tree().create_timer(0.5).timeout
	Reseau.autopilote = true
	App.aller("course")
	await get_tree().create_timer(2.0).timeout
	Engine.time_scale = 4.0
	var jeu = App.ecran
	var c: Course = jeu.course
	print("moteur : ", "C++" if c is CourseNative else "GDScript")
	while c.state != "finishing": await get_tree().process_frame
	var premier: Voiture = c.cars.filter(func(k): return k.finished)[0]
	print("le premier arrive : %s, reste %.1f s" % [premier.nom, c.resteArrivee()])
	await get_tree().create_timer(2.0).timeout
	await _photo("damier")
	var arrives := c.cars.filter(func(k): return k.finished)
	print("arrivés : %d, leurs vitesses : %s" % [arrives.size(), str(arrives.map(func(k): return roundi(k.v * 3.6)))])
	while c.state != "finished": await get_tree().process_frame
	print("course finie à %.1f s ; reste au compteur %.1f" % [c.time, c.resteArrivee()])
	var s0 := c.cars.map(func(k): return k.s)
	await get_tree().create_timer(1.0).timeout
	var bougent := 0
	for i in c.cars.size():
		if absf(c.cars[i].s - s0[i]) > 1.0: bougent += 1
	print("après la fin, %d voitures sur %d roulent encore" % [bougent, c.cars.size()])
	await _photo("fin")
	while not (App.ecran is Resultats or App.ecran is ResultatsTel): await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	for r in c.results: print("  %d. %s  %s%s" % [r.pos, r.car.nom, Style.temps(r.temps) if r.temps > 0 else "—", "  (DNF)" if r.get("abandon", false) else ""])
	await _photo("resultats")
	Engine.time_scale = 1.0
	get_tree().quit()


func _photo(nom: String) -> void:
	# hors de la course, l'écran ne se redessine que s'il change (la batterie) : la photo force une image
	OS.low_processor_usage_mode = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
