## Un championnat solo avec une séance d'essais libres d'une minute, puis les qualifications : les points
## de chaque séance (il ne doit y en avoir qu'en course, et la pole en GT).
##   xvfb-run -a godot --path godot --resolution 1280x720 tests/essais_points.tscn
extends Node


func _ready() -> void:
	var R: Dictionary = App.reglages
	R.mode = "race"; R.circuit = "redbullring"; R.voiture = "porsche991gt3r"; R.adversaires = 3; R.tours = 1; R.nuit = false
	R.programme = { essais = 1, qualifications = 1, circuits = ["redbullring"] }
	App.programmeActif = true
	await get_tree().create_timer(0.5).timeout
	Reseau.autopilote = true
	App.lanceCourseRapide()
	for seance in 3:
		await get_tree().create_timer(1.5).timeout
		Engine.time_scale = 8.0
		var c: Course = App.ecran.course
		print("séance %d : phase %s, durée %d s" % [seance + 1, c.phase, int(c.dureeSession)])
		while not (App.ecran is Resultats or App.ecran is ResultatsTel): await get_tree().process_frame
		Engine.time_scale = 1.0
		await get_tree().create_timer(0.5).timeout
		var pts := []
		for r in c.results: pts.append("%s %s" % [r.car.nom, r.get("points", "?")])
		print("  points de la séance : ", ", ".join(pts))
		var tot := []
		var p: Dictionary = App.championnatResultats.get("points", {})
		for k in p: tot.append("%s %s" % [p[k].nom, p[k].total])
		print("  championnat : ", ", ".join(tot))
		if not Championnat.suite(App.championnatResultats): break
		App.sessionSuivante()
	get_tree().quit()
